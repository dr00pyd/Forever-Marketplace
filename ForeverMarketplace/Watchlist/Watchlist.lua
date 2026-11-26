-- Forever Marketplace - watches: "tell me when Arcane Crystal is listed below 15g".
-- A watch is matched against every new or changed listing. Nothing is ever sent to anyone: a match only
-- produces a notice on the player's own screen. No WoW API here; the notice itself is in UI/Notifications.
local _, ns = ...
local M = ns.ListingModel

local W = {}
ns.Watchlist = W

W.MAX = 60
W.COOLDOWN = 60          -- seconds before the same watch may raise another notice
local watches = {}       -- array, this is DB.watches
local lastNotice = {}    -- watch id -> time
W.unseen = 0             -- matches since the Watchlist tab was last opened

function W.attach(backing)
  watches = backing
  for i = #watches, 1, -1 do
    local w = watches[i]
    if type(w) ~= "table" or type(w.id) ~= "number" or type(w.kind) ~= "string"
        or (w.text ~= nil and type(w.text) ~= "string") or (w.text == nil and type(w.item_id) ~= "number") then
      table.remove(watches, i)
    end
  end
  lastNotice = {}
  W.unseen = 0
end

function W.all() return watches end

local function nextId()
  local id = 0
  for _, w in ipairs(watches) do if w.id > id then id = w.id end end
  return id + 1
end

local function same(a, b)
  return a.kind == b.kind and a.item_id == b.item_id and (a.text or ""):lower() == (b.text or ""):lower()
    and (a.types or "ANY") == (b.types or "ANY")
end

-- spec = { kind = "item"|"text"|"profession"|"seller", item_id, text, name, types = "SELL"|"BUY"|"ANY",
--          max_price }.  Returns the watch, or nil and a reason ("FULL", "EMPTY").
-- Adding the same watch again updates its price limit instead of making a second one.
function W.add(spec, now)
  if spec.kind ~= "item" and spec.kind ~= "text" and spec.kind ~= "profession" and spec.kind ~= "seller" then
    return nil, "EMPTY"
  end
  local text = type(spec.text) == "string" and spec.text:gsub("[%c|]", " "):gsub("^%s+", ""):gsub("%s+$", "") or nil
  if text == "" then text = nil end
  if text then text = ns.Normalizer.cut(text, 60) end
  if not spec.item_id and not text then return nil, "EMPTY" end
  local w = {
    kind = spec.kind, item_id = spec.item_id, text = text, name = spec.name or text,
    -- a watch on a player covers everything that player lists
    types = (spec.kind ~= "seller" and (spec.types == "SELL" or spec.types == "BUY")) and spec.types or "ANY",
    max_price = (type(spec.max_price) == "number" and spec.max_price > 0) and math.floor(spec.max_price) or nil,
    enabled = true, created = now, hits = 0,
  }
  for _, old in ipairs(watches) do
    if same(old, w) then
      old.max_price, old.enabled = w.max_price, true
      return old
    end
  end
  if #watches >= W.MAX then return nil, "FULL" end
  w.id = nextId()
  watches[#watches + 1] = w
  return w
end

function W.remove(id)
  for i, w in ipairs(watches) do
    if w.id == id then table.remove(watches, i) return true end
  end
  return false
end

function W.get(id)
  for _, w in ipairs(watches) do
    if w.id == id then return w end
  end
end

local SELL_SIDE = { SELL = true, SERVICE_OFFER = true, TRADE = true }

-- Does this listing satisfy this watch?
function W.matches(w, l)
  if l.is_own then return false end
  if w.types == "SELL" and not SELL_SIDE[l.listing_type] then return false end
  if w.types == "BUY" and SELL_SIDE[l.listing_type] then return false end
  if w.kind == "item" then
    if w.item_id then
      if l.item_id ~= w.item_id then return false end
    elseif not w.text or not M.title(l):lower():find(w.text:lower(), 1, true) then
      return false
    end
  elseif w.kind == "text" then
    if not M.title(l):lower():find(w.text:lower(), 1, true) then return false end
  elseif w.kind == "profession" then
    if (l.profession or ""):lower() ~= w.text:lower() then return false end
  elseif w.kind == "seller" then
    if M.nameKey(l.seller_character_name) ~= M.nameKey(w.text) then return false end
  end
  if w.max_price then
    -- a price limit can only be met by a listing that states a price
    if l.price_copper == nil or l.price_copper > w.max_price then return false end
  end
  return true
end

-- Called for every new or changed listing. Returns the watches that should raise a notice now.
-- A repost of an unchanged listing never raises one.
function W.check(l, what, now)
  if what ~= "NEW" and what ~= "PRICE_UPDATE" and what ~= "EDIT" then return {} end
  local out = {}
  for _, w in ipairs(watches) do
    if w.enabled and W.matches(w, l) then
      w.hits = (w.hits or 0) + 1
      w.last_hit = now
      W.unseen = W.unseen + 1
      if now - (lastNotice[w.id] or 0) >= W.COOLDOWN then
        lastNotice[w.id] = now
        out[#out + 1] = w
      end
    end
  end
  return out
end

-- A filter for ListingStore.query that shows what a watch matches.
function W.filter(w)
  return { predicate = function(l) return W.matches(w, l) end }
end

-- One line describing a watch, e.g. "Arcane Crystal, selling, up to 15g".
function W.describe(w, formatMoney, L)
  local parts = { w.name or w.text or ("item " .. tostring(w.item_id)) }
  if w.kind == "profession" then parts[1] = L.WATCH_KIND_PROFESSION:format(parts[1]) end
  if w.kind == "seller" then parts[1] = L.WATCH_KIND_SELLER:format(parts[1]) end
  if w.types == "SELL" then parts[#parts + 1] = L.WATCH_SELLING end
  if w.types == "BUY" then parts[#parts + 1] = L.WATCH_BUYING end
  if w.max_price then parts[#parts + 1] = L.WATCH_UP_TO:format(formatMoney(w.max_price)) end
  return table.concat(parts, ", ")
end
