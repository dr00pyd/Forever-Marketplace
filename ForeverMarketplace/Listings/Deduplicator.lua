-- Forever Marketplace - is this the same listing again?
-- The same message can arrive several times (posted in two channels, reposted every few minutes, posted
-- again with a new price). Each case is told apart here so the list never fills with copies.
-- Pure Lua, no WoW API.
local _, ns = ...

local D = {}
ns.Deduplicator = D

D.RESULT = {
  NEW = "NEW",                -- nothing like it from this poster
  DUPLICATE = "DUPLICATE",    -- the very same message again within moments (seen in a second channel)
  REPOST = "REPOST",          -- posted again unchanged: renews the lifetime
  PRICE_UPDATE = "PRICE_UPDATE",
  QUANTITY_UPDATE = "QUANTITY_UPDATE",
  DETAILS_UPDATE = "DETAILS_UPDATE", -- same subject and price, other wording or terms
}

D.DUPLICATE_WINDOW = 3        -- seconds within which an identical message is one and the same post

local function same(a, b)
  return a == b
end

-- Compares an incoming listing with the one already stored under the same poster and subject.
function D.classify(existing, incoming, now)
  if not existing then return D.RESULT.NEW end
  local priceSame = same(existing.price_copper, incoming.price_copper)
    and same(existing.price_max, incoming.price_max)
    and same(existing.price_type, incoming.price_type)
  if not priceSame then return D.RESULT.PRICE_UPDATE end
  if not same(existing.quantity, incoming.quantity) then return D.RESULT.QUANTITY_UPDATE end
  local detailsSame = same(existing.negotiable, incoming.negotiable)
    and same(existing.materials_requirement, incoming.materials_requirement)
    and same(existing.want_name, incoming.want_name)
    and same(existing.service, incoming.service)
  if not detailsSame then return D.RESULT.DETAILS_UPDATE end
  if existing.original_message == incoming.original_message
      and math.abs(now - (existing.last_seen_at or 0)) <= D.DUPLICATE_WINDOW then
    return D.RESULT.DUPLICATE
  end
  return D.RESULT.REPOST
end

-- Copies the fields a poster can change from the new listing onto the stored one.
function D.merge(existing, incoming, result, now)
  local R = D.RESULT
  existing.last_seen_at = now
  if result == R.DUPLICATE then return existing end
  existing.seen_count = (existing.seen_count or 1) + 1
  existing.original_message = incoming.original_message
  existing.source_channel = incoming.source_channel
  existing.source_kind = incoming.source_kind
  existing.relayed_by = incoming.relayed_by
  existing.parser_confidence = incoming.parser_confidence
  if result ~= R.REPOST then
    existing.revision = (existing.revision or 1) + 1
    existing.updated_at = now
    existing.price_copper = incoming.price_copper
    existing.price_max = incoming.price_max
    existing.price_type = incoming.price_type
    existing.quantity = incoming.quantity
    existing.quantity_in_stacks = incoming.quantity_in_stacks
    existing.negotiable = incoming.negotiable
    existing.tips = incoming.tips
    existing.bundle_price = incoming.bundle_price
    existing.price_ambiguous = incoming.price_ambiguous
    existing.materials_requirement = incoming.materials_requirement
    existing.want_name = incoming.want_name
    existing.want_item_id = incoming.want_item_id
    existing.want_item_link = incoming.want_item_link
    existing.service = incoming.service
    existing.item_link = incoming.item_link or existing.item_link
  end
  return existing
end
