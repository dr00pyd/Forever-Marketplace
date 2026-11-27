-- Forever Marketplace - enchants named in a listing, tied to the game's own recipe.
-- When a listing says "Crusader", and that can only be one enchant, the details show it as a link: hovering
-- it opens the game's own tooltip for the recipe, with what it does and what it takes.
--
-- A name is tied to a recipe only when both of these hold:
--   * the recipe's number is known for certain: it was read from a real recipe link in chat, or the game
--     itself confirms that the number carries exactly that name (nothing is ever looked up by guess);
--   * the name can mean one recipe only. "Crusader" and "Fiery Weapon" are names of their own. "Agility",
--     "Greater Stamina" or "+7 Stam" are bonuses that several recipes give: those are never linked.
local _, ns = ...
local U = ns.U
local N = ns.Normalizer

local Recipes = {}
ns.Recipes = Recipes

local LEARNED_MAX = 600

-- Recipes this addon expects to exist, by the number they have had since the original game, with the exact
-- name they must carry. An entry is used only after the game has answered that the number has that name.
-- `seen`: the number and name were read from a real link in Forever's chat.
local EXPECTED = {
  { id = 20034, name = "Enchant Weapon - Crusader" },
  { id = 13898, name = "Enchant Weapon - Fiery Weapon", seen = true },
  { id = 20032, name = "Enchant Weapon - Lifestealing" },
  { id = 20029, name = "Enchant Weapon - Icy Chill" },
  { id = 20033, name = "Enchant Weapon - Unholy Weapon" },
  { id = 13915, name = "Enchant Weapon - Demonslaying" },
  { id = 21931, name = "Enchant Weapon - Winter's Might" },
  { id = 13947, name = "Enchant Gloves - Riding Skill" },
  { id = 1248757, name = "Enchant Weapon - Insight", seen = true },
  { id = 1219580, name = "Enchant 2H Weapon - Spellblasting", seen = true },
}

