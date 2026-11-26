-- FMProbe - development tool for Forever Marketplace. NOT part of the addon players install.
-- It answers, inside the real game, the questions that documentation cannot: which functions and frame
-- templates exist in WoW Forever, what chat events really carry, whether addon messages arrive, whether a
-- custom channel can be joined. Results go to the saved variable FMProbeDB (written on /reload or logout).
--
-- Privacy: no character name and no chat text is ever stored. A name is reduced to its shape
-- ("Aaaaa Aaaaaaa"); a chat line to its length and whether it held a link.
--
-- Commands: /fmprobe            run the static checks and print a summary
--           /fmprobe ui         open the component showcase
--           /fmprobe send       send one addon message on every distribution (run it on two characters)
--           /fmprobe channel    try to join the test channel;  /fmprobe leave  to leave it
--           /fmprobe whisper    open a prefilled whisper to your target (nothing is sent)
--           /fmprobe cursor     report what is on the cursor (pick an item up first)
--           /fmprobe report     print what has been recorded so far
local ADDON = ...
local PREFIX = "FMKTPROBE"
local CHANNEL = "FMProbeTest"
local VERSION = "0.1.0"

local db
local frame = CreateFrame("Frame")

local function say(text)
  local line = "|cff7fd4ffFMProbe|r: " .. tostring(text)
  if DEFAULT_CHAT_FRAME and pcall(DEFAULT_CHAT_FRAME.AddMessage, DEFAULT_CHAT_FRAME, line) then return end
  print(line)
end

local function isSecret(v)
  if not issecretvalue or type(v) == "nil" then return false end
  local ok, secret = pcall(issecretvalue, v)
  return (not ok) or secret == true
end

-- "Thrall Hellscream" -> "Aaaaaa Aaaaaaaaaa": the form of a name without the name.
local function shape(v)
  if type(v) == "nil" then return "nil" end
  if isSecret(v) then return "<secret>" end
  if type(v) ~= "string" then return "<" .. type(v) .. ">" end
  local s = v:gsub("[\128-\255]+", "U"):gsub("%u", "A"):gsub("%l", "a"):gsub("%d", "9")
  if #s > 40 then s = s:sub(1, 40) .. "+" end
  return s
end

local function describe(v)
  if type(v) == "nil" then return "nil" end
  if isSecret(v) then return "<secret>" end
  local t = type(v)
  if t == "string" then return "string(" .. #v .. ")" end
  if t == "number" or t == "boolean" then return t .. ":" .. tostring(v) end
  return t
end

local function resolve(path)
  local node = _G
  for part in path:gmatch("[^%.]+") do
    if type(node) ~= "table" then return nil end
    node = rawget(node, part) or node[part]
  end
  return node
end

local function record(section, key, value)
  db[section] = db[section] or {}
  db[section][key] = value
end

-- ---------------------------------------------------------------------------------------------------
-- Static checks
-- ---------------------------------------------------------------------------------------------------
local FUNCTIONS = {
  "issecretvalue", "GetBuildInfo", "GetLocale", "GetServerTime", "GetRealmName", "GetNormalizedRealmName",
  "GetRealmID", "GetCurrentRegion", "RegionalUniqueNamesEnabled", "UnitGUID", "UnitName", "UnitFullName",
  "UnitFactionGroup", "GetPlayerInfoByGUID", "Ambiguate",
  "C_ChatInfo.SendChatMessage", "SendChatMessage", "C_ChatInfo.SendAddonMessage",
  "C_ChatInfo.SendAddonMessageLogged", "C_ChatInfo.RegisterAddonMessagePrefix",
  "C_ChatInfo.IsAddonMessagePrefixRegistered", "C_ChatInfo.RequestCanLocalWhisperTarget",
  "C_ChatInfo.InChatMessagingLockdown", "C_ChatInfo.GetChannelInfoFromIdentifier",
  "ChatFrameUtil.SendTellWithMessage", "ChatFrameUtil.SendTell", "ChatFrameUtil.OpenChat",
  "ChatFrame_SendTell", "ChatFrame_OpenChat", "ChatEdit_ActivateChat",
  "JoinChannelByName", "JoinTemporaryChannel", "JoinPermanentChannel", "LeaveChannelByName",
  "GetChannelList", "GetChannelName", "GetNumDisplayChannels",
  "C_Item.GetItemInfo", "C_Item.GetItemInfoInstant", "C_Item.GetItemIconByID", "C_Item.GetItemNameByID",
  "C_Item.GetItemQualityByID", "C_Item.RequestLoadItemDataByID", "C_Item.GetItemClassInfo", "GetItemInfo",
  "C_Timer.NewTicker", "C_Timer.After", "GetCursorInfo", "ClearCursor", "C_Container.PickupContainerItem",
  "CreateScrollBoxListLinearView", "ScrollUtil.InitScrollBoxListWithScrollBar", "CreateDataProvider",
  "MenuUtil.CreateContextMenu", "PanelTemplates_SetNumTabs", "PanelTemplates_SetTab",
  "PanelTemplates_TabResize", "ButtonFrameTemplate_HidePortrait", "GetMoneyString",
  "C_CurrencyInfo.GetCoinTextureString", "GetCoinTextureString", "PlaySound", "StaticPopup_Show",
  "C_AddOns.GetAddOnMetadata", "C_GameRules.IsGameRuleActive", "GetTradePlayerItemLink",
  "GetTradeTargetItemLink", "GetPlayerTradeMoney", "GetTargetTradeMoney", "C_TradeInfo.GetTradePlayerItemLink",
}

