-- Forever Marketplace - chat text normalisation.
-- Turns a raw chat line into plain text plus a list of the hyperlinks it held. Pure Lua, no WoW API.
local _, ns = ...
local C = ns.C

local N = {}
ns.Normalizer = N

-- Link placeholders: "\1<index>\2". The filler byte marks text an extractor has already consumed.
N.OPEN, N.CLOSE, N.FILL = "\1", "\2", "\127"

local LINK_KINDS = {
  item = "item",
  enchant = "enchant",
  spell = "spell",
  trade = "trade",
  tradeskill = "trade",
}

-- Lower case for A-Z only. The built-in lower() follows the system's language settings on some machines
-- and then changes bytes inside accented (UTF-8) letters, which breaks the text.
local function lower(s)
  return (s:gsub("[A-Z]", function(c) return string.char(c:byte() + 32) end))
end
N.lower = lower

local function trim(s)
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end
N.trim = trim

-- Cuts a text to at most n bytes without leaving half of a multi-byte (UTF-8) character at the end.
function N.cut(s, n)
  if #s <= n then return s end
  local i = n
  while i > 0 do
    local b = s:byte(i + 1)
    if not b or b < 128 or b >= 192 then break end     -- the next byte starts a character: clean cut
    i = i - 1
  end
  return s:sub(1, i)
end

-- Typographic characters people paste into chat, as the plain ones the rest of the parser knows.
local TYPOGRAPHY = {
  { "\226\128\162", " , " }, { "\194\183", " , " }, { "\226\151\143", " , " }, { "\226\128\163", " , " },  -- bullets
  { "\226\128\147", "-" }, { "\226\128\148", "-" },                                       -- dashes
  { "\226\128\152", "'" }, { "\226\128\153", "'" }, { "\226\128\156", '"' }, { "\226\128\157", '"' },
  { "\226\128\166", "..." }, { "\194\160", " " },
}

-- Removes control bytes and the bytes we use as markers, so chat text can never forge a placeholder.
local function sanitize(s)
  return (s:gsub("[%z\1-\8\11-\31\127]", " "))
end

-- Parses one hyperlink. Returns a link record, or nil when it is not something that can be traded.
local function linkRecord(kind, payload, text)
  local what = LINK_KINDS[kind]
  if not what then return nil end
  local name = text:gsub("^%[", ""):gsub("%]$", "")
  name = trim(name)
  if name == "" or #name > C.MAX_NAME_LEN then return nil end
  local id = tonumber(payload:match("^(%d+)"))
  if not id or id <= 0 or id > 2147483647 then return nil end
  return { kind = what, id = id, name = name }
end

-- Returns: text (original case), lower (same length, lower case), links (array of records).
-- Colour codes, textures and raid markers are removed; tradeable links become placeholders.
function N.normalize(raw)
  if type(raw) ~= "string" then return "", "", {} end
  if #raw > C.MAX_RAW_LEN then raw = raw:sub(1, C.MAX_RAW_LEN) end   -- hyperlinks make raw lines long
  local s = sanitize(raw)
  local links = {}

  -- |Hkind:payload|h[Text]|h
  s = s:gsub("|H([^:|]+):([^|]*)|h(.-)|h", function(kind, payload, text)
    -- the visible text may itself carry colour codes
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", "")
    local rec = linkRecord(lower(kind), payload, text)
    if rec then
      rec.link = "|H" .. kind .. ":" .. payload .. "|h[" .. rec.name .. "]|h"
      links[#links + 1] = rec
      return " " .. N.OPEN .. #links .. N.CLOSE .. " "
    end
    -- A profession link ("|Htrade:Player-...:13920:333|h[Enchanting]|h") stays in the text as the craft's
    -- name. The game lets a player link only their own craft, so the parser is told one was there.
    if LINK_KINDS[lower(kind)] == "trade" then links.ownCraft = (text:gsub("[%[%]]", "")) end
    return " " .. text:gsub("[%[%]]", "") .. " "
  end)

  s = s:gsub("|c%x%x%x%x%x%x%x%x", "")
  s = s:gsub("|cn[^:|]*:", "")
  s = s:gsub("|r", "")
  -- "[Name]" typed without a link: kept as the name, word for word. No item id comes with it.
  -- Not everything in brackets is a name: "[WTS]", "[BoE]", "[10g ea]" and "[2. Trade]" are tags. Those
  -- lose their brackets and stay ordinary words (N.bracketIsName is set by the chat parser).
  s = s:gsub("%[([^%[%]|" .. N.OPEN .. N.CLOSE .. "]+)%]", function(inner)
    local name = trim(inner)
    if #name < 3 or #name > C.MAX_NAME_LEN or not name:find("[%a\128-\255][%a\128-\255]") then return nil end
    if N.bracketIsName and not N.bracketIsName(lower(name)) then return " " .. name .. " " end
    links[#links + 1] = { kind = "item", name = name, bracket = true }
    return " " .. N.OPEN .. #links .. N.CLOSE .. " "
  end)
  s = s:gsub("|T[^|]*|t", " ")
  s = s:gsub("|A[^|]*|a", " ")
  s = s:gsub("|K[^|]*|k", " ")
  s = s:gsub("||", "/")
  s = s:gsub("|", " ")
  if s:find("[\194\226]") then
    for _, pair in ipairs(TYPOGRAPHY) do s = s:gsub(pair[1], pair[2]) end
  end
  s = s:gsub("{[%a]+%d?}", " ")        -- raid target icons: {star}, {rt1}
  s = s:gsub("%s+", " ")
  s = trim(s)
  s = N.cut(s, C.MAX_MESSAGE_LEN)
  -- unmistakable typing slips are corrected before anything reads the text
  local fixes = ns.Lang and ns.Lang.Misspellings
  if fixes then
    s = s:gsub("[A-Za-z]+", function(word)
      local right = fixes[lower(word)]
      if right then return right end
    end)
  end
  return s, lower(s), links
end

-- Replaces text[s..e] with filler bytes of the same length.
function N.mask(text, s, e)
  if e < s then return text end
  return text:sub(1, s - 1) .. string.rep(N.FILL, e - s + 1) .. text:sub(e + 1)
end

function N.isLetter(ch)
  return ch ~= nil and ch ~= "" and ch:find("^[%a\128-\255]") ~= nil
end

-- True when the word at lower[s..e] is not glued to letters or digits on either side.
function N.isWord(lower, s, e)
  local before = s > 1 and lower:sub(s - 1, s - 1) or ""
  local after = lower:sub(e + 1, e + 1)
  if before:find("^[%w\128-\255]") then return false end
  if after:find("^[%w\128-\255]") then return false end
  return true
end

-- Finds `word` as a whole word in `lower` from `init`. Returns start, end or nil.
function N.findWord(lower, word, init)
  local pos = init or 1
  while true do
    local s, e = lower:find(word, pos, true)
    if not s then return nil end
    if N.isWord(lower, s, e) then return s, e end
    pos = s + 1
  end
end

-- Plain version of a message for duplicate detection: lower case, links as "[name]", single spaces,
-- punctuation and numbers kept (a changed price must give a different text).
function N.fingerprint(raw)
  local text, lower, links = N.normalize(raw)
  local out = lower:gsub(N.OPEN .. "(%d+)" .. N.CLOSE, function(i)
    local l = links[tonumber(i)]
    return l and ("[" .. lower(l.name) .. "]") or ""
  end)
  out = out:gsub("%s+", " ")
  return trim(out)
end
