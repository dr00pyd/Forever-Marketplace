-- Forever Marketplace - the listing record.
-- One table per listing, plain values only, so it can be saved as-is and later exchanged between players.
-- Prices are always whole copper. Pure Lua, no WoW API.
local _, ns = ...
local C = ns.C

local M = {}
ns.ListingModel = M

local TYPES, STATUSES = {}, {}
for _, v in pairs(C.TYPE) do TYPES[v] = true end
for _, v in pairs(C.STATUS) do STATUSES[v] = true end

function M.isService(l)
  return l.listing_type == C.TYPE.SERVICE_OFFER or l.listing_type == C.TYPE.SERVICE_REQUEST
end

-- Portals and summons are only useful for a few minutes.
function M.isShortLived(l)
  local short = ns.Lang and ns.Lang.SHORT_LIVED_SERVICE
  return short ~= nil and short[l.profession or ""] == true
end

-- What the listing is about, for display and search.
function M.title(l)
  if M.isService(l) then
    if l.profession and l.service then return l.profession .. ": " .. l.service end
    if l.profession and l.location and M.isShortLived(l) then return l.profession .. ": " .. l.location end
    return l.profession or l.service or l.item_name or "?"
  end
  return l.item_name or "?"
end

-- A character name for comparison: lower case, and "First-Last" equal to "First Last" (the game writes a
-- two-part name either way depending on where it shows it).
function M.nameKey(name)
  return (tostring(name):lower():gsub("%-", " "))
end

-- The id under which a listing announced by another player is kept here. It carries the sender, so two
-- players can never collide on an id, and nobody can block, squat or tombstone somebody else's listing.
function M.remoteId(sender, id)
  local who = M.nameKey(sender)
  if #who > 40 then who = who:sub(1, 40) end
  return "r:" .. who .. ":" .. tostring(id)
end

-- Cuts a text to at most n bytes without splitting a multi-byte (UTF-8) character.
function M.cut(s, n)
  if #s <= n then return s end
  s = s:sub(1, n)
  local i = #s
  while i > 0 and s:byte(i) >= 128 and s:byte(i) < 192 do i = i - 1 end   -- step back over continuation bytes
  if i > 0 and s:byte(i) >= 192 then
    local lead = s:byte(i)
    local need = (lead >= 240 and 4) or (lead >= 224 and 3) or 2
    if #s - i + 1 < need then s = s:sub(1, i - 1) end
  end
  return s
end

-- Identity of the poster, as exact as the chat event allowed.
function M.sellerKey(name, guid)
  if guid then return "g:" .. guid end
  return "n:" .. tostring(name):lower()
end

-- What makes two listings from one poster "the same thing": type + item or service. Price and amount are
-- not part of it, so a changed price updates the listing instead of creating a second one.
function M.subjectKey(l)
  local subject
  if M.isService(l) then
    subject = "svc:" .. (l.profession or ""):lower() .. ":" .. (l.service or l.item_name or ""):lower()
  elseif l.item_id then
    subject = "i:" .. l.item_id
  else
    subject = "t:" .. (l.item_name or ""):lower()
  end
  return l.listing_type .. "|" .. subject
end

-- Builds a listing from one parsed entry and the facts about the chat message it came from.
--   meta = { seller, guid, ruleset, faction, channel, message, now, seq, origin }
function M.fromParsed(p, meta)
  local l = {
    listing_id = string.format("%x-%x", meta.now, meta.seq),
    schema_version = ns.SCHEMA_VERSION,
    revision = 1,
    origin = meta.origin or C.ORIGIN.CHAT,
    source_channel = meta.channel,
    source_kind = meta.kind,            -- which channel setting the line came under ("trade", "general", ...)
    relayed_by = meta.relayedBy,        -- set when another player's addon passed the line on
    listing_type = p.type,
    region = meta.region,
    ruleset = meta.ruleset,
    faction = meta.faction,
    seller_character_name = meta.seller,
    seller_character_guid = meta.guid,
    seller_identity_status = meta.guid and C.IDENTITY.GUID or C.IDENTITY.NAME,
    item_id = p.item_id,
    item_link = p.item_link,
    item_name = p.item_name,
    spell_id = p.spell_id,
    profession = p.profession,
    service = p.service,
    quantity = p.quantity,
    quantity_in_stacks = p.flags and p.flags.quantity_in_stacks or nil,
    price_copper = p.price_copper,
    price_max = p.price_max,
    price_type = p.price_type,
    negotiable = p.negotiable or false,
    tips = p.flags and p.flags.tips or nil,
    bundle_price = p.flags and p.flags.bundle_price or nil,
    price_ambiguous = p.flags and p.flags.price_ambiguous or nil,
    materials_requirement = p.materials,
    want_name = p.want_name,
    want_item_id = p.want_item_id,
    want_item_link = p.want_item_link,
    location = p.location,
    payment_method = p.payment_method,
    firm = p.firm or nil,
    confidence_fields = p.conf,
    original_message = meta.message,
    created_at = meta.now,
    updated_at = meta.now,
    last_seen_at = meta.now,
    seen_count = 1,
    status = C.STATUS.ACTIVE,
    parser_confidence = p.confidence or 0,
    owner_confirmed = false,
    is_own = meta.isOwn or false,
    sync_status = C.SYNC.LOCAL,
  }
  l.category = M.isService(l) and "SERVICE" or "ITEM"
  l.subcategory = l.profession
  l.seller_key = M.sellerKey(meta.seller, meta.guid)
  l.subject_key = M.subjectKey(l)
  return l
