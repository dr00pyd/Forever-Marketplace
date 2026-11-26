-- Forever Marketplace - a local record of the player's own completed trades.
-- Built from the trade window: who it was with, what changed hands. Kept on this computer only, never
-- shared. A trade is recorded only when the game itself reports "Trade complete".
local _, ns = ...
local U = ns.U
local Reviews = ns.Reviews

local T = {}
ns.TradeLog = T

T.MAX = 200
local trades = {}        -- array, newest last; this is DB.trades
local current            -- the trade window that is open now
local SLOTS = 6          -- slot 7 is "will not be traded"

function T.attach(backing)
  trades = backing
  for i = #trades, 1, -1 do
    if type(trades[i]) ~= "table" or type(trades[i].partner) ~= "string" then table.remove(trades, i) end
  end
end

function T.all() return trades end

local function readSide(infoFn)
  local items = {}
  if type(infoFn) ~= "function" then return items end
  for slot = 1, SLOTS do
    local name, _, count = U.try(infoFn, slot)
    name = U.str(name)
    if name then
      name = ns.Normalizer.cut(name, 80)
      items[#items + 1] = { name = name, count = U.num(count) or 1 }
    end
  end
  return items
end

-- Reads what is in the trade window right now. Called on every change, so the last reading before the
-- window closes is what was actually traded.
local function snapshot()
  if not current or current.closed then return end     -- after the window closed its slots read empty
  current.gave = readSide(rawget(_G, "GetTradePlayerItemInfo"))
  current.got = readSide(rawget(_G, "GetTradeTargetItemInfo"))
  current.gaveMoney = U.num(U.try(rawget(_G, "GetPlayerTradeMoney"))) or 0
  current.gotMoney = U.num(U.try(rawget(_G, "GetTargetTradeMoney"))) or 0
end

function T.onShow()
  local getName = rawget(_G, "GetUnitName") or rawget(_G, "UnitName")
  local partner = U.str(U.try(getName, "NPC", true))
  if not partner then
    -- on Forever the plain name function gives first name and surname as two values
    local first, last = U.try(rawget(_G, "UnitName"), "NPC")
    first, last = U.str(first), U.str(last)
    partner = (first and last) and (first .. " " .. last) or first
  end
  current = partner and { partner = partner } or nil
  snapshot()
end

function T.onChange()
  snapshot()
end

-- The game's own "Trade complete" message.
function T.onComplete(now)
  if not current then return nil end
  local entry = current
  current = nil
  entry.t = now
  entry.closed = nil
  if #entry.gave == 0 and #entry.got == 0 and entry.gaveMoney == 0 and entry.gotMoney == 0 then return nil end
  trades[#trades + 1] = entry
  while #trades > T.MAX do table.remove(trades, 1) end
  Reviews.countTrade(entry.partner, now)
  ns.Bus.fire("TRADE_RECORDED", entry)
  return entry
end

-- The window closed. A completed trade reports "Trade complete" around the same moment, so the pending
-- trade is only dropped a little later.
function T.onClosed()
  local closing = current
  if not closing then return end
  closing.closed = true
  local timer = rawget(_G, "C_Timer")
  if timer and timer.After then
    timer.After(2, function() if current == closing then current = nil end end)
  else
    current = nil
  end
end

function T.pending() return current end

-- One line for a recorded trade: what the player gave and what they got.
function T.describe(entry, formatMoney, L)
  local function side(items, money)
    local parts = {}
    for _, it in ipairs(items or {}) do
      parts[#parts + 1] = (it.count and it.count > 1) and (it.count .. "x " .. it.name) or it.name
    end
    if money and money > 0 then parts[#parts + 1] = formatMoney(money) end
    if #parts == 0 then return L.TRADE_NOTHING end
    return table.concat(parts, ", ")
  end
  return L.TRADE_LINE:format(side(entry.gave, entry.gaveMoney), side(entry.got, entry.gotMoney))
end
