-- Forever Marketplace - writing a trade message for one of the player's own listings, and posting it.
-- A message is only ever posted by the player's own click on "Post". There is no automatic posting, no
-- repeating and no posting to several channels at once.
local _, ns = ...
local C = ns.C
local U = ns.U
local M = ns.ListingModel
local T = C.TYPE

local Compose = {}
ns.Compose = Compose

Compose.MAX_LEN = 255
Compose.COOLDOWN = 20            -- seconds between two posts made through the addon
Compose.MARKET_CHANNEL = "ForeverMarket"
Compose.AD_COOLDOWN = 15 * 60    -- the "tell chat about the addon" button: once in a quarter of an hour
Compose.AD_TEXT = "Forever Marketplace: an addon that turns trade chat into a searchable board - who sells what"
  .. " and for how much, crafters, portals and lockpicking. Free on CurseForge."
local lastPost = 0

local function plainMoney(copper)
  if copper == 0 then return "free" end
  local g = math.floor(copper / C.COPPER_PER_GOLD)
  local s = math.floor((copper % C.COPPER_PER_GOLD) / C.COPPER_PER_SILVER)
  local c = copper % C.COPPER_PER_SILVER
  local out = ""
  if g > 0 then out = out .. g .. "g" end
  if s > 0 then out = out .. s .. "s" end
  if c > 0 then out = out .. c .. "c" end
  return out
end
Compose.money = plainMoney

local PRICE_WORDS = {
  [C.PRICE.UNIT] = " each", [C.PRICE.STACK] = " per stack", [C.PRICE.TOTAL] = " total", [C.PRICE.FEE] = " fee",
}

-- The item as a clickable link when the game can give one, otherwise its name in brackets.
local function itemText(l)
  if l.item_id then
    local api = rawget(_G, "C_Item")
    local _, link = U.try(type(api) == "table" and api.GetItemInfo or rawget(_G, "GetItemInfo"), l.item_id)
    link = U.str(link)
    if link then return link end
  end
  return "[" .. (l.item_name or "?") .. "]"
end

