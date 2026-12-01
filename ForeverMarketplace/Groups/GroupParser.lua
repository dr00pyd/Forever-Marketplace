-- Forever Marketplace - reads a chat line as a search for a group. No game calls: testable outside the game.
--   "LF tank Hall of Thanes", "LFM LBRS tank heal 1 dps", "LF1M healer stockades"   a group wants players
--   "LFG Hall of Thanes", "DPS LFG HoT", "anyone for [Morbent Fel]?"               a player wants a group
-- Nothing is guessed: the place is named only when the line names it with a word known here, a quest only
-- from a quest link. Otherwise the line itself is what is shown.
local _, ns = ...
local N = ns.Normalizer

local G = {}
ns.GroupParser = G

G.LFM, G.LFG = "LFM", "LFG"

-- { name, category, words that mean it }. A word that could be two places ("dm") is left out.
G.PLACES = {
  { "Ragefire Chasm", "dungeon", "ragefire chasm", "ragefire", "rfc" },
  { "Wailing Caverns", "dungeon", "wailing caverns", "wailing", "wc" },
  { "Deadmines", "dungeon", "the deadmines", "deadmines", "dead mines", "deadmine", "vc" },
  { "Shadowfang Keep", "dungeon", "shadowfang keep", "shadowfang", "sfk" },
  { "Blackfathom Deeps", "dungeon", "blackfathom deeps", "blackfathom", "bfd" },
  { "Stormwind Stockade", "dungeon", "stormwind stockades", "stormwind stockade", "stockades", "stockade",
    "stocks", "stock", "stoks", "stockads", "strockades" },
  { "Gnomeregan", "dungeon", "gnomeregan", "gnomregan", "gnomer", "gnomeregon" },
  { "Razorfen Kraul", "dungeon", "razorfen kraul", "kraul", "rfk" },
  { "Scarlet Monastery", "dungeon", "scarlet monastery", "monastery", "sm" },
  { "Razorfen Downs", "dungeon", "razorfen downs", "rfd" },
  { "Uldaman", "dungeon", "uldaman", "ulda", "uld" },
  { "Zul'Farrak", "dungeon", "zul'farrak", "zulfarrak", "zul farrak", "zf" },
  { "Maraudon", "dungeon", "maraudon", "mara" },
  { "Sunken Temple", "dungeon", "sunken temple", "temple of atal'hakkar", "sunken" },
  { "Blackrock Depths", "dungeon", "blackrock depths", "brd" },
  { "Lower Blackrock Spire", "dungeon", "lower blackrock spire", "lbrs" },
  { "Upper Blackrock Spire", "dungeon", "upper blackrock spire", "ubrs" },
  { "Dire Maul", "dungeon", "dire maul", "dm east", "dm west", "dm north", "dm tribute", "dme", "dmw", "dmn" },
  { "Scholomance", "dungeon", "scholomance", "scholo" },
  { "Stratholme", "dungeon", "stratholme", "strat" },
  { "The Hall of Thanes", "dungeon", "the hall of thanes", "hall of thanes", "hot" },
  { "Demon Fall Canyon", "dungeon", "demon fall canyon", "demon fall", "dfc" },
  { "Karazhan Crypts", "dungeon", "karazhan crypts", "kara crypts" },
  { "City of Dalaran", "dungeon", "city of dalaran", "city of dal", "dalaran" },
  { "The Drowned City", "dungeon", "the drowned city", "drowned city" },
  { "Blackmaw Hold", "dungeon", "blackmaw hold", "blackmaw" },
  { "Alcaz Prison", "dungeon", "alcaz prison", "alcaz" },
  { "Excavation Site: Wetlands", "dungeon", "excavation site", "excavation" },
  { "Ruins of Lordaeron", "dungeon", "ruins of lordaeron" },
  { "The Shaper's Terrace", "dungeon", "the shaper's terrace", "shaper's terrace", "shapers terrace" },
  { "Krol'dok Stronghold", "dungeon", "krol'dok stronghold", "krol'dok", "kroldok" },
  { "Manor Mistmantle", "dungeon", "manor mistmantle", "mistmantle" },
  { "The Underbelly", "dungeon", "the underbelly", "underbelly" },
  { "Barrow Deeps", "dungeon", "barrow deeps" },
  { "Onyxia's Lair", "raid", "onyxia's lair", "onyxia", "ony" },
  { "Molten Core", "raid", "molten core", "mc" },
  { "Blackwing Lair", "raid", "blackwing lair", "bwl" },
  { "Zul'Gurub", "raid", "zul'gurub", "zulgurub", "zg" },
  { "Ruins of Ahn'Qiraj", "raid", "ruins of ahn'qiraj", "aq20" },
  { "Ahn'Qiraj Temple", "raid", "temple of ahn'qiraj", "ahn'qiraj temple", "aq40" },
  { "Naxxramas", "raid", "naxxramas", "naxx" },
  { "The Tainted Scar", "raid", "the tainted scar", "tainted scar" },
  { "Storm Cliffs", "raid", "storm cliffs" },
  { "The Crystal Vale", "raid", "the crystal vale", "crystal vale" },
  { "Nightmare Grove", "raid", "nightmare grove" },
  { "Scarlet Enclave", "raid", "scarlet enclave" },
  { "Hyjal", "raid", "mount hyjal", "hyjal" },
  { "Warsong Gulch", "pvp", "warsong gulch", "warsong", "wsg" },
  { "Arathi Basin", "pvp", "arathi basin" },
  { "Alterac Valley", "pvp", "alterac valley" },
}

