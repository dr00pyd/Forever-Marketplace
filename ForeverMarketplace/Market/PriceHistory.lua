-- Forever Marketplace - asking prices seen in listings, per item, on this computer.
-- These are prices people ASKED or OFFERED, read from listings. They are not sales: a listing does not
-- prove that anything was sold at that price, and the addon never presents them as if it did.
-- No WoW API.
local _, ns = ...
local C = ns.C

local H = {}
ns.PriceHistory = H

H.PER_ITEM = 40
H.MAX_ITEMS = 1500
H.WINDOW = 30 * 24 * 60 * 60     -- observations older than this are not counted
H.RECENT = 7 * 24 * 60 * 60      -- "lately", for the trend
H.REPEAT = 30 * 60               -- the same price again within this time is the same observation
-- item id -> array of { t, p, k, f, r }
--   t when (unix seconds), p copper for ONE item, k "S" asked by sellers or "B" offered by buyers,
--   f "alliance" or "horde" (the saved file is shared by every character of the account),
--   r the ruleset, left out when it is not known.
-- A row holds these five and nothing else: never a name, an id of a player, a message or a channel.
local prices = {}
local ROW_KEYS = { t = true, p = true, k = true, f = true, r = true }

function H.attach(backing)
  prices = backing
  for id, rows in pairs(prices) do
    if type(id) ~= "number" or type(rows) ~= "table" then
      prices[id] = nil
    else
      for i = #rows, 1, -1 do
        local r = rows[i]
        if type(r) ~= "table" or type(r.t) ~= "number" or type(r.p) ~= "number" then
          table.remove(rows, i)
        else
          for key in pairs(r) do
            if not ROW_KEYS[key] then r[key] = nil end      -- a file that was edited: only the five stay
          end
        end
      end
    end
  end
end

local function count()
  local n = 0
  for _ in pairs(prices) do n = n + 1 end
  return n
end

-- Records the price of a listing when it is a price for ONE item. A price per stack or for a whole lot
-- says nothing about one item unless the stack size is known, so it is left out.
function H.observe(l, now)
  if not l.item_id or not l.price_copper or l.price_copper <= 0 then return false end
  if l.listing_type ~= C.TYPE.SELL and l.listing_type ~= C.TYPE.BUY then return false end
  if l.price_ambiguous or l.price_max then return false end
  local unit = l.price_type == C.PRICE.UNIT
    or (l.price_type == C.PRICE.UNSPECIFIED and (l.quantity == nil or l.quantity == 1))
  if not unit or l.quantity_in_stacks then return false end
  local kind = l.listing_type == C.TYPE.SELL and "S" or "B"
  local side = (l.faction == "Alliance" and "alliance") or (l.faction == "Horde" and "horde") or nil
  local rules = (type(l.ruleset) == "string" and l.ruleset ~= "" and l.ruleset ~= "unknown") and l.ruleset or nil
  local rows = prices[l.item_id]
  if not rows then
    if count() >= H.MAX_ITEMS then
      -- forget the item that has gone longest without a new price
      local oldestId, oldest
      for id, r in pairs(prices) do
        local last = r[#r] and r[#r].t or 0
        if not oldest or last < oldest then oldestId, oldest = id, last end
      end
      if oldestId then prices[oldestId] = nil end
    end
    rows = {}
    prices[l.item_id] = rows
  end
  for i = #rows, 1, -1 do
    local r = rows[i]
    if now - r.t > H.REPEAT then break end
    if r.p == l.price_copper and r.k == kind and r.f == side and r.r == rules then return false end
  end
  rows[#rows + 1] = { t = now, p = l.price_copper, k = kind, f = side, r = rules }
  while #rows > H.PER_ITEM do table.remove(rows, 1) end
  return true
end

-- Summary of the asking prices (kind "S") or offered prices (kind "B") for an item.
-- Returns nil when there are none, else { n, median, low, high, latest (age in seconds) }.
function H.summary(itemId, kind, now)
  local rows = prices[itemId]
  if not rows then return nil end
  local values, recentValues, latest, latestPrice, sum = {}, {}, nil, nil, 0
  for _, r in ipairs(rows) do
    if r.k == kind and now - r.t <= H.WINDOW then
      values[#values + 1] = r.p
      sum = sum + r.p
      if now - r.t <= H.RECENT then recentValues[#recentValues + 1] = r.p end
      if not latest or r.t > latest then latest, latestPrice = r.t, r.p end
    end
  end
  if #values == 0 then return nil end
  local function middle(list)
    table.sort(list)
    local n = #list
    if n == 0 then return nil end
    return (n % 2 == 1) and list[(n + 1) / 2] or math.floor((list[n / 2] + list[n / 2 + 1]) / 2)
  end
  local n = #values
  local median = middle(values)
  -- the last seven days against the whole thirty (which include them): is the asking price moving?
  local recentMedian = #recentValues >= 2 and middle(recentValues) or nil
  return { n = n, median = median, average = math.floor(sum / n + 0.5), low = values[1], high = values[n],
    latest = now - latest, latestPrice = latestPrice, recentMedian = recentMedian, recentN = #recentValues }
end

-- How a listing's price compares with what has been asked before: "LOW", "HIGH", "TYPICAL", or nil when
-- there is too little to say (fewer than three earlier prices).
function H.compare(l, now)
  if not l.item_id or not l.price_copper then return nil end
  local s = H.summary(l.item_id, l.listing_type == C.TYPE.BUY and "B" or "S", now)
  if not s or s.n < 3 then return nil, s end
  if l.price_copper < s.median * 0.85 then return "LOW", s end
  if l.price_copper > s.median * 1.15 then return "HIGH", s end
  return "TYPICAL", s
end

function H.clear()
  for id in pairs(prices) do prices[id] = nil end
end