-- Words that describe a bonus. A recipe whose own name is made of these only ("Lesser Agility", "Greater
-- Stats", "Minor Speed") shares it with other recipes, on other slots or of other sizes.
local BONUS_WORDS = ns.Lang.set([[lesser greater minor major superior mighty agility strength stamina intellect
  spirit stats health mana defense protection resistance absorption deflection speed haste healing spell power
  fire shadow frost nature arcane holy armor dodge striking impact beastslaying elemental slayer damage
  spellpower heal hp sp agi str stam int spi and of the]])

local learned = {}                 -- recipe number -> name, read from real links (saved)
local confirmed = {}               -- recipe number -> true | false, the game's answer this session
local index, indexDirty = nil, true

function Recipes.attach(saved)
  learned = type(saved) == "table" and saved or {}
  local n = 0
  for id, name in pairs(learned) do
    if type(id) ~= "number" or type(name) ~= "string" or #name > 80 then learned[id] = nil else n = n + 1 end
  end
  if n > LEARNED_MAX then
    for id in pairs(learned) do learned[id] = nil end       -- never grows without bound
  end
  indexDirty = true
end

-- What the game calls the spell with this number, or nil when it does not say (yet).
local function gameName(id)
  local spell = rawget(_G, "C_Spell")
  local name
  if type(spell) == "table" and type(spell.GetSpellName) == "function" then
    name = U.str(U.try(spell.GetSpellName, id))
    if not name and type(spell.RequestLoadSpellData) == "function" then pcall(spell.RequestLoadSpellData, id) end
  end
  if not name then
    local info = rawget(_G, "GetSpellInfo")
    if type(info) == "function" then name = U.str(U.try(info, id)) end
  end
  return name
end

-- The part of a recipe's name that players say: "Enchant Weapon - Crusader" -> "crusader".
local function spokenName(name)
  local own = name:match("^Enchant .- %- (.+)$")
  return own and N.lower(own) or nil
end

local function isBonusOnly(spoken)
  for word in spoken:gmatch("[%a']+") do
    if not BONUS_WORDS[word] then return false end
  end
  return true
end

local function buildIndex()
  local byKey, clash = {}, {}
  local function add(id, name)
    local spoken = spokenName(name)
    if not spoken or #spoken < 4 or isBonusOnly(spoken) then return end
    local keys = { spoken }
    -- "Fiery Weapon" is also said "Fiery" and "Fiery Wep"
    local short = spoken:match("^(.+) weapon$")
    if short and #short >= 4 and not isBonusOnly(short) then
      keys[#keys + 1] = short
      keys[#keys + 1] = short .. " wep"
    end
    for _, key in ipairs(keys) do
      local have = byKey[key]
      if have and have.id ~= id then
        clash[key] = true                 -- two recipes answer to this name: neither is linked by it
      else
        byKey[key] = { id = id, name = name, spoken = spoken }
      end
    end
  end
  for id, name in pairs(learned) do add(id, name) end
  local pending = false
  for _, e in ipairs(EXPECTED) do
    if not learned[e.id] then
      if confirmed[e.id] == nil then
        local name = gameName(e.id)
        if name then confirmed[e.id] = (name == e.name) else pending = true end
      end
      if confirmed[e.id] or (e.seen and confirmed[e.id] ~= false) then add(e.id, e.name) end
    end
  end
  for key in pairs(clash) do byKey[key] = nil end
  local keys = {}
  for key in pairs(byKey) do keys[#keys + 1] = key end
  table.sort(keys, function(a, b) return #a > #b end)       -- "fiery weapon" before "fiery"
  index = { byKey = byKey, keys = keys }
  indexDirty = pending                                      -- asked again later for what the game has not said yet
end

-- Remembers the recipes linked in a chat line. `links` are the link records of the normalizer.
function Recipes.learn(links)
  for _, rec in ipairs(links or {}) do
    if rec.kind == "enchant" and type(rec.id) == "number" and type(rec.name) == "string" then
      local name = rec.name:match("^[%a ]+:%s*(Enchant .+)$") or rec.name:match("^(Enchant .+ %- .+)$")
      if name and #name <= 80 and learned[rec.id] ~= name and spokenName(name) then
        local n = 0
        for _ in pairs(learned) do n = n + 1 end
        if n < LEARNED_MAX then
          learned[rec.id] = name
          indexDirty = true
        end
      end
    end
  end
end

-- The recipes a text names, in the order they stand: { { id, name, spoken }, ... }. Each recipe once.
function Recipes.inText(text)
  if type(text) ~= "string" or text == "" then return {} end
  if indexDirty or not index then buildIndex() end
  local lower = N.lower(text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
  -- every place a known name stands, then from the start of the text: the earliest wins, and where two
  -- start at the same place, the longer ("fiery weapon" over "fiery")
  local hits = {}
  for _, key in ipairs(index.keys) do
    local s, e = N.findWord(lower, key)
    if s then hits[#hits + 1] = { s = s, e = e, entry = index.byKey[key] } end
  end
  table.sort(hits, function(a, b)
    if a.s ~= b.s then return a.s < b.s end
    return a.e > b.e
  end)
  local out, taken, lastEnd = {}, {}, 0
  for _, h in ipairs(hits) do
    if h.s > lastEnd and not taken[h.entry.id] then
      taken[h.entry.id] = true
      lastEnd = h.e
      out[#out + 1] = h.entry
    end
  end
  return out
end

-- The recipes an Enchanting listing names. Other listings name none.
function Recipes.ofListing(l)
  if not l or l.profession ~= "Enchanting" then return {} end
  return Recipes.inText(l.original_message or l.service or "")
end

-- The link the game understands, shown with the name players use: hovering it opens the recipe's tooltip.
function Recipes.link(entry)
  local shown = entry.name:match("^Enchant .- %- (.+)$") or entry.name
  return "|cffffd000|Henchant:" .. entry.id .. "|h[" .. shown .. "]|h|r"
end

-- For the offline tests.
function Recipes.reset()
  learned, confirmed, index, indexDirty = {}, {}, nil, true
end