local ROLE_WORDS = {
  tank = { "tank", "tanks" },
  healer = { "healer", "healers", "heal", "heals", "healz", "heala" },
  dps = { "dps", "dd", "dds", "damage dealer", "damage dealers" },
}
G.ROLES = { "tank", "healer", "dps" }

-- Lines about a guild, not about a group for tonight.
local NOT_A_GROUP = { "recruit", "guilda", "discord", "raid team", "social guild", "casual guild" }
local SIZES = { [5] = true, [10] = true, [20] = true, [25] = true, [40] = true }

local function rolesIn(text)
  local roles, any = {}, false
  for role, words in pairs(ROLE_WORDS) do
    for _, word in ipairs(words) do
      if N.findWord(text, word) then
        roles[role] = true
        any = true
        break
      end
    end
  end
  return roles, any
end

-- True when one of the words is followed, a few words on, by a role: "lf tank", "need 2 dps", "looking for a healer".
local function asksForRole(lower)
  for _, ask in ipairs({ "lf", "need", "looking for", "lfm" }) do
    local pos = 1
    while true do
      local s, e = N.findWord(lower, ask, pos)
      if not s then break end
      local _, any = rolesIn(lower:sub(e + 1, e + 26))
      if any then return true end
      pos = e + 1
    end
  end
  return false
end

