-- Forever Marketplace - item names written as plain text ("WTS runecloth bags 5g").
-- A real item link always wins. Plain text is matched against the item index (Data/ItemIndex.lua) and the
-- nickname list (Data/Language/ItemAliases.lua); an item id is only set on an exact, unique match.
-- Pure Lua, no WoW API.
local _, ns = ...
local C = ns.C
local N = ns.Normalizer
local Lang = ns.Lang

local It = {}
ns.ItemParser = It

local EDGE_NOISE = Lang.Terms.EDGE_NOISE
local CHATTER = Lang.Terms.CHATTER
local LOCATIONS = Lang.Locations

-- True when the text names a tradeable thing ("bags", "potions"). "mats" only counts right after a
-- profession ("enchanting mats"): elsewhere it is a term of the deal ("paying for mats", "your mats").
function It.hasItemWord(lower)
  for _, w in ipairs(Lang.Terms.ITEM_WORDS) do
    local s = N.findWord(lower, w)
    if s then
      if w ~= "mats" and w ~= "materials" then return true end
      -- the profession word is masked or still there just before it
      local before = lower:sub(math.max(1, s - 16), s - 1)
      if before:find("[%a" .. N.FILL .. "]%s$") and ns.ServiceParser.findProfession(before) then return true end
    end
  end
  return false
end

-- What players type in front of a recipe's name -> how the game names that kind of item.
local RECIPE_KINDS = { recipe = "recipe", recipes = "recipe", plans = "plans", plan = "plans", pattern = "pattern",
  patterns = "pattern", formula = "formula", formulas = "formula", schematic = "schematic",
  schematics = "schematic", manual = "manual", design = "design", technique = "technique" }

-- Looks a lower-case name up in the index, also trying the singular. Returns id (0 = shared name) or nil.
local function indexLookup(name)
  local index = ns.ItemIndex
  if not index then return nil end
  local id = index[name]
  if id ~= nil then return id end
  if name:sub(-3) == "ies" then
    id = index[name:sub(1, -4) .. "y"]
    if id ~= nil then return id end
  end
  if name:sub(-2) == "es" then
    id = index[name:sub(1, -3)]
    if id ~= nil then return id end
  end
  if name:sub(-1) == "s" then
    id = index[name:sub(1, -2)]
    if id ~= nil then return id end
  end
  return nil
end

-- Resolves a cleaned plain-text name. Returns
--   itemId (nil when unknown or shared), displayName, confidence
-- Never guesses: an id is returned only for an exact match on a name that one item alone carries.
function It.resolve(name)
  local low = name:lower()
  local alias = Lang.ItemAliases[low]
  if alias then
    local id = indexLookup(alias:lower())
    return (id and id > 0) and id or nil, alias, 0.85
  end
  local id = indexLookup(low)
  if id ~= nil then
    return id > 0 and id or nil, name, 0.9
  end
  -- "Recipe Transmute Arcanite" / "formula enchant weapon crusader": the item is named "Recipe: ..."; the
  -- colon is lost in cleaning or never typed. Only an exact match on the full name counts.
  local kind, rest = low:match("^(%a+) (.+)$")
  if kind and RECIPE_KINDS[kind] then
    local rid = indexLookup(RECIPE_KINDS[kind] .. ": " .. rest)
    if rid ~= nil then
      return rid > 0 and rid or nil, name:sub(1, #kind) .. ":" .. name:sub(#kind + 1), 0.9
    end
  end
  -- the longest run of leading words that is a known item ("runecloth bag great for alts")
  local words = {}
  for w in name:gmatch("%S+") do words[#words + 1] = w end
  for n = #words - 1, 2, -1 do
    local prefix = table.concat(words, " ", 1, n)
    local pid = indexLookup(prefix:lower())
    if pid ~= nil then
      return pid > 0 and pid or nil, prefix, 0.8
    end
  end
  return nil, name, 0.5
end

-- Cleans a text chunk into an item name. Returns name, quantity or nil when nothing usable is left.
-- `text` has the original case, `lower` is its lower-case copy; masked bytes are skipped.
function It.cleanName(text, lower)
  local words, lows = {}, {}
  local pos = 1
  local dashAt                       -- the words before a dash standing alone (" - ")
  while true do
    local s, e = lower:find("[%w\128-\255'%-%+%%:%.]+", pos)
    if not s then break end
    local raw = lower:sub(s, e)
    if not dashAt and #words > 0 and raw:find("^%-+$") and lower:sub(s - 1, s - 1):find("%s")
        and lower:sub(e + 1, e + 1):find("^%s") then
      dashAt = #words
    end
    local lead = #raw:match("^[%-:%.']*")
    local w = raw:sub(lead + 1):gsub("[%-:%.']+$", "")
    if w ~= "" then
      words[#words + 1] = text:sub(s + lead, s + lead + #w - 1)
      lows[#lows + 1] = w
    end
    pos = e + 1
  end
  local first, last = 1, #words
  local function isEdge(w) return EDGE_NOISE[w] or LOCATIONS[w] ~= nil end
  while first <= last and isEdge(lows[first]) do first = first + 1 end
  while last >= first and isEdge(lows[last]) do last = last - 1 end
  -- a bare number after the name is neither part of it nor a price ("flask of the titans 47")
  while last >= first and lows[last]:find("^%d+$") do
    last = last - 1
    while last >= first and isEdge(lows[last]) do last = last - 1 end
  end
  if first > last then return nil end

  local qty
  if lows[first]:find("^%d+$") and first < last then
    local n = tonumber(lows[first])
    if n and n >= 1 and n <= C.MAX_QUANTITY then qty = n; first = first + 1 end
    while first <= last and EDGE_NOISE[lows[first]] do first = first + 1 end
    if first > last then return nil end
  end
  -- "Skullflame shield - better price than in AH": the name, then a remark after a dash
  if last - first + 1 > 6 and dashAt and dashAt >= first and dashAt < last then
    last = dashAt
    while last >= first and isEdge(lows[last]) do last = last - 1 end
    if first > last then return nil end
  end
  if last - first + 1 > 6 then return nil end        -- a sentence, not a name

  local hasWord = false
  for i = first, last do
    if CHATTER[lows[i]] then return nil end
    if lows[i]:find("[%a\128-\255][%a\128-\255][%a\128-\255]") then hasWord = true end
  end
  local name = table.concat(words, " ", first, last)
  if last == first and Lang.Terms.GENERIC[lows[first]] then return nil end   -- "selling stuff"
  -- short nicknames ("lbs", "gee") are names only when the nickname list knows them
  if not hasWord and not Lang.ItemAliases[name:lower()] then return nil end
  if #name < 3 or #name > 60 then return nil end
  return name, qty
end

-- Splits text[s..e] at list separators. Returns { {s, e}, ... }.
function It.splitList(lower, s, e)
  local chunks = {}
  local start = s
  local i = s
  while i <= e do
    local ch = lower:sub(i, i)
    local sepLen
    if ch == "," or ch == ";" then
      sepLen = 1
    elseif lower:find("^ and ", i) then
      sepLen = 5
    elseif lower:find("^ & ", i) or lower:find("^ %+ ", i) or lower:find("^ / ", i) then
      sepLen = 3
    end
    if sepLen then
      chunks[#chunks + 1] = { s = start, e = i - 1 }
      start = i + sepLen
      i = start
    else
      i = i + 1
    end
  end
  chunks[#chunks + 1] = { s = start, e = e }
  return chunks
end
