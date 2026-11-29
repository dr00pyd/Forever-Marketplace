-- Forever Marketplace - what went on in trade chat, without who said it.
-- One row for each listing read from public chat (heard directly or passed on by another addon): the kind
-- of listing, the item or craft, the amount and the price. It answers "how much is being sold, bought and
-- offered", which the price history alone cannot: that one keeps only prices for one item.
-- A row never holds a name, a player id, a channel, a message or any free text. No WoW API.
local _, ns = ...
local C = ns.C
local Lang = ns.Lang

local A = {}
ns.Activity = A

A.MAX_ROWS = 2000
A.MAX_AGE = 14 * 24 * 60 * 60
A.REPEAT = 30 * 60               -- the same listing again within this time is the same row
A.PASSED_ON_MAX = 2 * 60 * 60    -- a line passed on by another addon is dated when it was said, if that is this recent

-- t when (unix seconds)
-- y kind: "S" selling, "B" buying, "T" trade, "O" service offered, "R" service asked for
-- i item id                      q amount (items, never stacks)
-- p price in copper (0 = free)   u what the price is for: "u" one item, "s" a stack, "l" the whole lot
-- pr craft or service key        sp spell id of the recipe, when the listing names exactly one
-- w item id wanted in a trade    m whose materials: "c" the customer's, "k" the crafter's
-- f "alliance" or "horde"        r ruleset, left out when it is not known
local ROW = { t = "number", y = "string", i = "number", q = "number", p = "number", u = "string", pr = "string",
  sp = "number", w = "number", m = "string", f = "string", r = "string" }
local KIND = { [C.TYPE.SELL] = "S", [C.TYPE.BUY] = "B", [C.TYPE.TRADE] = "T",
  [C.TYPE.SERVICE_OFFER] = "O", [C.TYPE.SERVICE_REQUEST] = "R" }
local KIND_OK = { S = true, B = true, T = true, O = true, R = true }
local UNIT = { [C.PRICE.UNIT] = "u", [C.PRICE.STACK] = "s", [C.PRICE.TOTAL] = "l" }

-- the fixed list of craft and service keys: only these are ever written
local CRAFTS = {}
for _, list in ipairs({ Lang.Professions or {}, Lang.Services or {} }) do
  for _, entry in ipairs(list) do CRAFTS[entry.key] = true end
end
A.CRAFTS = CRAFTS

local rows = {}
local lately = {}                -- poster and listing -> when its row was written; in memory only, never saved

local function wholeNumber(v, low, high)
  return type(v) == "number" and v == math.floor(v) and v >= low and v <= high
end

local function trim(now)
  local first = 1
  while rows[first] and (now - rows[first].t > A.MAX_AGE or #rows - first + 1 > A.MAX_ROWS) do first = first + 1 end
  if first > 1 then
    local n = #rows
    for i = first, n do rows[i - first + 1] = rows[i] end
    for i = n - first + 2, n do rows[i] = nil end
  end
end

-- Called with the saved table. Anything that is not a row of the shape above is dropped, and so is every
-- key a row should not have: the file on disk can have been edited.
function A.attach(backing, now)
  rows = backing
  lately = {}
  local kept = {}
  for i = 1, #rows do
    local r = rows[i]
    if type(r) == "table" and wholeNumber(r.t, 1, 4294967295) and KIND_OK[r.y] then
      for key, value in pairs(r) do
        if ROW[key] == nil or type(value) ~= ROW[key] then r[key] = nil end
      end
      if r.pr and not CRAFTS[r.pr] then r.pr = nil end
      if r.i or r.pr then kept[#kept + 1] = r end
    end
  end
  for key in pairs(rows) do rows[key] = nil end
  table.sort(kept, function(a, b) return a.t < b.t end)
  for i, r in ipairs(kept) do rows[i] = r end
  if now then trim(now) end
end

-- The row for a listing, or nil when it has nothing that can be named by an id or a key.
function A.rowFor(l, now, spellId)
  local kind = KIND[l.listing_type]
  if not kind then return nil end
  local service = kind == "O" or kind == "R"
  local item = wholeNumber(l.item_id, 1, 2147483647) and l.item_id or nil
  local craft = (type(l.profession) == "string" and CRAFTS[l.profession]) and l.profession or nil
  if service then
    if not craft and not item then return nil end
  elseif not item then
    return nil
  end
  local row = { t = now, y = kind, i = item, pr = service and craft or nil }
  if service then
    -- spellId false: the listing names more than one recipe, and none is picked
    local spell = spellId
    if spell == nil then spell = l.spell_id end
    if wholeNumber(spell, 1, 2147483647) then row.sp = spell end
    local mats = l.materials_requirement or l.materials
    if mats == C.MATS.CUSTOMER then row.m = "c" elseif mats == C.MATS.CRAFTER then row.m = "k" end
  end
  if wholeNumber(l.quantity, 1, C.MAX_QUANTITY) and not l.quantity_in_stacks then row.q = l.quantity end
  if wholeNumber(l.price_copper, 0, 2147483647) and not l.price_ambiguous and not l.price_max then
    row.p = l.price_copper
    row.u = UNIT[l.price_type]
  end
  if kind == "T" and wholeNumber(l.want_item_id, 1, 2147483647) then row.w = l.want_item_id end
  row.f = (l.faction == "Alliance" and "alliance") or (l.faction == "Horde" and "horde") or nil
  if type(l.ruleset) == "string" and l.ruleset ~= "" and l.ruleset ~= "unknown" and #l.ruleset <= 48 then
    row.r = l.ruleset
  end
  return row
end

-- Notes a listing that was read from public chat. Returns true when a row was written.
-- The same poster saying the same thing again within half an hour writes nothing.
function A.observe(l, now, spellId)
  if l.origin ~= C.ORIGIN.CHAT then return false end                    -- not typed into the addon, not shared
  if (l.parser_confidence or 0) < C.UNSURE_BELOW then return false end  -- not what the board hides as unsure
  -- A line another addon passed on arrives later than it was said, often many at once after logging in.
  -- Its row is dated when it was said, so the hour it belongs to is the right one.
  local when = now
  local said = l.last_seen_at
  if l.relayed_by and wholeNumber(said, 1, now) and now - said <= A.PASSED_ON_MAX then when = said end
  local row = A.rowFor(l, when, spellId)
  if not row then return false end
  local key = table.concat({ tostring(l.seller_key or l.seller_character_name), row.y, tostring(row.i),
    tostring(row.pr), tostring(row.sp), tostring(row.p) }, "|")
  local last = lately[key]
  if last and math.abs(when - last) < A.REPEAT then return false end
  if not last or when > last then lately[key] = when end
  rows[#rows + 1] = row
  if #rows > A.MAX_ROWS + 100 then trim(now) end
  return true
end

-- How many listings of each kind were read in the last `seconds`.
function A.counts(now, seconds)
  local out = { S = 0, B = 0, T = 0, O = 0, R = 0 }
  for i = #rows, 1, -1 do
    local r = rows[i]
    if now - r.t <= seconds then out[r.y] = (out[r.y] or 0) + 1 end
  end
  return out
end

function A.sweep(now)
  trim(now)
  for key, t in pairs(lately) do
    if now - t >= A.PASSED_ON_MAX + A.REPEAT then lately[key] = nil end
  end
end

function A.clear()
  for key in pairs(rows) do rows[key] = nil end
  lately = {}
end