local TEMPLATES = {
  { "Frame", "ButtonFrameTemplate" }, { "Frame", "PortraitFrameTemplate" }, { "Frame", "DefaultPanelTemplate" },
  { "Frame", "BasicFrameTemplateWithInset" }, { "Frame", "InsetFrameTemplate" }, { "Frame", "BackdropTemplate" },
  { "Button", "UIPanelButtonTemplate" }, { "Button", "UIPanelCloseButton" },
  { "Button", "PanelTabButtonTemplate" }, { "Button", "PanelTopTabButtonTemplate" },
  { "EditBox", "SearchBoxTemplate" }, { "EditBox", "InputBoxTemplate" },
  { "DropdownButton", "WowStyle1DropdownTemplate" }, { "CheckButton", "UICheckButtonTemplate" },
  { "Frame", "WowScrollBoxList" }, { "EventFrame", "MinimalScrollBar" },
  { "Frame", "SmallMoneyFrameTemplate" }, { "Slider", "MinimalSliderTemplate" },
  { "ScrollFrame", "UIPanelScrollFrameTemplate" },
}

local function staticChecks()
  db.env = {}
  local function env(key, fn, ...)
    if type(fn) ~= "function" then db.env[key] = "<missing function>" return end
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok then db.env[key] = "<error> " .. tostring(a) return end
    db.env[key] = { describe(a), describe(b), describe(c), describe(d) }
    return a, b, c, d
  end
  local version, build, _, toc = env("GetBuildInfo", GetBuildInfo)
  db.build = (version and not isSecret(version)) and (tostring(version) .. "." .. tostring(build)) or "?"
  db.interface = toc
  env("GetLocale", GetLocale)
  env("GetRealmName", GetRealmName)
  env("GetNormalizedRealmName", GetNormalizedRealmName)
  env("GetRealmID", GetRealmID)
  env("GetCurrentRegion", GetCurrentRegion)
  env("RegionalUniqueNamesEnabled", RegionalUniqueNamesEnabled)
  env("UnitFactionGroup", UnitFactionGroup, "player")
  local name = env("UnitName", UnitName, "player")
  local first, second = env("UnitFullName", UnitFullName, "player")
  db.env.UnitName_shape = shape(name)
  db.env.UnitFullName_shape = shape(first) .. " | " .. shape(second)
  local guid = env("UnitGUID", UnitGUID, "player")
  if type(guid) == "string" and not isSecret(guid) then
    local parts = 0
    for _ in guid:gmatch("[^%-]+") do parts = parts + 1 end
    db.env.UnitGUID_form = (guid:match("^(%a+)%-") or "?") .. " with " .. parts .. " parts"
  end
  if C_GameRules and Enum and Enum.GameRule then
    db.env.rules = {}
    for _, rule in ipairs({ "PvPRuleset", "RPRuleset", "HardcoreRuleset" }) do
      local id = Enum.GameRule[rule]
      db.env.rules[rule] = id ~= nil and tostring(select(2, pcall(C_GameRules.IsGameRuleActive, id))) or "no enum"
    end
  end

  db.functions = {}
  local missing = 0
  for _, path in ipairs(FUNCTIONS) do
    local t = type(resolve(path))
    db.functions[path] = t
    if t ~= "function" then missing = missing + 1 end
  end

  db.templates = {}
  local badTemplates = 0
  for _, entry in ipairs(TEMPLATES) do
    -- a named, hidden holder: templates add keys and child names to their parent, never to UIParent
    FMProbeHolder = FMProbeHolder or CreateFrame("Frame", "FMProbeHolder", UIParent)
    FMProbeHolder:Hide()
    local ok, result = pcall(CreateFrame, entry[1], nil, FMProbeHolder, entry[2])
    if ok and result then
      db.templates[entry[2]] = "ok"
      result:Hide()
    else
      db.templates[entry[2]] = "MISSING: " .. tostring(result)
      badTemplates = badTemplates + 1
    end
  end

  db.channels = {}
  if GetChannelList then
    local list = { pcall(GetChannelList) }
    if list[1] then
      for i = 2, #list, 3 do
        db.channels[#db.channels + 1] = { id = describe(list[i]), name = isSecret(list[i + 1]) and "<secret>" or list[i + 1],
          disabled = describe(list[i + 2]) }
      end
    end
  end

  if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
    local ok, result = pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
    record("addon", "register", ok and describe(result) or ("<error> " .. tostring(result)))
  else
    record("addon", "register", "<missing function>")
  end
  if Enum and Enum.SendAddonMessageResult then
    db.addon.resultEnum = {}
    for k, v in pairs(Enum.SendAddonMessageResult) do db.addon.resultEnum[tostring(v)] = k end
  end
  say(("static checks done: %d of %d functions missing, %d of %d templates missing. Build %s, interface %s.")
    :format(missing, #FUNCTIONS, badTemplates, #TEMPLATES, db.build, tostring(db.interface)))
  say("Now: stand in a city with trade chat for a few minutes, then /fmprobe report, then /reload.")
end

-- ---------------------------------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------------------------------
local CHAT_EVENTS = { "CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL" }
local OTHER_EVENTS = { "CHAT_MSG_ADDON", "TRADE_SHOW", "TRADE_CLOSED", "TRADE_ACCEPT_UPDATE",
  "TRADE_MONEY_CHANGED", "TRADE_PLAYER_ITEM_CHANGED", "TRADE_TARGET_ITEM_CHANGED", "TRADE_REQUEST_CANCEL",
  "UI_INFO_MESSAGE", "CHAT_MSG_CHANNEL_NOTICE", "ADDON_ACTION_FORBIDDEN", "ADDON_ACTION_BLOCKED" }
local MAX_SAMPLES = 25

local function onChat(event, ...)
  local n = select("#", ...)
  local text, sender, _, channelName, _, _, zoneChannelID, channelIndex, channelBaseName, _, lineID, guid = ...
  db.chat = db.chat or {}
  local bucket = db.chat[event] or { count = 0, secretText = 0, secretSender = 0, withItemLink = 0, samples = {} }
  db.chat[event] = bucket
  bucket.count = bucket.count + 1
  if isSecret(text) then
    bucket.secretText = bucket.secretText + 1
    -- can a secret value be compared at all? (decides how carefully the addon must treat one)
    bucket.secretEqNil = tostring((pcall(function() return text == nil end)))
    bucket.secretType = tostring((pcall(type, text)))
  end
  if isSecret(sender) then bucket.secretSender = bucket.secretSender + 1 end
  local hasLink = (not isSecret(text)) and type(text) == "string" and text:find("|Hitem:", 1, true) ~= nil
  if hasLink then bucket.withItemLink = bucket.withItemLink + 1 end
  if #bucket.samples < MAX_SAMPLES then
    local guidForm = "nil"
    if isSecret(guid) then guidForm = "<secret>"
    elseif type(guid) == "string" then guidForm = (guid:match("^(%a+)%-") or "?") .. "(" .. #guid .. ")" end
    local linkForm
    if hasLink then
      -- the shape of one item link: which fields it has, not which item it is
      local link = text:match("|c[^|]*|Hitem:[^|]*|h%[[^%]]*%]|h|r") or text:match("|Hitem:[^|]*|h")
      if link then linkForm = link:gsub("%d+", "9"):gsub("%[[^%]]*%]", "[name]"):sub(1, 80) end
    end
    bucket.samples[#bucket.samples + 1] = {
      args = n, text = describe(text), sender = shape(sender), channelName = isSecret(channelName) and "<secret>" or channelName,
      zoneChannelID = describe(zoneChannelID), channelIndex = describe(channelIndex),
      channelBaseName = isSecret(channelBaseName) and "<secret>" or channelBaseName, lineID = describe(lineID),
      guid = guidForm, link = linkForm,
      lockdown = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and describe(select(2, pcall(C_ChatInfo.InChatMessagingLockdown))) or nil,
    }
  end
end

local function onAddonMessage(prefix, message, distribution, sender)
  if isSecret(prefix) or prefix ~= PREFIX then return end
  db.addon.received = db.addon.received or {}
  local dist = isSecret(distribution) and "<secret>" or tostring(distribution)
  local slot = db.addon.received[dist] or { count = 0 }
  db.addon.received[dist] = slot
  slot.count = slot.count + 1
  slot.sender = shape(sender)
  slot.message = isSecret(message) and "<secret>" or tostring(message):sub(1, 60)
  slot.self = (not isSecret(sender)) and type(sender) == "string" and UnitName and sender:find(UnitName("player") or "\0", 1, true) ~= nil
  say(("addon message received via %s from %s: %s"):format(dist, slot.self and "myself" or "another player", slot.message))
end

local function onOther(event, ...)
  db.events = db.events or {}
  local slot = db.events[event] or { count = 0 }
  db.events[event] = slot
  slot.count = slot.count + 1
  local shapes = {}
  for i = 1, math.min(select("#", ...), 6) do shapes[i] = describe((select(i, ...))) end
  slot.args = shapes
  if event == "UI_INFO_MESSAGE" then
    local _, message = ...
    if not isSecret(message) and message == rawget(_G, "ERR_TRADE_COMPLETE") then
      slot.tradeComplete = (slot.tradeComplete or 0) + 1
      say("trade complete message seen")
    end
  elseif event:find("^TRADE_") then
    say(event .. " (" .. table.concat(shapes, ", ") .. ")")
  end
end

-- ---------------------------------------------------------------------------------------------------
-- Active tests (each one runs from a typed command, i.e. a hardware event)
-- ---------------------------------------------------------------------------------------------------
local function sendAll()
  if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then say("C_ChatInfo.SendAddonMessage is missing") return end
  db.addon.sent = db.addon.sent or {}
  db.addon.seq = (db.addon.seq or 0) + 1
  local targetName
  if UnitIsPlayer and UnitExists and UnitExists("target") and UnitIsPlayer("target") then
    local n, r = UnitFullName("target")
    if n and not isSecret(n) then targetName = (r and not isSecret(r) and r ~= "") and (n .. "-" .. r) or n end
  end
  local channelId = GetChannelName and select(1, GetChannelName(CHANNEL)) or 0
  local tests = {
    { "PARTY" }, { "RAID" }, { "GUILD" }, { "INSTANCE_CHAT" }, { "SAY" }, { "YELL" },
    { "WHISPER", targetName }, { "CHANNEL", channelId ~= 0 and channelId or nil },
  }
  for _, t in ipairs(tests) do
    local dist, target = t[1], t[2]
    local key = dist
    if (dist == "WHISPER" or dist == "CHANNEL") and not target then
      db.addon.sent[key] = "skipped (WHISPER needs a player targeted, CHANNEL needs /fmprobe channel first)"
    else
      local ok, a, b = pcall(C_ChatInfo.SendAddonMessage, PREFIX, "PING " .. db.addon.seq .. " " .. dist, dist, target)
      local result = ok and (describe(a) .. " / " .. describe(b)) or ("<error> " .. tostring(a))
      if ok and db.addon.resultEnum and db.addon.resultEnum[tostring(a)] then
        result = result .. " = " .. db.addon.resultEnum[tostring(a)]
      end
      db.addon.sent[key] = result
    end
    say(("send %s: %s"):format(dist, db.addon.sent[key]))
  end
  say("A message that was sent is only proven to work when the OTHER player's FMProbe prints that it arrived.")
end

local function joinChannel(leave)
  if leave then
    if LeaveChannelByName then record("channel", "leave", describe(select(2, pcall(LeaveChannelByName, CHANNEL)))) end
    say("left " .. CHANNEL)
    return
  end
  for _, fn in ipairs({ "JoinTemporaryChannel", "JoinChannelByName", "JoinPermanentChannel" }) do
    local f = rawget(_G, fn)
    if type(f) == "function" then
      local ok, a, b = pcall(f, CHANNEL)
      record("channel", fn, ok and (describe(a) .. " / " .. describe(b)) or ("<error> " .. tostring(a)))
      if ok then break end
    else
      record("channel", fn, "<missing function>")
    end
  end
  C_Timer.After(2, function()
    local id, name = GetChannelName(CHANNEL)
    record("channel", "afterJoin", describe(id) .. " / " .. describe(name))
    say(("channel %s: id %s. Ask the second player to do the same and type a line in it."):format(CHANNEL, tostring(id)))
  end)
end

local function whisperTest()
  local name
  if UnitExists and UnitExists("target") and UnitIsPlayer("target") then
    local n, r = UnitFullName("target")
    if n and not isSecret(n) then name = (r and not isSecret(r) and r ~= "") and (n .. " " .. r) or n end
  end
  if not name then say("target another player first") return end
  local text = "FMProbe test, please ignore"
  local how
  if ChatFrameUtil and ChatFrameUtil.SendTellWithMessage then
    how = "ChatFrameUtil.SendTellWithMessage: " .. tostring((pcall(ChatFrameUtil.SendTellWithMessage, name, text)))
  elseif ChatFrame_OpenChat then
    how = "ChatFrame_OpenChat: " .. tostring((pcall(ChatFrame_OpenChat, "/w " .. name .. " " .. text)))
  else
    how = "no function to open a whisper"
  end
  record("whisper", "open", how)
  record("whisper", "targetShape", shape(name))
  if C_ChatInfo and C_ChatInfo.RequestCanLocalWhisperTarget then
    record("whisper", "canWhisperRequest", describe(select(2, pcall(C_ChatInfo.RequestCanLocalWhisperTarget, UnitGUID("target")))))
  end
  say(how .. ". Is the chat box open, addressed to your target, with the test text in it? Do NOT send it.")
end

local function cursorTest()
  if not GetCursorInfo then say("GetCursorInfo is missing") return end
  local ok, kind, id, link = pcall(GetCursorInfo)
  local text = ok and (describe(kind) .. " / " .. describe(id) .. " / " .. describe(link)) or ("<error> " .. tostring(kind))
  if ok and not isSecret(kind) then text = text .. " kind=" .. tostring(kind) end
  record("cursor", "info", text)
  say("cursor: " .. text)
end

local function report()
  say(("build %s, interface %s"):format(tostring(db.build), tostring(db.interface)))
  for event, bucket in pairs(db.chat or {}) do
    say(("%s: %d lines, secret text %d, secret sender %d, with item link %d"):format(event, bucket.count,
      bucket.secretText, bucket.secretSender, bucket.withItemLink))
    local s = bucket.samples[#bucket.samples]
    if s then
      say(("   last: sender %s, guid %s, zoneChannelID %s, base name %s"):format(s.sender, s.guid, s.zoneChannelID,
        tostring(s.channelBaseName)))
    end
  end
  for dist, slot in pairs((db.addon and db.addon.received) or {}) do
    say(("addon messages received via %s: %d"):format(dist, slot.count))
  end
  for event, slot in pairs(db.events or {}) do say(("%s: %d"):format(event, slot.count)) end
  say("Type /reload to write the results to disk.")
end

-- ---------------------------------------------------------------------------------------------------
-- Component showcase: every native component Forever Marketplace wants to use, with its name
-- ---------------------------------------------------------------------------------------------------
local showcase
local function label(parent, text, x, y, font)
  local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetText(text)
  return fs
end

local function try(parent, frameType, template, x, y, w, h, setup)
  local ok, widget = pcall(CreateFrame, frameType, nil, parent, template)
  db.ui = db.ui or {}
  if not ok or not widget then
    db.ui[template] = "MISSING: " .. tostring(widget)
    label(parent, "|cffff5555MISSING|r " .. template, x, y)
    return nil
  end
  widget:SetPoint("TOPLEFT", x, y - 14)
  if w then widget:SetSize(w, h) end
  label(parent, template, x, y, "GameFontDisableSmall")
  local okSetup, err = true, nil
  if setup then okSetup, err = pcall(setup, widget) end
  db.ui[template] = okSetup and "ok" or ("created, setup failed: " .. tostring(err))
  if not okSetup then label(parent, "|cffff9944setup failed|r", x + 150, y) end
  return widget
end

local function buildShowcase()
  local ok, f = pcall(CreateFrame, "Frame", "FMProbeShowcase", UIParent, "ButtonFrameTemplate")
  if not ok or not f then
    f = CreateFrame("Frame", "FMProbeShowcase", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if f.SetBackdrop then
      f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    end
    db.ui = db.ui or {}
    db.ui.ButtonFrameTemplate = "MISSING (window uses a plain backdrop)"
  end
  f:SetSize(900, 660)
  f:SetPoint("CENTER")
  f:SetFrameStrata("HIGH")
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  if f.SetTitle then pcall(f.SetTitle, f, "FMProbe - native components (ButtonFrameTemplate)") end
  if f.CloseButton then f.CloseButton:SetScript("OnClick", function() f:Hide() end) end
  if f.SetPortraitToAsset then pcall(f.SetPortraitToAsset, f, "Interface\\Icons\\INV_Misc_Coin_01") end
  tinsert(UISpecialFrames, "FMProbeShowcase")
  local c = CreateFrame("Frame", nil, f)
  c:SetPoint("TOPLEFT", 14, -68)
  c:SetPoint("BOTTOMRIGHT", -12, 34)

  -- column 1: buttons, inputs, dropdown, checkbox
  try(c, "Button", "UIPanelButtonTemplate", 0, 0, 130, 24, function(b) b:SetText("Whisper") end)
  local disabled = try(c, "Button", "UIPanelButtonTemplate", 150, 0, 130, 24, function(b) b:SetText("Disabled"); b:Disable() end)
  try(c, "EditBox", "SearchBoxTemplate", 0, -50, 220, 22, function(e) e:SetAutoFocus(false) end)
  try(c, "EditBox", "InputBoxTemplate", 4, -96, 216, 22, function(e) e:SetAutoFocus(false); e:SetText("5g 50s") end)
  try(c, "DropdownButton", "WowStyle1DropdownTemplate", 0, -142, 200, 25, function(d)
    local picked = 1
    d:SetupMenu(function(_, root)
      for i, text in ipairs({ "Category: All", "Weapons", "Armor", "Trade goods" }) do
        root:CreateRadio(text, function() return picked == i end, function() picked = i end)
      end
    end)
  end)
  try(c, "CheckButton", "UICheckButtonTemplate", 0, -190, 24, 24, function(cb)
    local t = cb.Text or cb.text
    if t then t:SetText("Show my own listings") end
    cb:SetChecked(true)
  end)
  try(c, "Frame", "InsetFrameTemplate", 0, -236, 280, 60)
  try(c, "Frame", "SmallMoneyFrameTemplate", 0, -316, 160, 20, function(m)
    if MoneyFrame_SetType then MoneyFrame_SetType(m, "STATIC") end   -- a fixed amount, not the player's gold
    if MoneyFrame_Update then MoneyFrame_Update(m, 1234567) end
  end)

  -- money as text
  local y = -362
  label(c, "money as text (icons from Interface\\MoneyFrame)", 0, y, "GameFontDisableSmall")
  local icons = "123|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t 45|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t 67|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"
  label(c, icons, 0, y - 14, "GameFontHighlight")
  if GetMoneyString then label(c, "GetMoneyString: " .. tostring(select(2, pcall(GetMoneyString, 1234567, true))), 0, y - 32, "GameFontHighlight") end
  if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
    label(c, "GetCoinTextureString: " .. tostring(select(2, pcall(C_CurrencyInfo.GetCoinTextureString, 1234567))), 0, y - 50, "GameFontHighlight")
  end

  -- fonts
  y = -440
  for i, font in ipairs({ "GameFontNormalLarge", "GameFontNormal", "GameFontHighlight", "GameFontHighlightSmall",
    "GameFontDisable", "GameFontDisableSmall", "GameFontNormalSmall", "GameFontHighlightLarge" }) do
    local okFont = pcall(label, c, font .. "  Runecloth Bag 5g", ((i - 1) % 2) * 260, y - math.floor((i - 1) / 2) * 18, font)
    db.ui["font:" .. font] = okFont and "ok" or "MISSING"
  end

  -- column 2: scroll list with item icons, quality colours and tooltips
  local x2 = 320
  label(c, "WowScrollBoxList + MinimalScrollBar (hover a row for the item tooltip)", x2, 0, "GameFontDisableSmall")
  local okBox, box = pcall(CreateFrame, "Frame", nil, c, "WowScrollBoxList")
  local okBar, bar = pcall(CreateFrame, "EventFrame", nil, c, "MinimalScrollBar")
  if okBox and okBar and CreateScrollBoxListLinearView and ScrollUtil and CreateDataProvider then
    box:SetPoint("TOPLEFT", x2, -16)
    box:SetSize(500, 250)
    bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 6, 0)
    bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 6, 0)
    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(36)
    local items = { 14046, 12359, 12363, 13468, 13510, 12360, 14342, 2244, 873, 14155 }
    local colors = { [0] = "ff9d9d9d", "ffffffff", "ff1eff00", "ff0070dd", "ffa335ee", "ffff8000" }
    view:SetElementInitializer("Button", function(row, data)
      if not row.icon then
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(30, 30)
        row.icon:SetPoint("LEFT", 4, 0)
        row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
        row.price = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.price:SetPoint("RIGHT", -8, 0)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.08)
        row:SetScript("OnEnter", function(self)
          GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
          db.ui["tooltip:SetHyperlink"] = tostring((pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. self.itemID)))
          GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
      end
      row.itemID = data.id
      local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(data.id)
      row.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
      local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(data.id)
      local quality = C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(data.id)
      if not name and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(data.id) end
      row.name:SetText("|c" .. (colors[quality or 1] or colors[1]) .. (name or ("item " .. data.id .. " (not cached yet)")) .. "|r")
      row.price:SetText(icons)
      db.ui["item:" .. data.id] = name and "name+icon" or "not cached"
    end)
    ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
    local rows = {}
    for i = 1, 60 do rows[i] = { id = items[(i - 1) % #items + 1] } end
    box:SetDataProvider(CreateDataProvider(rows))
    db.ui.ScrollBoxList = "ok"
  else
    db.ui.ScrollBoxList = "MISSING: box " .. tostring(okBox) .. ", bar " .. tostring(okBar)
    label(c, "|cffff5555MISSING|r scroll box", x2, -16)
  end

  -- profession and service icons by texture name
  y = -290
  label(c, "icons by texture name (a pink or empty square = the name does not exist)", x2, y, "GameFontDisableSmall")
  local names = { "Trade_Engraving", "Trade_BlackSmithing", "Trade_Tailoring", "Trade_LeatherWorking", "Trade_Alchemy",
    "Trade_Engineering", "Trade_Mining", "INV_Misc_Food_15", "INV_Misc_Key_03", "Spell_Arcane_PortalIronForge",
    "Spell_Shadow_Twilight", "Ability_Rogue_Sprint", "INV_Misc_Note_01", "INV_Misc_QuestionMark", "INV_Misc_Coin_01" }
  for i, n in ipairs(names) do
    local tex = c:CreateTexture(nil, "ARTWORK")
    tex:SetSize(30, 30)
    tex:SetPoint("TOPLEFT", x2 + (i - 1) * 34, y - 16)
    tex:SetTexture("Interface\\Icons\\" .. n)
    db.ui["icon:" .. n] = tostring(tex:GetTexture() ~= nil)
  end

  -- top tabs
  y = -350
  label(c, "PanelTopTabButtonTemplate", x2, y, "GameFontDisableSmall")
  local previous
  for i, text in ipairs({ "Selling", "Buying", "Services" }) do
    local okTab, tab = pcall(CreateFrame, "Button", nil, c, "PanelTopTabButtonTemplate")
    if okTab and tab then
      tab:SetText(text)
      if previous then tab:SetPoint("LEFT", previous, "RIGHT", 2, 0) else tab:SetPoint("TOPLEFT", x2, y - 16) end
      pcall(PanelTemplates_TabResize, tab, 0)
      previous = tab
      db.ui.PanelTopTabButtonTemplate = "ok"
    else
      db.ui.PanelTopTabButtonTemplate = "MISSING: " .. tostring(tab)
    end
  end

  -- minimap button textures and the size grip
  y = -410
  label(c, "minimap button art, size grip, close button", x2, y, "GameFontDisableSmall")
  local mini = CreateFrame("Button", nil, c)
  mini:SetSize(31, 31)
  mini:SetPoint("TOPLEFT", x2, y - 18)
  mini:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local mi = mini:CreateTexture(nil, "BACKGROUND")
  mi:SetSize(20, 20)
  mi:SetPoint("CENTER", 0, 1)
  mi:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
  local mb = mini:CreateTexture(nil, "OVERLAY")
  mb:SetSize(53, 53)
  mb:SetPoint("TOPLEFT")
  mb:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  local grip = c:CreateTexture(nil, "ARTWORK")
  grip:SetSize(16, 16)
  grip:SetPoint("TOPLEFT", x2 + 60, y - 26)
  grip:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  pcall(function()
    local close = CreateFrame("Button", nil, c, "UIPanelCloseButton")
    close:SetPoint("TOPLEFT", x2 + 90, y - 18)
    close:SetScript("OnClick", function() end)
  end)

  -- bottom tabs on the window itself
  f.tabs = {}
  previous = nil
  for i, text in ipairs({ "Browse", "Selling", "Buying", "Services", "Trading", "Settings" }) do
    local okTab, tab = pcall(CreateFrame, "Button", "FMProbeShowcaseTab" .. i, f, "PanelTabButtonTemplate")
    if okTab and tab then
      tab:SetID(i)
      tab:SetText(text)
      if previous then tab:SetPoint("TOPLEFT", previous, "TOPRIGHT", 1, 0) else tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 11, 2) end
      tab:SetScript("OnClick", function(self) pcall(PanelTemplates_SetTab, f, self:GetID()) end)
      pcall(PanelTemplates_TabResize, tab, 0)
      previous = tab
      db.ui.PanelTabButtonTemplate = "ok"
    else
      db.ui.PanelTabButtonTemplate = "MISSING: " .. tostring(tab)
    end
  end
  pcall(PanelTemplates_SetNumTabs, f, 6)
  pcall(PanelTemplates_SetTab, f, 1)
  label(c, "PanelTabButtonTemplate: the tabs under this window. Take a screenshot of the whole window.", 0, -520, "GameFontNormal")
  return f
end

-- ---------------------------------------------------------------------------------------------------
-- Wiring
-- ---------------------------------------------------------------------------------------------------
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(_, event, ...)
  if event == "ADDON_LOADED" then
    if ... ~= ADDON then return end
    FMProbeDB = type(FMProbeDB) == "table" and FMProbeDB or {}
    db = FMProbeDB
    db.v, db.probe = 1, VERSION
    db.addon = db.addon or {}
    for _, e in ipairs(CHAT_EVENTS) do pcall(frame.RegisterEvent, frame, e) end
    db.registered = {}
    for _, e in ipairs(OTHER_EVENTS) do db.registered[e] = tostring((pcall(frame.RegisterEvent, frame, e))) end
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
    return
  end
  if not db then return end
  local ok, err
  if event == "CHAT_MSG_CHANNEL" or event == "CHAT_MSG_SAY" or event == "CHAT_MSG_YELL" then
    ok, err = pcall(onChat, event, ...)
  elseif event == "CHAT_MSG_ADDON" then
    ok, err = pcall(onAddonMessage, ...)
  else
    ok, err = pcall(onOther, event, ...)
  end
  if not ok then
    db.errors = db.errors or {}
    if #db.errors < 20 then db.errors[#db.errors + 1] = event .. ": " .. tostring(err) end
  end
end)

SLASH_FMPROBE1 = "/fmprobe"
SlashCmdList.FMPROBE = function(input)
  if not db then return end
  local cmd = (input or ""):lower():match("^%s*(%S*)")
  local ok, err = pcall(function()
    if cmd == "" then staticChecks()
    elseif cmd == "ui" then
      showcase = showcase or buildShowcase()
      showcase:Show()
      say("showcase open: take a screenshot, hover a list row, open the dropdown, click the tabs.")
    elseif cmd == "send" then sendAll()
    elseif cmd == "channel" then joinChannel(false)
    elseif cmd == "leave" then joinChannel(true)
    elseif cmd == "whisper" then whisperTest()
    elseif cmd == "cursor" then cursorTest()
    elseif cmd == "report" then report()
    else say("commands: /fmprobe, /fmprobe ui, send, channel, leave, whisper, cursor, report") end
  end)
  if not ok then
    db.errors = db.errors or {}
    db.errors[#db.errors + 1] = "slash " .. cmd .. ": " .. tostring(err)
    say("|cffff5555error|r " .. tostring(err))
  end
end
