-- Forever Marketplace - the addon-to-addon message format. Pure Lua, no WoW API.
--
-- One message is one line of at most 255 bytes:   <version>^<kind>^<message id>^<fields ...>
--
--   H  hello          addon version, capabilities, and whether the player is in a city with trade chat
--                     (also answers "who else is here")
--                     capabilities: the message kinds this client understands, e.g. "HLDQ". A newer client
--                     only sends a peer what that peer says it can read.
--   L  listing        the full, current state of one of the SENDER'S OWN listings
--                     (covers create, update, renew and status change: the receiver compares revisions)
--   D  delete         listing id + revision                      (the receiver keeps a tombstone)
--   Q  sync request   "send me what is listed"                   (answered with L and C messages, after a
--                     random delay of a few seconds, so a whole guild does not answer in the same instant)
--   P  ping           "is anybody there?"  Asked for by the player with /fm net ping.
--   A  answer         to a ping, naming the ping's message id. Proof that messages go both ways.
--   C  chat line      a public trade message the SENDER'S ADDON READ IN CHAT, word for word, with who
--                     wrote it, where, and how many seconds ago. Long lines go out in up to three parts:
--                     <version>^C^<message id>^<key>^<part>^<parts>^<age>^<piece of sender^channel^text>
--                     The receiver reads the line with its own parser, exactly as if it had stood in
--                     its own chat window. This is how a player far from a city sees the city's trade chat.
--
-- Rules that keep this safe and quiet:
--   * L and D: a player only ever announces their OWN listings.
--   * C: only a line the sender's addon heard in chat ITSELF is passed on. A line that arrived as C is
--     never passed on again, so a line travels exactly one step and cannot go round in a circle.
--   * C carries a key (a hash of who wrote the line and what it says). Whoever is about to pass a line on
--     waits a random moment first and stays silent if somebody else did it meanwhile; a receiver that
--     already knows the line drops it. See CommunitySync.lua.
--   * The owner of a listing is the character the game reports as the sender. A name inside a message is
--     never trusted, so nobody can change or delete somebody else's listing.
--   * Every listing carries a revision. Older revisions and anything under a tombstone are ignored.
--   * Lifetimes are sent as "seconds from now", so nobody's clock is trusted.
local _, ns = ...
local C = ns.C

local Pr = {}
ns.Protocol = Pr

Pr.VERSION = 1
Pr.PREFIX = "FMKT"
Pr.MAX_LEN = 255
local SEP = "^"

local TYPE_CODE = { SELL = "S", BUY = "B", TRADE = "T", SERVICE_OFFER = "O", SERVICE_REQUEST = "R" }
local STATUS_CODE = { ACTIVE = "A", RESERVED = "R", PAUSED = "P", SOLD = "S", CANCELLED = "C", DELETED = "D",
  EXPIRED = "E" }
local PRICE_CODE = { UNIT = "U", STACK = "K", TOTAL = "T", FEE = "F", UNSPECIFIED = "N" }
local MATS_CODE = { CUSTOMER = "C", CRAFTER = "R", UNKNOWN = "U" }

local function invert(t)
  local out = {}
  for k, v in pairs(t) do out[v] = k end
  return out
end
local TYPE_OF, STATUS_OF, PRICE_OF, MATS_OF = invert(TYPE_CODE), invert(STATUS_CODE), invert(PRICE_CODE),
  invert(MATS_CODE)

-- Text fields: the separator, "%", "|" and control bytes are written as %XX.
local function esc(s)
  return (tostring(s):gsub("[%^%%|%c]", function(ch) return ("%%%02X"):format(ch:byte()) end))
end

local function unesc(s)
  return (s:gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end))
end

local function clean(s, maxLen)
  if s == nil or s == "" then return nil end
  s = unesc(s):gsub("[%c|]", " ")
  s = ns.ListingModel.cut(s, maxLen)
  if s:gsub("%s", "") == "" then return nil end
  return s
end

local function int(s, min, max)
  if s == nil or s == "" then return nil end
  if not s:find("^%d+$") or #s > 12 then return false end
  local n = tonumber(s)
  if n < min or n > max then return false end
  return n
