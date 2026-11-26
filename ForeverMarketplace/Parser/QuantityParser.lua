-- Forever Marketplace - quantity detection ("20x", "x20", "(20)", "3 stacks", "20 [Item]").
-- Works on lower-case text in which prices have already been masked. Pure Lua, no WoW API.
local _, ns = ...
local C = ns.C
local N = ns.Normalizer

local Q = {}
ns.QuantityParser = Q

local function valid(n)
  return n and n >= 1 and n <= C.MAX_QUANTITY and n == math.floor(n)
end

-- Returns an array of { s, e, qty, style = "prefix"|"suffix", stacks = bool } ordered by position.
--   prefix: belongs to the item that follows ("20x [Bar]")
--   suffix: belongs to the item before it ("[Bar] x20", "[Bar] (20)")
function Q.find(lower)
  local out = {}
  local pos = 1
  while true do
    local s, e, digits = lower:find("(%d+)", pos)
    if not s then break end
    local n = tonumber(digits)
    local before = s > 1 and lower:sub(s - 1, s - 1) or ""
    local before2 = s > 2 and lower:sub(s - 2, s - 1) or before
    local after = lower:sub(e + 1, e + 12)
    local hit
    if valid(n) and #digits <= 6 then
      if before == "(" and after:sub(1, 1) == ")" then
        hit = { s = s - 1, e = e + 1, qty = n, style = "suffix" }
      elseif (before == "x" or before2 == "x ") and not N.isLetter(lower:sub(s - (before == "x" and 2 or 3), s - (before == "x" and 2 or 3))) then
        local xs = before == "x" and s - 1 or s - 2
        hit = { s = xs, e = e, qty = n, style = "suffix" }
      elseif after:find("^%s?x") and not N.isLetter(after:match("^%s?x(.?)")) and not N.isLetter(before)
          and before ~= "+" and before ~= N.OPEN then
        local _, xe = after:find("^%s?x")
        hit = { s = s, e = e + xe, qty = n, style = "prefix" }
      elseif after:find("^%s?stacks?") and not N.isLetter(before) then
        local _, xe = after:find("^%s?stacks?")
        if not N.isLetter(after:sub(xe + 1, xe + 1)) then
          hit = { s = s, e = e + xe, qty = n, style = "prefix", stacks = true }
          -- "2 stacks of [Item]"
          local _, oe = lower:find("^%s+of", hit.e + 1)
          if oe and not N.isLetter(lower:sub(oe + 1, oe + 1)) then hit.e = oe end
        end
      elseif after:find("^%s?stk") and not N.isLetter(before) then
        local _, xe = after:find("^%s?stks?")
        hit = { s = s, e = e + xe, qty = n, style = "prefix" }   -- "stk": stack or piece, so no unit
      elseif after:find("^%s*" .. N.OPEN) and (before == "" or before == " ") then
        hit = { s = s, e = e, qty = n, style = "prefix", bare = true }   -- "20 [Thorium Bar]"
      end
    end
    if hit then
      out[#out + 1] = hit
      pos = hit.e + 1
    else
      pos = e + 1
    end
  end
  return out
end

-- "20 thorium bars" -> 20, "thorium bars". Only for free-text item names.
function Q.leading(text)
  local digits, rest = text:match("^(%d+)%s+(%a.*)$")
  local n = tonumber(digits)
  if valid(n) and #digits <= 5 then return n, rest end
  return nil, text
end