-- Returns nil when the line is not a search for a group, otherwise
--   { kind = "LFM" or "LFG", roles = { tank = true, ... }, need = n, have = n, size = n,
--     places = { { name, category }, ... }, quests = { { id, name, level }, ... },
--     title = text or nil, category = "dungeon" | "raid" | "pvp" | "quest" | "other", shown = the line, plain }
function G.parse(raw)
  if type(raw) ~= "string" or #raw < 3 or #raw > 400 then return nil end
  local quests, seen = {}, {}
  for id, name in raw:gmatch("|Hquest:(%d+)[^|]*|h%[(.-)%]|h") do
    id = tonumber(id)
    if id and not seen[id] then
      seen[id] = true
      quests[#quests + 1] = { id = id, name = name }
    end
  end
  local shown = raw:gsub("|c%x%x%x%x%x%x%x%x", "")
  shown = shown:gsub("|r", "")
  shown = shown:gsub("|H.-|h(.-)|h", "%1")
  shown = N.trim((shown:gsub("%s+", " ")))
  -- the quest as another addon writes it: "[[35] Mor'Ladim (228)]"
  for level, name, id in shown:gmatch("%[%[(%d+)%+?%]%s*(.-)%s*%((%d+)%)%]") do
    id = tonumber(id)
    if id and not seen[id] then
      seen[id] = true
      quests[#quests + 1] = { id = id, name = name, level = tonumber(level) }
    end
  end
  -- what is in brackets is a name: its words say nothing about what the poster wants
  local body = shown:gsub("%[%[.-%]%]", " ")
  body = body:gsub("%b[]", " ")
  local lower = N.lower(body)

  for _, word in ipairs(NOT_A_GROUP) do
    if lower:find(word, 1, true) then return nil end
  end
  if N.findWord(lower, "guild") or N.findWord(lower, "wts") or N.findWord(lower, "wtb") then return nil end
  -- "LFM Rogue to open [Thorium Lockbox] (225)": work for a rogue, not a place in a group
  if lower:find("lockbox", 1, true) or lower:find("lockpick", 1, true) or N.findWord(lower, "to open") then return nil end
  if #body > 140 and #quests == 0 then return nil end      -- a group is asked for in a line, not a paragraph

  local places, named = {}, {}
  for _, def in ipairs(G.PLACES) do
    for i = 3, #def do
      if N.findWord(lower, def[i]) then
        if not named[def[1]] then
          named[def[1]] = true
          places[#places + 1] = { name = def[1], category = def[2] }
        end
        break
      end
    end
  end

  local kind
  local wantsGroup = N.findWord(lower, "lfg") or N.findWord(lower, "looking for group")
    or N.findWord(lower, "looking for a group") or N.findWord(lower, "lfp")
    or N.findWord(lower, "looking for party") or N.findWord(lower, "looking for a party")
  -- "LMF": the same three letters typed in a hurry; "2 spots for big game hunter": a group with room
  local wantsPlayers = N.findWord(lower, "lfm") or N.findWord(lower, "lmf") or lower:find("%f[%a]lf%s*%d+%s*m%f[%A]")
    or N.findWord(lower, "looking for more") or lower:find("%f[%a]need%s+%d+%s+more%f[%A]")
    or lower:find("%f[%d]%d+%s+spots?%f[%A]")
    or asksForRole(lower)
  if wantsPlayers then
    kind = G.LFM
  elseif wantsGroup then
    kind = G.LFG
  elseif #quests > 0 or #places > 0 then
    -- "anyone for [Morbent Fel]?", "anyone up for stockades": only with something to be up for
    for _, ask in ipairs({ "anyone for", "anyone up for", "any1 for", "anyone wanna", "anyone want to",
        "any one for", "anybody for", "someone for", "someone up for", "some1 for" }) do
      if N.findWord(lower, ask) then kind = G.LFG break end
    end
    -- "[Bloodscalp Ears] anyone ?", "anyone [[43] Big Game Hunter (208)]", "LF [[46] Mai'Zoth (206)]":
    -- a quest held up with a call for company
    if not kind and #quests > 0 then
      for _, ask in ipairs({ "anyone", "any1", "anybody", "lf", "someone", "some1", "help" }) do
        if N.findWord(lower, ask) then kind = G.LFG break end
      end
      -- "[[46] Mai'Zoth (206)] ?": a quest and a question mark, nothing else
      if not kind and lower:find("?", 1, true) and lower:find("^[%s%p]*$") then kind = G.LFG end
    end
  end
  if not kind then return nil end
  -- "LFG Hyjal Teleport": a way there is asked for, not company
  if kind == G.LFG then
    for _, word in ipairs({ "teleport", "portal", "port", "summon", "summons", "summ" }) do
      if N.findWord(lower, word) then return nil end
    end
  end
  -- "how does lfg work?": a question about the word, with nothing to go to
  if kind == G.LFG and lower:find("?", 1, true) and #quests == 0 and #places == 0 then return nil end

  local roles = rolesIn(lower)
  local need = tonumber(lower:match("%f[%a]lf%s*(%d+)%s*m%f[%A]") or lower:match("%f[%a]need%s+(%d+)%s+more%f[%A]"))
  if need and (need < 1 or need > 39) then need = nil end
  local have, size = lower:match("%f[%d](%d+)%s*/%s*(%d+)%f[%D]")
  have, size = tonumber(have), tonumber(size)
  if not (have and size and SIZES[size] and have >= 1 and have < size) then have, size = nil, nil end

  local title, category
  if #places > 0 then
    local names = {}
    for i, p in ipairs(places) do names[i] = p.name end
    title = table.concat(names, " + ")
    category = places[1].category
  elseif #quests > 0 then
    local names = {}
    for i = 1, math.min(3, #quests) do names[i] = quests[i].name end
    title = table.concat(names, ", ")
    if #quests > 3 then title = title .. " +" .. (#quests - 3) end
    category = "quest"
  else
    category = "other"
  end

  return { kind = kind, roles = roles, need = need, have = have, size = size, places = places, quests = quests,
    title = title, category = category, shown = shown }
end
