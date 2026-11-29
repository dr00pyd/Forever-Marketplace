-- Forever Marketplace - price detection.
-- Finds gold/silver/copper amounts in lower-case text. A price is only returned when the unit is written
-- out: a bare number is never treated as a price. Pure Lua, no WoW API.
local _, ns = ...
local C = ns.C
local N = ns.Normalizer
local Lang = ns.Lang

local P = {}
ns.PriceParser = P

local GOLD, SILVER = C.COPPER_PER_GOLD, C.COPPER_PER_SILVER

-- Reads a number at position i: digits, optionally one "." or "," followed by digits.
-- Returns value, endIndex, or nil. "1,000" and "1.000" are read as one thousand.
local function readNumber(lower, i)
  local s, e, whole, sep, frac = lower:find("^(%d+)([%.,]?)(%d*)", i)
  if not s then return nil end
  if sep ~= "" and frac == "" then
    return tonumber(whole), s + #whole - 1      -- trailing "." or "," is punctuation
  end
  if sep == "" then return tonumber(whole), e end
  if #frac == 3 and #whole <= 3 then
    return tonumber(whole .. frac), e           -- thousands separator
  end
  if #frac > 2 then return nil end
  return tonumber(whole .. "." .. frac), e
end

-- True when a unit ending just before position i is not running on into another word. Price words may be
-- glued to the unit: "5gea", "12geach", "3gobo".
local GLUED = Lang.Price.GLUED
local function unitEnds(lower, i)
  local nxt = lower:sub(i, i)
  if not N.isLetter(nxt) then return true end
  for _, w in ipairs(GLUED) do
    if lower:sub(i, i + #w - 1) == w and not N.isLetter(lower:sub(i + #w, i + #w)) then return true end
  end
  return false
end

local function skipSpace(lower, i)
  if lower:sub(i, i) == " " then return i + 1 end
  return i
end

-- Unit at position i. Returns multiplier, endIndex, kind ("g"|"s"|"c"|"k") or nil.
local function readUnit(lower, i)
  local rest = lower:sub(i, i + 7)
  local function ok(len) return unitEnds(lower, i + len) end
  if rest:find("^golds?") then
    local len = rest:find("^golds") and 5 or 4
    if ok(len) then return GOLD, i + len - 1, "g" end
    return nil
  end
  if rest:find("^silver") and ok(6) then return SILVER, i + 5, "s" end
  if rest:find("^copper") and ok(6) then return 1, i + 5, "c" end
  if rest:find("^k") then
    if rest:find("^kg") and ok(2) then return GOLD * 1000, i + 1, "k" end
    if rest:find("^k gold") and ok(6) then return GOLD * 1000, i + 5, "k" end
    if ok(1) then return GOLD * 1000, i, "k" end
    return nil
  end
  if rest:find("^gp") and ok(2) then return GOLD, i + 1, "g" end
  if rest:find("^g") then
    local nxt = lower:sub(i + 1, i + 1)
    if nxt:find("^%d") or unitEnds(lower, i + 1) then return GOLD, i, "g" end
    return nil
  end
  if rest:find("^s") then
    local nxt = lower:sub(i + 1, i + 1)
    if nxt:find("^%d") or unitEnds(lower, i + 1) then return SILVER, i, "s" end
    return nil
  end
  if rest:find("^c") then
    if rest:find("^c%.o") then return nil end    -- "c.o.d"
    local nxt = lower:sub(i + 1, i + 1)
    if unitEnds(lower, i + 1) and not nxt:find("^%d") then return 1, i, "c" end
    return nil
  end
  return nil
end

-- Reads one money amount starting at a digit. Returns copper, endIndex or nil.
local function readMoney(lower, i)
  local n, e = readNumber(lower, i)
  if not n then return nil end
  local mult, ue, kind = readUnit(lower, skipSpace(lower, e + 1))
  if not mult then return nil end
  local copper = n * mult
  local last = ue
  if kind == "g" then
    -- "5g 50s", "5g50s", "5g50" (two digits glued to the g are silver)
    local j = skipSpace(lower, last + 1)
    local n2, e2 = lower:match("^(%d%d?)()", j)
    if n2 then
      local m2, ue2, k2 = readUnit(lower, skipSpace(lower, e2))
      if m2 and k2 == "s" then
        copper = copper + tonumber(n2) * SILVER
        last = ue2
        local j3 = skipSpace(lower, last + 1)
        local n3, e3 = lower:match("^(%d%d?)()", j3)
        if n3 then
          local m3, ue3, k3 = readUnit(lower, skipSpace(lower, e3))
          if m3 and k3 == "c" then
            copper = copper + tonumber(n3)
            last = ue3
          end
        end
      elseif j == ue + 1 and not m2 then
        local nxt = lower:sub(e2, e2)
        if not nxt:find("^%d") and unitEnds(lower, e2) then
          copper = copper + tonumber(n2) * SILVER
          last = e2 - 1
        end
      end
    end
  elseif kind == "s" then
    local j = skipSpace(lower, last + 1)
    local n2, e2 = lower:match("^(%d%d?)()", j)
    if n2 then
      local m2, ue2, k2 = readUnit(lower, skipSpace(lower, e2))
      if m2 and k2 == "c" then
        copper = copper + tonumber(n2)
        last = ue2
      end
    end
  end
  copper = math.floor(copper + 0.5)
  if copper < 0 or copper > C.MAX_PRICE_COPPER then return nil end
  return copper, last
end

-- Words directly after a price that say what the price is for (Data/Language/PriceTerms.lua).
local QUALIFIERS = {}
for i, q in ipairs(Lang.Price.QUALIFIERS) do QUALIFIERS[i] = { q[1], C.PRICE[q[2]] } end
local NEGOTIABLE = Lang.Price.NEGOTIABLE_AFTER

local function readQualifier(lower, i)
  local tail = lower:sub(i, i + 20)
  for _, q in ipairs(QUALIFIERS) do
    local s, e = tail:find(q[1])
    if s then
      local nxt = tail:sub(e + 1, e + 1)
      if not N.isLetter(nxt) or tail:sub(s, e):find("stack$") or tail:sub(s, e):find("tip$") then
        if nxt == "s" then e = e + 1 end           -- "stacks", "tips"
        return q[2], i + e - 1
      end
    end
  end
  return nil, i - 1
end

local function readNegotiable(lower, i)
  local tail = lower:sub(i, i + 16)
  for _, pat in ipairs(NEGOTIABLE) do
    local s, e = tail:find(pat)
    if s and not N.isLetter(tail:sub(e + 1, e + 1)) then return true, i + e - 1 end
    if s and pat == "^%s*neg" and tail:find("^%s*negotiable") then
      local _, e2 = tail:find("^%s*negotiable")
      return true, i + e2 - 1
    end
  end
  return false, i - 1
end

-- True when the amount at position i is a comparison, not this listing's asking price:
-- "cheaper than AH (6g)", "ah is 42g", "paid 300g".
local plusSomethingElse
-- "lvl 55[4k] Water", "4k mana", "2k hp": a number with "k" that measures something. Not gold.
local MEASURED = { water = true, mana = true, hp = true, health = true, dps = true, xp = true, exp = true,
  armor = true, heal = true, healing = true, hps = true }
local function isMeasure(lower, i, e)
  if not lower:sub(i, e):find("^%d+[%.,]?%d*%s*k$") then return false end
  local word = lower:sub(e + 1, e + 16):match("^[%]%)%s]*(%a+)")
  return word ~= nil and MEASURED[word] == true
end

local function isReference(lower, i)
  local before = lower:sub(math.max(1, i - 16), i - 1)
  for _, phrase in ipairs(Lang.Price.NOT_ASKING_BEFORE) do
    local s, e = before:find(phrase, 1, true)
    if s and before:sub(e + 1):find("^[%s%(:=]*$") and not N.isLetter(before:sub(s - 1, s - 1)) then
      return true
    end
  end
  -- "... AH (6g)": the auction house named just before a bracketed amount
  if before:find("%f[%a]ah[%s%p]*%($") then return true end
  return false
end

-- "3 gold + kiss + ...": an amount with something else added that is not money is not the price.
-- ("5g + tip" and "2g + mats" are: the extra there is a term of the deal.)
local PLUS_TERMS = { tip = true, tips = true, mat = true, mats = true, materials = true, fee = true, cod = true,
  loom = true }
function plusSomethingElse(lower, e)
  local tail = lower:sub(e + 1, e + 24)
  local word = tail:match("^%s*%+%s*/?(%a+)")
  -- "20g + your mats", "5g + own mats": whose materials is a term of the deal too
  if word and tail:find("^%s*%+%s*/?%a+%s+mat") then return false end
  return word ~= nil and not PLUS_TERMS[word]
end

-- "15s cheaper than ah", "2g less than AH", "5g below ah": how far from another price, not the price
local function isDifference(lower, e)
  local tail = lower:sub(e + 1, e + 14)
  return tail:find("^%s*cheaper%f[%A]") ~= nil or tail:find("^%s*less%s+than") ~= nil
    or tail:find("^%s*below%s+ah%f[%A]") ~= nil or tail:find("^%s*under%s+ah%f[%A]") ~= nil
end

-- "your mats +25g (5g for master forge)": an amount in brackets for something besides, not the price
local function extraFor(lower, i, e)
  return lower:sub(math.max(1, i - 3), i - 1):find("%(%s*$") ~= nil
    and lower:sub(e + 1, e + 6):find("^%s*for%s+%a") ~= nil
end

-- Finds every price in `lower`. Returns an array of
--   { s, e, copper, max (range upper bound or nil), ptype, negotiable, reference }
-- ordered by position. The caller masks the spans.
function P.find(lower)
  local out = {}
  local pos = 1
  while true do
    local i = lower:find("%d", pos)
    if not i then break end
    local prev = i > 1 and lower:sub(i - 1, i - 1) or ""
    local numEnd = select(2, lower:find("^[%d%.,]+", i))
    local handled = false
    -- a number glued to a letter, "+", "#" or a link is not a price ("+15 agi", "t2", "x20")
    -- "[Arcane Crystal] x 5 - 65g": the number after "x" is the amount, never the start of a price range
    local amount = lower:sub(math.max(1, i - 3), i - 1):find("%f[%a]x%s*$") ~= nil
    if amount then
      local skip = select(2, lower:find("^[%d%.,]+", i))
      pos = (skip or i) + 1
    -- ("your mats +25g": a plus in front of an amount in gold is "plus 25 gold", not a bonus)
    elseif not (N.isLetter(prev) or (prev == "+" and not lower:find("^%d+%s*g%f[%A]", i)
        and not lower:find("^%d+%s*gold%f[%A]", i)) or prev == "#" or prev == N.OPEN) then
      local copper, e = readMoney(lower, i)
      local maxCopper
      if not copper then
        -- range with the unit only on the upper bound: "5-6g", "5 to 6g"
        local n1, e1 = readNumber(lower, i)
        if n1 then
          local j = select(2, lower:find("^%s*[%-~]%s*", e1 + 1)) or select(2, lower:find("^%s+to%s+", e1 + 1))
          if j and lower:sub(j + 1, j + 1):find("%d") then
            local c2, e2 = readMoney(lower, j + 1)
            if c2 then
              local _, _, kind = readUnit(lower, skipSpace(lower, select(2, readNumber(lower, j + 1)) + 1))
              local mult = (kind == "k") and GOLD * 1000 or (kind == "g") and GOLD or (kind == "s") and SILVER or 1
              local c1 = math.floor(n1 * mult + 0.5)
              if c1 <= c2 then copper, maxCopper, e = c1, c2, e2 end
            end
          end
        end
      else
        -- range with units on both sides: "5g-6g", "5g to 6g"
        local j = select(2, lower:find("^%s*[%-~]%s*", e + 1)) or select(2, lower:find("^%s+to%s+", e + 1))
        if j and lower:sub(j + 1, j + 1):find("%d") then
          local c2, e2 = readMoney(lower, j + 1)
          if c2 and c2 >= copper then maxCopper, e = c2, e2 end
        end
      end
      if copper then
        local ptype, qe = readQualifier(lower, e + 1)
        if ptype then e = qe end
        local neg, ne = readNegotiable(lower, e + 1)
        if neg then e = ne end
        out[#out + 1] = {
          s = i, e = e, copper = copper, max = maxCopper,
          ptype = ptype or C.PRICE.UNSPECIFIED, negotiable = neg,
          reference = isReference(lower, i) or plusSomethingElse(lower, e) or isMeasure(lower, i, e)
            or extraFor(lower, i, e) or isDifference(lower, e),
        }
        pos = e + 1
        handled = true
      end
    end
    if not handled then pos = (numEnd or i) + 1 end
  end
  return out
end

-- Words anywhere in a segment that make the price open to offers.
local NEGOTIABLE_WORDS = Lang.Payment.NEGOTIABLE

function P.isNegotiable(lower)
  for _, w in ipairs(NEGOTIABLE_WORDS) do
    if N.findWord(lower, w) then return true end
  end
  return false
end

-- "free", but not "feel free"
function P.isFree(lower)
  if N.findWord(lower, "for free") or N.findWord(lower, "free of charge") or N.findWord(lower, "no charge") then
    return true
  end
  local s, e = N.findWord(lower, "free")
  if not s or lower:sub(1, s - 1):find("feel%s*$") then return false end
  -- "any free enchanter?": free describes the person (not busy), it is not a price
  local nextWord = lower:match("^%s*([%a']+)", e + 1)
  if nextWord and ns.ServiceParser then
    local _, _, _, crafter = ns.ServiceParser.findProfession(nextWord)
    if crafter then return false end
  end
  return true
end

P.readMoney = readMoney
