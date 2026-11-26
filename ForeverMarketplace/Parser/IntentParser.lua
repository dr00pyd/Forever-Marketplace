-- Forever Marketplace - what a trade message wants: sell, buy, trade, offer a service, ask for one.
-- The words themselves live in Data/Language/TradeIntent.lua. Pure Lua, no WoW API.
local _, ns = ...
local N = ns.Normalizer
local Lang = ns.Lang.Intent

local I = {}
ns.IntentParser = I

-- Longer phrases first, so "wtb" is never read inside a longer phrase.
local KEYWORDS = {}
for i, kw in ipairs(Lang.KEYWORDS) do KEYWORDS[i] = kw end
table.sort(KEYWORDS, function(a, b) return #a[1] > #b[1] end)

function I.looksLikeGroupOrGuild(lower)
  for _, w in ipairs(Lang.NOT_TRADE) do
    if N.findWord(lower, w) then return true end
  end
  if lower:find("lf%d+m") then return true end
  return false
end

-- Returns an array of { s, e, type, strong, word, abbr, follow } ordered by position. Every phrase is
-- matched as a whole word; overlapping matches are dropped in favour of the longer phrase.
function I.find(lower)
  local found = {}
  for _, kw in ipairs(KEYWORDS) do
    local pos = 1
    while true do
      local s, e = N.findWord(lower, kw[1], pos)
      if not s then break end
      local free = true
      for _, f in ipairs(found) do
        if s <= f.e and e >= f.s then free = false break end
      end
      if free then
        found[#found + 1] = { s = s, e = e, type = kw[2], strong = kw[3], word = kw[1],
          abbr = Lang.ABBREVIATIONS[kw[1]], follow = kw[4] }
      end
      pos = e + 1
    end
  end
  table.sort(found, function(a, b) return a.s < b.s end)
  return found
end

-- "anyone selling [X]?" is a request to buy, "anyone buying [X]?" an offer to sell.
function I.isAsking(lower, intent)
  local before = lower:sub(math.max(1, intent.s - 14), intent.s - 1)
  for _, pat in ipairs(Lang.ASKING_PREFIXES) do
    if before:find(pat) then return true end
  end
  -- "anyone have [X] for sale?": the question comes earlier in the same sentence
  local sentence = lower:sub(1, intent.s - 1)
  for _, phrase in ipairs(Lang.ASKING_ANYWHERE) do
    if N.findWord(sentence, phrase) then return true end
  end
  return false
end

-- Gold selling and adverts for web sites.
function I.looksLikeRMT(lower)
  for _, mark in ipairs(Lang.RMT_PLAIN) do
    if lower:find(mark, 1, true) then return true end
  end
  for _, pat in ipairs(Lang.RMT_PATTERNS) do
    if lower:find(pat) then return true end
  end
  for _, w in ipairs(Lang.RMT_WORDS) do
    if N.findWord(lower, w) then return true end
  end
  for _, phrase in ipairs(Lang.RMT_GOLD) do
    local s, e = N.findWord(lower, phrase)
    if s then
      local nextWord = lower:match("^%s*(%a+)", e + 1)
      local item = false
      for _, w in ipairs(Lang.GOLD_ITEMS) do
        if nextWord == w then item = true end
      end
      if not item then return true end
    end
  end
  return false
end

-- "what level do I need for ...?": a question about the game.
-- Returns false, or the position up to which the line is that question (its first "?", or its end).
function I.opensAsQuestion(lower)
  local first, second = lower:match("^%s*(%a+)%s*([%a%d]*)")
  if not first then return false end
  local opener = false
  for _, w in ipairs(Lang.QUESTION_OPENERS) do
    if first == w then opener = true end
  end
  if not opener then return false end
  -- "is anyone ...", "are there any ...", "do we have ..." ask for somebody: a real request
  for _, w in ipairs(Lang.QUESTION_ABOUT_PEOPLE) do
    if second == w then return false end
  end
  return lower:find("?", 1, true) or #lower
end

-- "WTS [X] jk its BoP": the poster took it back.
function I.isRetracted(lower)
  for _, w in ipairs(Lang.RETRACTIONS) do
    if N.findWord(lower, w) then return true end
  end
  return false
end

function I.hasContact(lower)
  for _, w in ipairs(Lang.CONTACT) do
    if lower:find(w, 1, true) then return true end
  end
  return false
end
