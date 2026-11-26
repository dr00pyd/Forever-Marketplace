-- Forever Marketplace - the listing store.
-- Keeps every listing in one array (the saved variable itself) with an index per poster + subject.
-- Bounded: the oldest ended listings go first when the limit is reached. No WoW API (the clock, the
-- configuration and the backing tables are passed in), so it runs in the offline tests.
local _, ns = ...
local C = ns.C
local M = ns.ListingModel
local D = ns.Deduplicator
local Life = ns.ListingLifecycle
local S = C.STATUS

local Store = {}
ns.ListingStore = Store

local list = {}        -- array of listings (this is DB.listings)
local index = {}       -- seller_key .. "\0" .. subject_key -> listing
local byId = {}
local tombstones = {}  -- listing_id -> { rev, t }: deleted listings that must not come back from old data
local config
local hasShared = false -- true once a listing announced by another player's addon is in the store
local hasNamed = false  -- true once a chat listing known by the poster's name only is in the store (passed on)
local maxListings = C.MAX_LISTINGS
Store.stats = { added = 0, updated = 0, reposts = 0, duplicates = 0, dropped = 0 }

-- Set by other modules: called with (listing, what) after a listing is added or changed.
--   what: "NEW" | "REPOST" | "PRICE_UPDATE" | "QUANTITY_UPDATE" | "DETAILS_UPDATE" | "EDIT" | "STATUS"
Store.onChange = nil
-- Called once for a brand-new listing, before it is stored (fills in item class).
Store.onNew = nil

local function indexKey(l)
  return l.seller_key .. "\0" .. l.subject_key
end

local function notify(l, what)
  if Store.onChange then pcall(Store.onChange, l, what) end
end

local function reindex()
  index, byId = {}, {}
  hasShared, hasNamed = false, false
  for _, l in ipairs(list) do
    byId[l.listing_id] = l
    if l.origin == C.ORIGIN.SYNC then hasShared = true end
    if l.origin == C.ORIGIN.CHAT and not l.seller_character_guid then hasNamed = true end
    if Life.isOpen(l) then
      local k = indexKey(l)
      local cur = index[k]
      if not cur or (l.last_seen_at or 0) > (cur.last_seen_at or 0) then index[k] = l end
    end
  end
end