end

local function split(line)
  local out = {}
  local pos = 1
  while true do
    local s = line:find(SEP, pos, true)
    if not s then out[#out + 1] = line:sub(pos) break end
    out[#out + 1] = line:sub(pos, s - 1)
    pos = s + 1
  end
  return out
end

Pr.CAPABILITIES = "HLDQCPA"

function Pr.ping(msgId)
  return table.concat({ Pr.VERSION, "P", msgId }, SEP)
end

function Pr.pong(msgId, pingId)
  return table.concat({ Pr.VERSION, "A", msgId, pingId }, SEP)
end

-- ---------------------------------------------------------------------------------------------------
-- Chat lines passed on (kind C)
-- ---------------------------------------------------------------------------------------------------
Pr.CHAT_KINDS = { trade = "t", general = "g", lfg = "l", market = "m", say = "s", yell = "y" }
local CHAT_KIND_OF = invert(Pr.CHAT_KINDS)
Pr.CHAT_PART_LEN = 190
Pr.CHAT_MAX_PARTS = 3
Pr.CHAT_MAX_AGE = 3600
-- the kinds of link a trade message is read for; anything else is kept as its plain text
local WIRE_LINKS = { item = true, enchant = true, trade = true, spell = true }

-- The form in which a chat line travels and is hashed: colours gone, item links cut down to the item's
-- number, links of other kinds as plain text, and no other "|" left, so a line from the network can
-- never draw a texture or a made-up link on the receiver's screen. Running it twice changes nothing.
function Pr.compact(text)
  local kept = {}
  text = text:gsub("[%z\1-\31\127]", " ")
  text = text:gsub("|H(%a+):([^|]*)|h(.-)|h", function(kind, payload, shown)
    shown = shown:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", "")
    shown = shown:gsub("^%[", ""):gsub("%]$", ""):gsub("[|%[%]]", "")
    kind = kind:lower()
    if not WIRE_LINKS[kind] or shown == "" or #shown > C.MAX_NAME_LEN or payload:find("[^%w:%-%.]") then
      return " " .. shown .. " "
    end
    if kind == "item" then payload = payload:match("^%d+") or "" end
    if payload == "" or #payload > 80 then return " " .. shown .. " " end
    kept[#kept + 1] = "|H" .. kind .. ":" .. payload .. "|h[" .. shown .. "]|h"
    return "\1" .. #kept .. "\2"
  end)
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", "")
  text = text:gsub("|", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  text = text:gsub("\1(%d+)\2", function(n) return kept[tonumber(n)] or "" end)
  return text
end

-- Two independent 32-bit sums, written as 16 hex digits. Plain arithmetic: no bit library is needed.
local function hash16(s)
  local a, b = 5381, 40503
  for i = 1, #s do
    local byte = s:byte(i)
    a = (a * 33 + byte) % 4294967296
    b = (b * 131 + byte * 7 + 1) % 4294967296
  end
  return ("%08x%08x"):format(a, b)
end

-- The key of a chat line: who wrote it and what it says, whatever the capital letters and the colours.
-- `compacted` is Pr.compact(text).
function Pr.chatKey(sender, compacted)
  return hash16(ns.ListingModel.nameKey(sender) .. "\0" .. ns.Normalizer.lower(compacted))
end

-- Writes a chat line as one to three messages. Returns the key and a list of functions(msgId, age) ->
-- line, or nil when the line is too long to pass on. The age (seconds since the line stood in chat) is
-- given when a part is actually sent, so a part that waited in a queue still tells the truth.
function Pr.chatLines(sender, kind, text)
  local code = Pr.CHAT_KINDS[kind]
  if not code or type(sender) ~= "string" or sender == "" or #sender > 64 then return nil end
  local compacted = Pr.compact(text)
  if compacted == "" then return nil end
  local key = Pr.chatKey(sender, compacted)
  local body = table.concat({ esc(sender), code, esc(compacted) }, SEP)
  local chunks = {}
  local pos = 1
  while pos <= #body do
    local stop = math.min(#body, pos + Pr.CHAT_PART_LEN - 1)
    if stop < #body then
      -- never cut inside a character of several bytes ...
      while stop > pos do
        local nextByte = body:byte(stop + 1)
        if nextByte < 128 or nextByte >= 192 then break end
        stop = stop - 1
      end
      -- ... nor inside a %XX
      if body:sub(stop, stop) == "%" then stop = stop - 1
      elseif body:sub(stop - 1, stop - 1) == "%" then stop = stop - 2 end
    end
    if stop < pos then return nil end
    chunks[#chunks + 1] = body:sub(pos, stop)
    pos = stop + 1
  end
  if #chunks > Pr.CHAT_MAX_PARTS then return nil end
  local lines = {}
  for i, chunk in ipairs(chunks) do
    lines[i] = function(msgId, age)
      age = math.max(0, math.min(Pr.CHAT_MAX_AGE, math.floor(age or 0)))
      return table.concat({ Pr.VERSION, "C", msgId, key, i, #chunks, age, chunk }, SEP)
    end
  end
  return key, lines
end

-- Reads the joined parts of a chat line. Returns { sender, kind, text } or nil.
function Pr.chatBody(body)
  if type(body) ~= "string" or #body > Pr.CHAT_PART_LEN * Pr.CHAT_MAX_PARTS then return nil end
  local f = split(body)
  if #f ~= 3 then return nil end
  local sender = clean(f[1], 64)
  local kind = CHAT_KIND_OF[f[2]]
  if not sender or not kind then return nil end
  -- a name is a name: no spaces around it or doubled inside it, so nobody passes for somebody else
  if sender ~= sender:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "") then return nil end
  local text = Pr.compact(unesc(f[3]))
  if text == "" or #text > C.MAX_RAW_LEN then return nil end
  return { sender = sender, kind = kind, text = text }
end

-- `inCity`: the player is where trade chat is (a city with the Trade channel) right now.
function Pr.hello(msgId, addonVersion, inCity)
  return table.concat({ Pr.VERSION, "H", msgId, esc(addonVersion), Pr.CAPABILITIES, inCity and 1 or 0 }, SEP)
end

function Pr.request(msgId)
  return table.concat({ Pr.VERSION, "Q", msgId }, SEP)
end

function Pr.delete(msgId, listingId, revision)
  return table.concat({ Pr.VERSION, "D", msgId, esc(listingId), revision }, SEP)
end

-- Encodes one own listing. Long texts are shortened so the line always fits.
function Pr.listing(msgId, l, now)
  local expiresIn = math.max(0, math.floor((l.expires_at or now) - now))
  local head = {
    Pr.VERSION, "L", msgId, esc(l.listing_id), l.revision or 1,
    TYPE_CODE[l.listing_type] or "", STATUS_CODE[l.status] or "A",
    l.item_id or "", l.quantity or "", l.quantity_in_stacks and 1 or 0,
    l.price_copper or "", l.price_max or "", PRICE_CODE[l.price_type or ""] or "", l.negotiable and 1 or 0,
    MATS_CODE[l.materials_requirement or ""] or "", expiresIn,
  }
  local texts = { l.item_name or "", l.profession or "", l.service or "", l.want_name or "", l.description or "" }
  local limits = { 60, 24, 60, 40, 80 }
  local line
  for _ = 1, 6 do
    local parts = {}
    for i, v in ipairs(head) do parts[i] = tostring(v) end
    for i, t in ipairs(texts) do parts[#parts + 1] = esc(ns.ListingModel.cut(t, limits[i])) end
    line = table.concat(parts, SEP)
    if #line <= Pr.MAX_LEN then return line end
    -- too long: give up the description first, then shorten the rest
    if limits[5] > 0 then limits[5] = 0 else
      for i = 1, 4 do limits[i] = math.floor(limits[i] * 0.7) end
    end
  end
  return nil
end

-- Decodes a line. Returns a message table, or nil and a reason. Everything is validated: a line from the
-- network is untrusted text.
--   { kind = "H", id, addonVersion }            { kind = "Q", id }
--   { kind = "D", id, listing_id, revision }    { kind = "L", id, record = { ... } }
--   { kind = "C", id, key, part, parts, age, chunk }
function Pr.decode(line)
  if type(line) ~= "string" or #line > Pr.MAX_LEN or #line < 5 then return nil, "LENGTH" end
  local f = split(line)
  local version = tonumber(f[1])
  if not version then return nil, "VERSION" end
  if version > Pr.VERSION then return nil, "NEWER" end        -- a newer addon: ignored, not an error
  local kind, id = f[2], f[3]
  if not id or not id:find("^[%w%-]+$") or #id > 24 then return nil, "ID" end
  if kind == "H" then
    local caps = f[5]
    if caps and not caps:find("^%u+$") then caps = nil end
    return { kind = "H", id = id, addonVersion = clean(f[4], 16) or "?", capabilities = caps or "HLDQ",
      inCity = f[6] == "1" }
  elseif kind == "Q" then
    return { kind = "Q", id = id }
  elseif kind == "P" then
    return { kind = "P", id = id }
  elseif kind == "A" then
    local pingId = f[4]
    if not pingId or not pingId:find("^[%w%-]+$") or #pingId > 24 then return nil, "FIELDS" end
    return { kind = "A", id = id, pingId = pingId }
  elseif kind == "C" then
    local key, part, parts = f[4], int(f[5] or "", 1, Pr.CHAT_MAX_PARTS), int(f[6] or "", 1, Pr.CHAT_MAX_PARTS)
    local age = int(f[7] or "", 0, Pr.CHAT_MAX_AGE)
    if not key or not key:find("^%x+$") or #key ~= 16 or not part or not parts or part > parts or not age
        or #f < 8 then
      return nil, "FIELDS"
    end
    local chunk = table.concat(f, SEP, 8)
    if chunk == "" or #chunk > Pr.CHAT_PART_LEN then return nil, "FIELDS" end
    return { kind = "C", id = id, key = key, part = part, parts = parts, age = age, chunk = chunk }
  elseif kind == "D" then
    local listingId, rev = clean(f[4], 64), int(f[5] or "", 1, 1000000)
    if not listingId or not rev then return nil, "FIELDS" end
    return { kind = "D", id = id, listing_id = listingId, revision = rev }
  elseif kind == "L" then
    if #f < 21 then return nil, "FIELDS" end
    local r = {
      listing_id = clean(f[4], 64),
      revision = int(f[5], 1, 1000000),
      listing_type = TYPE_OF[f[6]],
      status = STATUS_OF[f[7]],
      item_id = int(f[8], 1, 2147483647),
      quantity = int(f[9], 1, C.MAX_QUANTITY),
      quantity_in_stacks = f[10] == "1" or nil,
      price_copper = int(f[11], 0, C.MAX_PRICE_COPPER),
      price_max = int(f[12], 0, C.MAX_PRICE_COPPER),
      price_type = PRICE_OF[f[13]],
      negotiable = f[14] == "1",
      materials_requirement = MATS_OF[f[15]],
      expires_in = int(f[16], 0, 100000000),
      item_name = clean(f[17], C.MAX_NAME_LEN),
      profession = clean(f[18], 32),
      service = clean(f[19], C.MAX_NAME_LEN),
      want_name = clean(f[20], C.MAX_NAME_LEN),
      description = clean(f[21], C.MAX_DESCRIPTION_LEN),
    }
    for _, k in ipairs({ "item_id", "quantity", "price_copper", "price_max" }) do
      if r[k] == false then return nil, "NUMBER" end
    end
    if not r.listing_id or not r.revision or not r.listing_type or not r.status or r.expires_in == nil
        or r.expires_in == false then return nil, "FIELDS" end
    if not r.item_name and not r.profession and not r.service then return nil, "EMPTY" end
    if r.price_copper == nil then r.price_type, r.price_max = nil, nil end
    return { kind = "L", id = id, record = r }
  end
  return nil, "KIND"
end
