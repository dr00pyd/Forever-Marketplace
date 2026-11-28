-- Forever Marketplace - crafting and player services (enchanting, portals, summons, lockpicking ...).
-- The words themselves live in Data/Language/. Pure Lua, no WoW API.
local _, ns = ...
local C = ns.C
local N = ns.Normalizer
local Lang = ns.Lang

local S = {}
ns.ServiceParser = S

local PROFESSIONS = {}
for _, p in ipairs(Lang.Professions) do PROFESSIONS[#PROFESSIONS + 1] = p end
for _, p in ipairs(Lang.Services) do PROFESSIONS[#PROFESSIONS + 1] = p end
S.PROFESSIONS = PROFESSIONS
S.PURE_SERVICE = Lang.PURE_SERVICE

-- Finds the first profession or service mentioned. Returns key, s, e, isCrafterWord or nil.
-- Every word is matched as a whole word, so "bs" or "eng" never match inside another word.
function S.findProfession(lower)
  local best
  for _, p in ipairs(PROFESSIONS) do
    for pass = 1, 2 do
      local list = pass == 1 and p.crafter or p.words
      for _, w in ipairs(list) do
        local s, e = N.findWord(lower, w)
        if not s and pass == 1 then s, e = N.findWord(lower, w .. "s") end   -- "enchanters"
        if s and (not best or s < best.s or (s == best.s and e > best.e)) then
          best = { key = p.key, s = s, e = e, crafter = pass == 1 }
        end
      end
    end
  end
  -- class words that mean a service only in context: "LF rogue for [Iron Lockbox]"
  for _, p in ipairs(PROFESSIONS) do
    if p.contextCrafter then
      local inContext = false
      for _, c in ipairs(p.context) do
        if lower:find(c, 1, true) then inContext = true break end
      end
      -- a linked item counts when it is the kind of thing in question: "[Iron Lockbox]", not "[Krol Blade]"
      if not inContext and S.linkNames then
        for _, name in ipairs(S.linkNames) do
          for _, c in ipairs(p.context) do
            if name:find(c, 1, true) then inContext = true end
          end
        end
      end
      if inContext then
        for _, w in ipairs(p.contextCrafter) do
          local s, e = N.findWord(lower, w)
          if s and (not best or s < best.s) then best = { key = p.key, s = s, e = e, crafter = true } end
        end
      end
    end
  end
  if best then return best.key, best.s, best.e, best.crafter end
  return nil
end

-- Every mention of a profession or service, in reading order: { { key, s, e }, ... }.
function S.mentions(lower)
  local out = {}
  while true do
    local key, s, e = S.findProfession(lower)
    if not key then break end
    out[#out + 1] = { key = key, s = s, e = e }
    lower = N.mask(lower, s, e)
  end
  table.sort(out, function(a, b) return a.s < b.s end)
  return out
end

-- Every distinct profession mentioned, in reading order. Returns an array of keys and the masked text.
function S.takeProfessions(lower)
  local keys, seen = {}, {}
  while true do
    local key, s, e = S.findProfession(lower)
    if not key then break end
    if not seen[key] then seen[key] = true; keys[#keys + 1] = key end
    lower = N.mask(lower, s, e)
  end
  return keys, lower
end

-- Finds every materials phrase, masks it, and says whose materials were named from the speaker's point of
-- view. Returns masked lower, "yours" | "mine" | "both" | nil.
function S.takeMaterials(lower)
  local yours, mine = false, false
  for pass = 1, 2 do
    local list = pass == 1 and Lang.Payment.MATS_YOURS or Lang.Payment.MATS_MINE
    for _, w in ipairs(list) do
      local pos = 1
      while true do
        local s, e = lower:find(w, pos, true)
        if not s then break end
        -- "my mats + tip": the materials are the speaker's, whatever comes after
        local owned = pass == 1 and lower:sub(1, s - 1):find("%f[%a]my%s+$") ~= nil
        if owned then
          mine = true
          s = lower:sub(1, s - 1):find("%f[%a]my%s+$")
        elseif pass == 1 then yours = true else mine = true end
        lower = N.mask(lower, s, e)
        -- "bring your own mats (2x Small Radiant Shard + 1x Essence of Fire)": the list of materials
        -- belongs to the phrase and is not what is offered
        local ps, pe = lower:find("^%s*%b()", e + 1)
        if ps then lower = N.mask(lower, ps, pe); e = pe end
        pos = e + 1
      end
    end
  end
  -- "your mats or mine"
  local s, e = N.findWord(lower, "or mine")
  if yours and s then mine = true; lower = N.mask(lower, s, e) end
  if yours and mine then return lower, "both" end
  return lower, (yours and "yours") or (mine and "mine") or nil
end

-- An enchant named without the word "enchant": a known enchant name, or a bonus with the slot it goes on.
-- Strict on purpose: "LF crusader strike trainer", "need recovery time" and "LF 2 more for strat" are not
-- requests for an enchant.
local HINT_FILLER = Lang.set("pls plz please on to my for a an the enchant enc ench in at now asap ty thx anyone someone")
-- The enchants a message names by their own names, in the order they stand, as written: "Crusader,
-- Spellblasting, Fiery, Lotus Claw". Only names from the list of known enchants, so nothing is guessed.
function S.enchantNames(text, lower)
  local found = {}
  local names = {}
  for _, name in ipairs(Lang.ENCHANT_NAMES) do names[#names + 1] = name end
  table.sort(names, function(a, b) return #a > #b end)          -- "fiery weapon" before "fiery"
  for _, name in ipairs(names) do
    local s, e = N.findWord(lower, name)
    if s then
      local overlaps = false
      for _, f in ipairs(found) do
        if s <= f.e and e >= f.s then overlaps = true break end
      end
      if not overlaps then found[#found + 1] = { s = s, e = e } end
    end
  end
  if #found == 0 then return nil end
  table.sort(found, function(a, b) return a.s < b.s end)
  local out = {}
  for i, f in ipairs(found) do out[i] = text:sub(f.s, f.e) end
  return N.cut(table.concat(out, ", "), C.MAX_NAME_LEN)
end

local HINT_SIZE = Lang.set("minor lesser greater superior major")
-- The craft of a thing named in the text ("[Sageblade]", "thorium shield spike"), or nil.
function S.craftOf(lower)
  for name, prof in pairs(Lang.CRAFTED_BY) do
    if N.findWord(lower, name) then return prof end
  end
  for _, name in ipairs(S.linkNames or {}) do
    if Lang.CRAFTED_BY[name] then return Lang.CRAFTED_BY[name] end
  end
  return nil
end

local HINT_STATS = Lang.set("agi agility str strength stam stamina int intellect spirit spi sp spellpower healing stats speed haste armor defense")
function S.enchantHint(lower)
  local slots = {}
  for _, slot in ipairs(Lang.ENCHANT_SLOTS) do slots[slot] = true end
  -- the enchant's name is the whole request, give or take a slot, a place and "pls"
  for _, name in ipairs(Lang.ENCHANT_NAMES) do
    local s, e = N.findWord(lower, name)
    if s then
      local rest = lower:sub(1, s - 1) .. " " .. lower:sub(e + 1)
      local only = true
      for w in rest:gmatch("[%a\128-\255']+") do
        if not (HINT_FILLER[w] or slots[w] or Lang.Locations[w]) then only = false break end
      end
      if only and not rest:find("%d") then return true end
    end
  end
  -- a bonus by its name, and where it goes: "agi on gloves", "15 str to my weapon"
  for _, slot in ipairs(Lang.ENCHANT_SLOTS) do
    for _, lead in ipairs({ "on ", "to ", "on my ", "to my " }) do
      local s = N.findWord(lower, lead .. slot)
      local before = s and lower:sub(1, s - 1):match("(%a+)%s*$")
      if before and HINT_STATS[before] then return true end
    end
  end
  -- "LF greater agility gloves", "+7 stam bracers": the bonus right before the slot, and nothing else
  do
    local rest = lower:gsub("^%s*%+?%d*%s*", "")
    local words = {}
    for w in rest:gmatch("[%a']+") do words[#words + 1] = w end
    if #words >= 2 and #words <= 4 and slots[words[#words]] and HINT_STATS[words[#words - 1]] then
      local only = true
      for i = 1, #words - 2 do
        if not (HINT_SIZE[words[i]] or HINT_FILLER[words[i]]) then only = false end
      end
      if only then return true end
    end
  end
  -- the request opens with the bonus, and says where it goes: "+3 stats on chest"
  if lower:find("^%s*%+%s*%d+%s*%%?%s*%a") or lower:find("^%s*%d+%s*%%%s*%a") then
    for _, slot in ipairs(Lang.ENCHANT_SLOTS) do
      if N.findWord(lower, "on " .. slot) or N.findWord(lower, "to " .. slot) or N.findWord(lower, "on my " .. slot)
          or N.findWord(lower, "to my " .. slot) then
        return true
      end
    end
  end
  return false
end

-- Maps whose materials to who provides them, given whether the speaker is the crafter.
-- "both" (either side can bring them) stays UNKNOWN: it is not one or the other.
function S.materialsFor(whose, offer)
  if whose == "yours" then return offer and C.MATS.CUSTOMER or C.MATS.CRAFTER end
  if whose == "mine" then return offer and C.MATS.CRAFTER or C.MATS.CUSTOMER end
  return C.MATS.UNKNOWN
end

-- Paid by a tip of the customer's choosing. Any mention of tips without an amount counts: "free tips",
-- "free, tips welcome" and "will tip" all mean the price is not a stated number.
function S.tipsOnly(lower)
  -- "no tips needed": the opposite
  if N.findWord(lower, "no tips") or N.findWord(lower, "no tip") or N.findWord(lower, "tips not needed") then
    return false
  end
  for _, pat in ipairs(Lang.Payment.TIPS_ONLY) do
    if lower:find(pat) then return true end
  end
  return N.findWord(lower, "tips") ~= nil or N.findWord(lower, "tip") ~= nil
end

-- What is left of a service text once prices, links and filler words are gone, e.g. "Crusader".
-- `text` has original case; `lower` is the masked lower-case copy (same length).
function S.describe(text, lower)
  local noise = Lang.SERVICE_NOISE
  local words = {}
  local pos = 1
  while true do
    local s, e = lower:find("[%w\128-\255%+%-'%%]+", pos)     -- bytes above 127 are parts of letters
    if not s then break end
    -- dashes used as list bullets are not part of a word: "--Crusader", "-No"
    while s <= e and lower:sub(s, s) == "-" do s = s + 1 end
    while e >= s and lower:sub(e, e) == "-" do e = e - 1 end
    local w = lower:sub(s, e)
    if w ~= "" and not noise[w] and w ~= "+" and not Lang.Locations[w] then
      words[#words + 1] = text:sub(s, e)
    end
    pos = math.max(e, s) + 1
  end
  local out = table.concat(words, " ")
  return N.cut(out, C.MAX_NAME_LEN)
end