-- Builds the suggested message for a listing. The player can change it before posting.
function Compose.text(l)
  local parts = {}
  local price
  if l.price_copper then
    price = plainMoney(l.price_copper) .. (l.price_copper > 0 and (PRICE_WORDS[l.price_type] or "") or "")
  end
  if l.listing_type == T.SELL or l.listing_type == T.BUY then
    local head = (l.listing_type == T.SELL and "WTS " or "WTB ")
    if l.quantity then head = head .. l.quantity .. (l.quantity_in_stacks and " stacks " or "x ") end
    parts[#parts + 1] = head .. itemText(l)
    if price then parts[#parts + 1] = "- " .. price .. (l.negotiable and " obo" or "") .. "." end
  elseif l.listing_type == T.TRADE then
    parts[#parts + 1] = "WTT " .. itemText(l)
    -- in brackets, so it is read back as exactly this name
    if l.want_name then parts[#parts + 1] = "for [" .. l.want_name .. "]." end
  else
    local offer = l.listing_type == T.SERVICE_OFFER
    local head = offer and "LFW " or "LF "
    head = head .. (l.profession or "")
    -- the linked recipe when the player linked one: others can click it, and it is read back exactly
    local what = l.service_link or l.service
    if what then head = head .. (l.profession and " - " or "") .. what end
    parts[#parts + 1] = head .. "."
    local terms = {}
    if l.materials_requirement == C.MATS.CUSTOMER then terms[#terms + 1] = offer and "Your mats" or "Have mats" end
    if l.materials_requirement == C.MATS.CRAFTER then terms[#terms + 1] = offer and "My mats" or "Your mats" end
    if price then terms[#terms + 1] = price end
    if #terms > 0 then parts[#parts + 1] = table.concat(terms, " + ") .. "." end
  end
  if l.description then parts[#parts + 1] = l.description end
  if l.listing_type ~= T.BUY and l.listing_type ~= T.SERVICE_REQUEST then parts[#parts + 1] = "/w me!" end
  return table.concat(parts, " ")
end

-- The length the game counts: a link counts as its visible text.
function Compose.visibleLength(text)
  local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", "")
    :gsub("|H[^|]*|h(.-)|h", "%1")
  return #plain
end

-- The channels the player can post to right now: { { label, chatType, target }, ... }
function Compose.channels()
  local out = {}
  local list = { U.try(rawget(_G, "GetChannelList")) }
  for i = 1, #list, 3 do
    local id, name, disabled = U.num(list[i]), U.str(list[i + 1]), list[i + 2]
    -- (never the addons' hidden network channel: nothing typed there is seen by anybody)
    if id and name and not disabled and not (ns.Network and ns.Network.isOurs(name)) then
      out[#out + 1] = { label = id .. ". " .. name, chatType = "CHANNEL", target = id, name = name }
    end
  end
  -- Trade first, then the market channel, then the rest
  local function rank(ch)
    local low = ch.name:lower()
    if low:find("trade", 1, true) then return 1 end
    if low == Compose.MARKET_CHANNEL:lower() then return 2 end
    return 3
  end
  table.sort(out, function(a, b)
    if rank(a) ~= rank(b) then return rank(a) < rank(b) end
    return a.target < b.target
  end)
  return out
end

-- Seconds until the addon will post again, 0 when it can.
function Compose.wait(now)
  return math.max(0, Compose.COOLDOWN - (now - lastPost))
end

-- Posts `text` to `channel`. Must be called from the player's click. Returns true, or false and a reason:
-- "EMPTY", "TOO_LONG", "WAIT", "NO_CHANNEL", "FAILED".
function Compose.post(text, channel, now)
  text = U.str(text)
  if not text or text:gsub("%s", "") == "" then return false, "EMPTY" end
  text = text:gsub("[\r\n]+", " ")
  if Compose.visibleLength(text) > Compose.MAX_LEN then return false, "TOO_LONG" end
  if not channel or not channel.target then return false, "NO_CHANNEL" end
  if Compose.wait(now) > 0 then return false, "WAIT" end
  local chat = rawget(_G, "C_ChatInfo")
  local send = (type(chat) == "table" and chat.SendChatMessage) or rawget(_G, "SendChatMessage")
  if type(send) ~= "function" then return false, "FAILED" end
  -- in instances and encounters the game does not let addons send chat: say so instead of pretending
  if type(chat) == "table" and type(chat.InChatMessagingLockdown) == "function"
      and U.try(chat.InChatMessagingLockdown) == true then
    return false, "LOCKED"
  end
  local ok = pcall(send, text, channel.chatType, nil, channel.target)
  if not ok then return false, "FAILED" end
  lastPost = now
  return true
end

-- ---------------------------------------------------------------------------------------------------
-- The optional market channel: an ordinary chat channel anybody can join, with or without the addon.
-- ---------------------------------------------------------------------------------------------------
function Compose.marketChannelId()
  local id = U.num(U.try(rawget(_G, "GetChannelName"), Compose.MARKET_CHANNEL))
  if id and id > 0 then return id end
  return nil
end

function Compose.joinMarketChannel()
  if Compose.marketChannelId() then return true end
  local frameId = 1
  local chatFrame = rawget(_G, "DEFAULT_CHAT_FRAME")
  if type(chatFrame) == "table" and chatFrame.GetID then frameId = U.num(U.try(chatFrame.GetID, chatFrame)) or 1 end
  local join = rawget(_G, "JoinPermanentChannel")
  if type(join) == "function" and pcall(join, Compose.MARKET_CHANNEL, nil, frameId, 1) then return true end
  join = rawget(_G, "JoinChannelByName")
  if type(join) == "function" and pcall(join, Compose.MARKET_CHANNEL, nil, frameId) then return true end
  return false
end

function Compose.leaveMarketChannel()
  local leave = rawget(_G, "LeaveChannelByName")
  if type(leave) == "function" then pcall(leave, Compose.MARKET_CHANNEL) end
end

function Compose.resetCooldown() lastPost = 0 end

-- ---------------------------------------------------------------------------------------------------
-- Telling chat about the addon: one message, by the player's own click in Settings
-- ---------------------------------------------------------------------------------------------------
-- Trade when the player is in a city, otherwise General.
function Compose.adChannel()
  local list = Compose.channels()
  for _, want in ipairs({ "trade", "general" }) do
    for _, ch in ipairs(list) do
      if ch.name:lower():find(want, 1, true) then return ch end
    end
  end
  return nil
end

-- Seconds until the button posts again. Kept in the saved file, so a /reload does not reset it.
function Compose.adWait(now)
  local db = ns.DB.db
  local last = db and tonumber(db.adPostedAt) or nil
  if not last or last > now then return 0 end
  return math.max(0, Compose.AD_COOLDOWN - (now - last))
end

-- Must be called from the player's click. Returns true and the channel, or false and a reason as
-- Compose.post gives it ("AD_WAIT" while the quarter of an hour has not passed).
function Compose.advertise(now)
  if Compose.adWait(now) > 0 then return false, "AD_WAIT" end
  local channel = Compose.adChannel()
  if not channel then return false, "NO_CHANNEL" end
  local ok, reason = Compose.post(Compose.AD_TEXT, channel, now)
  if not ok then return false, reason end
  ns.DB.db.adPostedAt = now
  return true, channel
end