end

-- What an owner can set on an own listing.
M.EDITABLE = { "listing_type", "item_id", "item_link", "item_name", "quantity", "price_copper", "price_type",
  "negotiable", "profession", "service", "service_link", "spell_id", "materials_requirement", "description",
  "want_name" }

-- A complete hyperlink as the game writes it, with or without its colour: "|cff..|Hkind:data|h[Name]|h|r".
-- Anything else is refused, so a link field can never carry stray escape codes.
function M.validLink(link)
  if type(link) ~= "string" or #link > 400 or link:find("[%c]") then return nil end
  if link:find("^|c[^|]+|H%a+:[^|]*|h%[[^%]|]+%]|h|r$") or link:find("^|H%a+:[^|]*|h%[[^%]|]+%]|h$") then
    return link
  end
  return nil
end

local function clip(v, n)
  if type(v) ~= "string" then return nil end
  v = v:gsub("[%c|]", " "):gsub("^%s+", ""):gsub("%s+$", "")
  if v == "" then return nil end
  return M.cut(v, n)
end

-- Checks what the player typed. Returns true, or false and a reason for the form to show.
function M.checkFields(f)
  if type(f) ~= "table" or not TYPES[f.listing_type] then return false, "TYPE" end
  local service = f.listing_type == C.TYPE.SERVICE_OFFER or f.listing_type == C.TYPE.SERVICE_REQUEST
  if service then
    if not clip(f.profession, 32) and not clip(f.service, C.MAX_NAME_LEN) then return false, "SERVICE" end
  elseif not clip(f.item_name, C.MAX_NAME_LEN) then
    return false, "ITEM"
  end
  if f.price_copper ~= nil and (type(f.price_copper) ~= "number" or f.price_copper ~= math.floor(f.price_copper)
      or f.price_copper < 0 or f.price_copper > C.MAX_PRICE_COPPER) then return false, "PRICE" end
  if f.quantity ~= nil and (type(f.quantity) ~= "number" or f.quantity ~= math.floor(f.quantity)
      or f.quantity < 1 or f.quantity > C.MAX_QUANTITY) then return false, "QUANTITY" end
  return true
end

function M.applyFields(l, f)
  l.listing_type = f.listing_type
  l.item_id = f.item_id
  l.item_link = clip(f.item_link, 400)
  l.item_name = clip(f.item_name, C.MAX_NAME_LEN)
  l.quantity = f.quantity
  l.price_copper = f.price_copper
  l.price_type = f.price_copper and (f.price_type or C.PRICE.UNSPECIFIED) or nil
  l.price_max = nil
  l.negotiable = f.negotiable and true or false
  l.profession = clip(f.profession, 32)
  l.service = clip(f.service, C.MAX_NAME_LEN)
  l.service_link = M.validLink(f.service_link)
  l.spell_id = (type(f.spell_id) == "number" and f.spell_id > 0 and f.spell_id == math.floor(f.spell_id))
    and f.spell_id or nil
  l.materials_requirement = f.materials_requirement
  l.description = clip(f.description, C.MAX_DESCRIPTION_LEN)
  l.want_name = clip(f.want_name, C.MAX_NAME_LEN)
  l.price_ambiguous, l.bundle_price, l.tips = nil, nil, nil
  l.category = M.isService(l) and "SERVICE" or "ITEM"
  l.subcategory = l.profession
  l.parser_confidence = 1
end

-- Builds a listing the player wrote in the addon.
--   meta = { seller, guid, ruleset, faction, now, seq }
function M.fromFields(f, meta)
  local l = {
    listing_id = string.format("%x-%x-%s", meta.now, meta.seq or (meta.nextSeq and meta.nextSeq()) or 0,
      (meta.guid or meta.seller or ""):sub(-4):gsub("[^%w]", "")),
    schema_version = ns.SCHEMA_VERSION,
    revision = 1,
    origin = C.ORIGIN.MANUAL,
    ruleset = meta.ruleset,
    faction = meta.faction,
    seller_character_name = meta.seller,
    seller_character_guid = meta.guid,
    seller_identity_status = meta.guid and C.IDENTITY.GUID or C.IDENTITY.NAME,
    created_at = meta.now,
    updated_at = meta.now,
    last_seen_at = meta.now,
    confirmed_at = meta.now,
    seen_count = 1,
    status = C.STATUS.ACTIVE,
    owner_confirmed = true,
    is_own = true,
    region = meta.region,
    sync_status = C.SYNC.LOCAL,
  }
  M.applyFields(l, f)
  l.seller_key = M.sellerKey(meta.seller, meta.guid)
  l.subject_key = M.subjectKey(l)
  return l