local function pruneTombstones(now)
  local n = 0
  for id, t in pairs(tombstones) do
    if type(t) ~= "table" or type(t.t) ~= "number" or type(t.rev) ~= "number"
        or now - t.t > C.TOMBSTONE_KEEP then
      tombstones[id] = nil
    else
      n = n + 1
    end
  end
  if n > C.TOMBSTONE_MAX then
    local ids = {}
    for id, t in pairs(tombstones) do ids[#ids + 1] = { id = id, t = t.t } end
    table.sort(ids, function(a, b) return a.t < b.t end)
    for i = 1, n - C.TOMBSTONE_MAX do tombstones[ids[i].id] = nil end
  end
end

-- Attaches the store to its backing tables. Invalid entries from disk are dropped.
function Store.attach(backing, cfg, now, limit, tombBacking)
  config = cfg
  maxListings = limit or C.MAX_LISTINGS
  local kept = {}
  for i = 1, #backing do
    local l = backing[i]
    if M.validate(l) then kept[#kept + 1] = l end
  end
  for i = #backing, 1, -1 do backing[i] = nil end
  for i, l in ipairs(kept) do backing[i] = l end
  list = backing
  tombstones = type(tombBacking) == "table" and tombBacking or {}
  pruneTombstones(now)
  Life.sweep(list, now)
  Store.purge(now)
  reindex()
end

function Store.count() return #list end
function Store.all() return list end

-- Under this key the store remembers that the player dismissed a listing read from chat.
local function dismissedKey(l)
  return "c:" .. M.nameKey(l.seller_character_name or "") .. "\0" .. (l.subject_key or "")
end
function Store.get(id) return byId[id] end
function Store.tombstone(id) return tombstones[id] end

-- Removes ended listings that are old enough, then the oldest ones if the store is still over its limit.
-- The player's own listings are never dropped to make room.
function Store.purge(now)
  local kept, removed = {}, 0
  for _, l in ipairs(list) do
    if Life.isPurgeable(l, now) then removed = removed + 1 else kept[#kept + 1] = l end
  end
  if #kept > maxListings then
    table.sort(kept, function(a, b)
      if (a.is_own or false) ~= (b.is_own or false) then return a.is_own or false end
      local la, lb = Life.isOpen(a) and a.status ~= S.EXPIRED, Life.isOpen(b) and b.status ~= S.EXPIRED
      if la ~= lb then return la end
      return (a.last_seen_at or 0) > (b.last_seen_at or 0)
    end)
    for i = #kept, maxListings + 1, -1 do
      if not kept[i].is_own then
        table.remove(kept, i)
        removed = removed + 1
      end
    end
  end
  if removed > 0 then
    for i = #list, 1, -1 do list[i] = nil end
    for i, l in ipairs(kept) do list[i] = l end
    Store.stats.dropped = Store.stats.dropped + removed
    reindex()
  end
  return removed
end

local function insert(l, now)
  Life.start(l, now, config)
  if Store.onNew then pcall(Store.onNew, l) end
  list[#list + 1] = l
  if Life.isOpen(l) then index[indexKey(l)] = l end
  byId[l.listing_id] = l
  Store.stats.added = Store.stats.added + 1
end

-- Adds the listings parsed from one chat message.
--   parsed: array from ChatParser.parse(...).listings
--   meta:   { seller, guid, ruleset, faction, channel, message, now, nextSeq = function, isOwn }
-- Returns the number of listings that are new or changed (0 when everything was a duplicate).
function Store.addFromMessage(parsed, meta)
  local changed = 0
  local now = meta.now
  for _, p in ipairs(parsed) do
    meta.seq = meta.nextSeq()
    local incoming = M.fromParsed(p, meta)
    local existing = index[indexKey(incoming)]
    if not existing and (hasShared or hasNamed or meta.relayedBy) then
      -- The same listing may be here under the poster's name instead of the game's id for them:
      --   * the owner's addon announced it (then the chat post only renews it);
      --   * another addon passed the line on (it comes without the id), or this one is passed on and
      --     the stored one was heard in chat.
      -- (Looked for only then: it means walking the whole list.)
      local named = Store.findByName(M.nameKey(meta.seller), incoming.subject_key)
      if named and (named.origin == C.ORIGIN.SYNC or named.origin == C.ORIGIN.CHAT) then
        existing = named
        -- heard in chat now, known by name until now: from here on it is known by the id
        if named.origin == C.ORIGIN.CHAT and meta.guid and not named.seller_character_guid then
          local oldKey = indexKey(named)
          if index[oldKey] == named then index[oldKey] = nil end
          named.seller_character_guid = meta.guid
          named.seller_identity_status = incoming.seller_identity_status
          named.seller_key = incoming.seller_key
          index[indexKey(named)] = named
        end
      end
    end
    local skip = false
    if existing and (existing.last_seen_at or 0) > now then
      skip = true                  -- older than what is known: an old line never replaces a newer one
    elseif meta.relayedBy then
      local gone = tombstones[dismissedKey(incoming)]
      if gone and now <= gone.t then
        skip = true                -- the player dismissed this listing after the line was written
      elseif existing and (existing.origin ~= C.ORIGIN.CHAT or existing.owner_confirmed
          or (existing.last_seen_at or 0) >= now - (meta.sameWithin or 0)) then
        -- what the owner stands behind is not touched by a line somebody else passed on, and a line
        -- that was heard or received at about the same time is the same hearing, not a new post
        skip = true
      end
    end
    local result = not skip and D.classify(existing, incoming, now)
    if skip then
      Store.stats.duplicates = Store.stats.duplicates + 1
    elseif result == D.RESULT.NEW then
      insert(incoming, now)
      if not incoming.seller_character_guid then hasNamed = true end
      changed = changed + 1
      notify(incoming, "NEW")
    else
      -- what the owner wrote by hand in the addon is not overwritten by how a chat line was read
      if existing.origin == C.ORIGIN.MANUAL or existing.origin == C.ORIGIN.SYNC or existing.owner_confirmed then
        existing.last_seen_at = now
        existing.seen_count = (existing.seen_count or 1) + 1
        Life.renew(existing, now, config)
        Store.stats.reposts = Store.stats.reposts + 1
        changed = changed + 1
        notify(existing, "REPOST")
      else
        D.merge(existing, incoming, result, now)
        if result == D.RESULT.DUPLICATE then
          Store.stats.duplicates = Store.stats.duplicates + 1
        else
          Life.renew(existing, now, config)
          if result == D.RESULT.REPOST then
            Store.stats.reposts = Store.stats.reposts + 1
          else
            Store.stats.updated = Store.stats.updated + 1
          end
          changed = changed + 1
          notify(existing, result)
        end
      end
    end
  end
  if #list > maxListings + 50 then Store.purge(now) end
  return changed
end

-- ---------------------------------------------------------------------------------------------------
-- The player's own listings
-- ---------------------------------------------------------------------------------------------------

-- Creates a listing the player wrote in the addon. Returns the listing, or nil and a reason.
--   fields: see ListingModel.EDITABLE;  meta: { seller, guid, ruleset, faction, now, nextSeq }
function Store.createManual(fields, meta)
  local ok, reason = M.checkFields(fields)
  if not ok then return nil, reason end
  meta.seq = meta.nextSeq()
  local l = M.fromFields(fields, meta)
  local existing = index[indexKey(l)]
  if existing and existing.is_own and Life.isOpen(existing) then
    return nil, "DUPLICATE"            -- the same thing is already listed: edit that one instead
  end
  insert(l, meta.now)
  notify(l, "NEW")
  return l
end

-- Changes an own listing. An edit is an update of the same listing, never a new one.
function Store.edit(id, fields, now)
  local l = byId[id]
  if not l or not l.is_own then return nil, "NOT_OWN" end
  local ok, reason = M.checkFields(fields)
  if not ok then return nil, reason end
  local oldKey = indexKey(l)
  M.applyFields(l, fields)
  l.revision = (l.revision or 1) + 1
  l.updated_at = now
  l.owner_confirmed = true
  l.subject_key = M.subjectKey(l)
  if index[oldKey] == l then index[oldKey] = nil end
  if Life.isOpen(l) then index[indexKey(l)] = l end
  notify(l, "EDIT")
  return l
end

-- Owner actions on status: RESERVED, PAUSED, SOLD, CANCELLED, ACTIVE (resume / relist), DELETED.
function Store.setStatus(id, status, now)
  local l = byId[id]
  if not l then return false, "MISSING" end
  if not l.is_own then return false, "NOT_OWN" end
  if not Life.canChange(l, status) then return false, "NOT_ALLOWED" end
  local key = indexKey(l)
  l.revision = (l.revision or 1) + 1
  l.updated_at = now
  if status == S.DELETED then
    tombstones[l.listing_id] = { rev = l.revision, t = now }
    l.status = S.DELETED
    if index[key] == l then index[key] = nil end
    notify(l, "STATUS")
    Store.purge(now)
    return true
  end
  if status == S.ACTIVE then
    l.status = S.ACTIVE
    l.expires_at = now + Life.ttl(l, config)
    index[key] = l
  else
    l.status = status
    if not Life.isOpen(l) and index[key] == l then index[key] = nil end
  end
  notify(l, "STATUS")
  return true
end

-- The owner says "yes, this is mine and still for sale": it lives longer from now on.
function Store.confirm(id, now)
  local l = byId[id]
  if not l or not l.is_own then return false end
  l.owner_confirmed = true
  l.revision = (l.revision or 1) + 1
  l.updated_at = now
  l.confirmed_at = now
  if l.status == S.EXPIRED or l.status == S.ACTIVE or l.status == S.PENDING then
    l.status = S.ACTIVE
    l.expires_at = now + Life.ttl(l, config)
    index[indexKey(l)] = l
  end
  notify(l, "STATUS")
  return true
end

-- All of the player's own listings, newest change first.
-- (The saved file is shared by every character on the account: "own" means this character's.)
function Store.own()
  local out = {}
  for _, l in ipairs(list) do
    if l.is_own and l.status ~= S.DELETED and (not Store.isMine or Store.isMine(l)) then out[#out + 1] = l end
  end
  table.sort(out, function(a, b) return (a.updated_at or 0) > (b.updated_at or 0) end)
  return out
end

-- ---------------------------------------------------------------------------------------------------
-- Listings received from another player's addon
-- ---------------------------------------------------------------------------------------------------

-- Finds an open listing of this subject posted under this character name, however it was keyed.
function Store.findByName(nameLower, subjectKey)
  for _, l in ipairs(list) do
    if l.subject_key == subjectKey and Life.isOpen(l) and M.nameKey(l.seller_character_name) == nameLower then
      return l
    end
  end
  return nil
end

-- Applies a listing its owner announced. `r` is a record built by Protocol.decodeListing; `sender` is the
-- character the game says sent it. Only the owner's own announcements reach this function.
-- Returns "NEW" | "UPDATED" | "STALE" | "TOMBSTONED" | "REMOVED" | "INVALID".
function Store.applyRemote(r, sender, now)
  -- Everything a sender announces lives under an id that carries the sender. Two players can use the same
  -- id without touching each other, and a tombstone only ever covers the sender's own listing.
  r.listing_id = M.remoteId(sender, r.listing_id)
  local dead = tombstones[r.listing_id]
  if dead and dead.rev >= r.revision then return "TOMBSTONED" end
  local existing = byId[r.listing_id]
  if existing and (existing.is_own or M.nameKey(existing.seller_character_name) ~= M.nameKey(sender)) then
    return "INVALID"
  end
  local live = r.status == S.ACTIVE or r.status == S.RESERVED
  if existing and (existing.revision or 1) >= r.revision then
    existing.last_seen_at = now
    -- the same revision again is the owner saying "still standing": the lifetime starts over
    if existing.revision == r.revision and live and r.expires_in and r.expires_in > 0
        and (existing.status == S.ACTIVE or existing.status == S.RESERVED or existing.status == S.EXPIRED) then
      existing.expires_at = now + math.min(r.expires_in, C.TTL.confirmedService)
      if existing.status == S.EXPIRED then
        existing.status = r.status
        index[indexKey(existing)] = existing
        return "UPDATED"
      end
    end
    return "STALE"
  end
  if not live then
    -- sold, cancelled, deleted, paused or expired at the owner's: it leaves this list. A tombstone is only
    -- kept for a listing that was actually here, so nobody can pile up tombstones for ids they invent.
    if existing then tombstones[r.listing_id] = { rev = r.revision, t = now } end
    if existing then
      local key = indexKey(existing)
      existing.status = S.DELETED
      existing.revision = r.revision
      if index[key] == existing then index[key] = nil end
      notify(existing, "STATUS")
      Store.purge(now)
    end
    return "REMOVED"
  end
  local l = M.fromRemote(r, sender, now)
  if not M.validate(l) then return "INVALID" end
  if not existing then
    -- one sender cannot fill the list: a cap on open shared listings per player
    local senderKey, mine = M.nameKey(sender), 0
    for _, other in ipairs(list) do
      if other.origin == C.ORIGIN.SYNC and Life.isOpen(other) and M.nameKey(other.seller_character_name) == senderKey then
        mine = mine + 1
      end
    end
    if mine >= C.MAX_SHARED_PER_PLAYER then return "TOO_MANY" end
    -- the same listing may already be here, read from chat under the poster's id
    local twin = Store.findByName(M.nameKey(sender), l.subject_key)
    if twin and not twin.is_own then
      local key = indexKey(twin)
      if index[key] == twin then index[key] = nil end
      byId[twin.listing_id] = nil
      for i = #list, 1, -1 do
        if list[i] == twin then table.remove(list, i) break end
      end
    end
    l.status = r.status
    hasShared = true
    if Store.onNew then pcall(Store.onNew, l) end
    list[#list + 1] = l
    byId[l.listing_id] = l
    if Life.isOpen(l) then index[indexKey(l)] = l end
    Store.stats.added = Store.stats.added + 1
    notify(l, "NEW")
    if #list > maxListings + 50 then Store.purge(now) end
    return "NEW"
  end
  local oldKey = indexKey(existing)
  local priceChanged = existing.price_copper ~= l.price_copper or existing.price_type ~= l.price_type
  for k, v in pairs(l) do
    if k ~= "created_at" and k ~= "seen_count" and k ~= "is_own" then existing[k] = v end
  end
  for _, k in ipairs(M.OPTIONAL_REMOTE) do
    if l[k] == nil then existing[k] = nil end
  end
  existing.status = r.status
  if index[oldKey] == existing then index[oldKey] = nil end
  if Life.isOpen(existing) then index[indexKey(existing)] = existing end
  Store.stats.updated = Store.stats.updated + 1
  notify(existing, priceChanged and "PRICE_UPDATE" or "STATUS")
  return "UPDATED"
end

-- ---------------------------------------------------------------------------------------------------
-- Other changes
-- ---------------------------------------------------------------------------------------------------

-- Takes somebody else's listing off the player's list. It returns if the poster posts it again.
function Store.dismiss(id, now)
  local l = byId[id]
  if not l then return false end
  if l.origin == C.ORIGIN.SYNC then tombstones[l.listing_id] = { rev = l.revision or 1, t = now } end
  -- a line written before this moment and passed on later does not bring the listing back
  if l.origin == C.ORIGIN.CHAT then tombstones[dismissedKey(l)] = { rev = 0, t = now } end
  l.status = S.DELETED
  l.updated_at = now
  local k = indexKey(l)
  if index[k] == l then index[k] = nil end
  Store.purge(now)
  return true
end

-- Removes everything read from chat or received from others. The player's own listings stay.
function Store.clear()
  local kept = {}
  for _, l in ipairs(list) do
    if l.is_own then kept[#kept + 1] = l end
  end
  for i = #list, 1, -1 do list[i] = nil end
  for i, l in ipairs(kept) do list[i] = l end
  reindex()
end

-- Expires what is due. Returns true when anything changed.
function Store.tick(now)
  local changed = Life.sweep(list, now)
  local removed = Store.purge(now)
  pruneTombstones(now)
  return changed > 0 or removed > 0
end

-- ---------------------------------------------------------------------------------------------------
-- Queries
-- ---------------------------------------------------------------------------------------------------
local function recent(a, b) return (a.last_seen_at or 0) > (b.last_seen_at or 0) end

local function byPrice(low)
  return function(a, b)
    local pa, pb = a.price_copper, b.price_copper
    if pa == nil or pb == nil then
      if pa ~= pb then return pa ~= nil end           -- listings without a price go last
      return recent(a, b)
    end
    if pa ~= pb then
      if low then return pa < pb end
      return pa > pb
    end
    return recent(a, b)
  end
end

local SORTS = {
  newest = recent,
  oldest = function(a, b) return (a.last_seen_at or 0) < (b.last_seen_at or 0) end,
  price_low = byPrice(true),
  price_high = byPrice(false),
  name = function(a, b)
    local na, nb = M.title(a):lower(), M.title(b):lower()
    if na ~= nb then return na < nb end
    return recent(a, b)
  end,
  seller = function(a, b)
    local na, nb = a.seller_character_name:lower(), b.seller_character_name:lower()
    if na ~= nb then return na < nb end
    return recent(a, b)
  end,
}
Store.SORTS = SORTS

local function matches(l, f, now)
  if not Life.isLive(l, now) then return false end
  if f.types and not f.types[l.listing_type] then return false end
  if f.category and l.category ~= f.category then return false end
  if f.profession and l.profession ~= f.profession then return false end
  if f.itemClass and l.item_class ~= f.itemClass then return false end
  if f.itemId and l.item_id ~= f.itemId then return false end
  if f.sellerName and M.nameKey(l.seller_character_name) ~= f.sellerName then return false end
  if f.hideOwn and l.is_own then return false end
  if f.minConfidence and (l.parser_confidence or 0) < f.minConfidence then return false end
  if f.hasPrice and l.price_copper == nil then return false end
  if f.priceMax and (l.price_copper == nil or l.price_copper > f.priceMax) then return false end
  if f.priceMin and (l.price_copper == nil or l.price_copper < f.priceMin) then return false end
  if f.maxAge and now - (l.last_seen_at or 0) > f.maxAge then return false end
  -- another character on the account may have read listings from another market
  if f.faction and l.faction and l.faction ~= f.faction then return false end
  if f.ruleset and l.ruleset and l.ruleset ~= f.ruleset then return false end
  if f.origin and l.origin ~= f.origin then return false end
  if f.predicate and not f.predicate(l) then return false end
  if f.search and f.search ~= "" then
    local hay = (M.title(l) .. "\n" .. l.seller_character_name .. "\n" .. (l.want_name or "") .. "\n"
      .. (l.description or "")):lower()
    for word in f.search:lower():gmatch("%S+") do       -- every word must be found somewhere
      if not hay:find(word, 1, true) then return false end
    end
  end
  return true
end
Store.matches = matches

-- How well a listing answers a search: the name is the search text, starts with it, or only holds it.
local function relevance(l, search)
  if not search or search == "" then return 0 end
  local title = M.title(l):lower()
  local score = 0
  if title == search then score = 100
  elseif title:sub(1, #search) == search then score = 60
  elseif title:find(search, 1, true) then score = 30 end
  if l.price_copper then score = score + 5 end              -- a listing that says its price is more use
  return score + (l.parser_confidence or 0) * 4
end

-- Returns a new array of the live listings that pass the filter, sorted.
--   sortKey: a key of Store.SORTS, or "relevance" (uses filter.search), or "rating" (uses filter.rate,
--   a function giving the player's own stars for a poster's name).
function Store.query(filter, sortKey, now)
  local out = {}
  filter = filter or {}
  for _, l in ipairs(list) do
    if matches(l, filter, now) then out[#out + 1] = l end
  end
  if sortKey == "relevance" then
    local search = (filter.search or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local score = {}
    for _, l in ipairs(out) do score[l] = relevance(l, search) end
    table.sort(out, function(a, b)
      if score[a] ~= score[b] then return score[a] > score[b] end
      return recent(a, b)
    end)
  elseif sortKey == "rating" and filter.rate then
    local stars = {}
    for _, l in ipairs(out) do stars[l] = filter.rate(l.seller_character_name) or 0 end
    table.sort(out, function(a, b)
      if stars[a] ~= stars[b] then return stars[a] > stars[b] end
      return recent(a, b)
    end)
  else
    table.sort(out, SORTS[sortKey] or SORTS.newest)
  end
  return out
end

function Store.liveCount(now)
  local n = 0
  for _, l in ipairs(list) do
    if Life.isLive(l, now) then n = n + 1 end
  end
  return n
end