end

-- Fields a remote listing may leave out; cleared on the stored copy when an update no longer has them.
M.OPTIONAL_REMOTE = { "item_id", "item_name", "quantity", "quantity_in_stacks", "price_copper", "price_max",
  "price_type", "profession", "service", "want_name", "description", "materials_requirement" }

-- Builds a listing from a record another player's addon announced (see Communication/Protocol.lua).
-- The poster is the character the game says sent the message, never a name inside the message.
function M.fromRemote(r, sender, now)
  local l = {
    listing_id = r.listing_id,
    schema_version = ns.SCHEMA_VERSION,
    revision = r.revision,
    origin = C.ORIGIN.SYNC,
    source_channel = r.via,
    listing_type = r.listing_type,
    seller_character_name = sender,
    seller_identity_status = C.IDENTITY.NAME,
    item_id = r.item_id,
    item_name = r.item_name,
    quantity = r.quantity,
    quantity_in_stacks = r.quantity_in_stacks,
    price_copper = r.price_copper,
    price_max = r.price_max,
    price_type = r.price_type,
    negotiable = r.negotiable or false,
    profession = r.profession,
    service = r.service,
    materials_requirement = r.materials_requirement,
    want_name = r.want_name,
    description = r.description,
    created_at = now,
    updated_at = now,
    last_seen_at = now,
    expires_at = now + math.max(60, math.min(r.expires_in or C.TTL.item, C.TTL.confirmedService)),
    seen_count = 1,
    status = r.status,
    parser_confidence = 1,
    owner_confirmed = true,
    is_own = false,
    sync_status = C.SYNC.RECEIVED,
  }
  l.category = M.isService(l) and "SERVICE" or "ITEM"
  l.subcategory = l.profession
  l.seller_key = M.sellerKey(sender, nil)
  l.subject_key = M.subjectKey(l)
  return l
end

local function isInt(v, min, max)
  return type(v) == "number" and v == math.floor(v) and v >= min and v <= max
end

local function optString(v, maxLen)
  return v == nil or (type(v) == "string" and #v <= maxLen)
end

-- True when a table loaded from disk (or, later, received from another player) is a usable listing.
-- Anything that fails is dropped: stored data is treated as untrusted.
function M.validate(l)
  if type(l) ~= "table" then return false end
  if type(l.listing_id) ~= "string" or #l.listing_id > 120 then return false end
  if not TYPES[l.listing_type] or not STATUSES[l.status] then return false end
  if type(l.seller_character_name) ~= "string" or #l.seller_character_name < 1
      or #l.seller_character_name > 64 then return false end
  if type(l.seller_key) ~= "string" or type(l.subject_key) ~= "string" then return false end
  if not isInt(l.created_at, 0, 4102444800) or not isInt(l.last_seen_at, 0, 4102444800) then return false end
  if l.expires_at ~= nil and not isInt(l.expires_at, 0, 4102444800) then return false end
  if l.price_copper ~= nil and not isInt(l.price_copper, 0, C.MAX_PRICE_COPPER) then return false end
  if l.price_max ~= nil and not isInt(l.price_max, 0, C.MAX_PRICE_COPPER) then return false end
  if l.quantity ~= nil and not isInt(l.quantity, 1, C.MAX_QUANTITY) then return false end
  if l.item_id ~= nil and not isInt(l.item_id, 1, 2147483647) then return false end
  if not optString(l.item_name, C.MAX_NAME_LEN) or not optString(l.service, C.MAX_NAME_LEN) then return false end
  if not optString(l.profession, 32) or not optString(l.item_link, 400) then return false end
  if l.service_link ~= nil and not M.validLink(l.service_link) then l.service_link = nil end
  if not optString(l.original_message, C.MAX_RAW_LEN) then return false end
  if not optString(l.description, C.MAX_DESCRIPTION_LEN) or not optString(l.want_name, C.MAX_NAME_LEN) then
    return false
  end
  if not l.item_name and not l.service and not l.profession then return false end
  if type(l.revision) ~= "number" then l.revision = 1 end
  if type(l.seen_count) ~= "number" then l.seen_count = 1 end
  if type(l.parser_confidence) ~= "number" then l.parser_confidence = 0 end
  return true
end
