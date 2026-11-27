-- Forever Marketplace - a stand-in for the game, for the offline tests.
-- Frames accept any method call; the handful of methods the addon reads values from return something
-- sensible. This catches Lua errors in our own code (nil calls, bad arithmetic, wrong load order); it does
-- NOT prove a game API exists - that is what the in-game probe is for.

FM = { now = 1800000000, tickers = {}, frames = {}, printed = {}, secret = {}, whispers = {} }

local function newFrame(frameType, name, parent, template)
  local f = { _type = frameType, _name = name, _parent = parent, _template = template, _scripts = {},
    _shown = true, _events = {}, _id = 0, _text = "", _checked = false, _w = 900, _h = 600 }
  local methods = {
    Show = function(self) self._shown = true; if self._scripts.OnShow then self._scripts.OnShow(self) end end,
    Hide = function(self) self._shown = false; if self._scripts.OnHide then self._scripts.OnHide(self) end end,
    SetShown = function(self, v) self._shown = v and true or false end,
    IsShown = function(self) return self._shown end,
    IsVisible = function(self) return self._shown end,
    SetScript = function(self, k, fn) self._scripts[k] = fn end,
    HookScript = function(self, k, fn) self._scripts[k] = fn end,
    GetScript = function(self, k) return self._scripts[k] end,
    RegisterEvent = function(self, e) self._events[e] = true end,
    UnregisterEvent = function(self, e) self._events[e] = nil end,
    SetID = function(self, id) self._id = id end,
    GetID = function(self) return self._id end,
    SetText = function(self, t) self._text = t or "" end,
    GetText = function(self) return self._text end,
    SetChecked = function(self, v) self._checked = v and true or false end,
    GetChecked = function(self) return self._checked end,
    SetSize = function(self, w, h) self._w, self._h = w, h end,
    SetWidth = function(self, w) self._w = w end,
    SetHeight = function(self, h) self._h = h end,
    GetWidth = function(self) return self._w end,
    GetHeight = function(self) return self._h end,
    GetStringHeight = function() return 12 end,
    GetStringWidth = function() return 80 end,
    GetEffectiveScale = function() return 1 end,
    GetCenter = function() return 100, 100 end,
    GetPoint = function() return "CENTER", nil, "CENTER", 0, 0 end,
    GetFrameLevel = function() return 1 end,
    GetFontString = function(self) return self._fontString end,
    SetFontString = function(self, fs) self._fontString = fs end,
    CreateTexture = function(self) return newFrame("Texture", nil, self) end,
    CreateFontString = function(self) return newFrame("FontString", nil, self) end,
    GetName = function(self) return self._name end,
    GetParent = function(self) return self._parent end,
    SetEnabled = function(self, v) self._enabled = v and true or false end,
    SetFocus = function(self) FM.focus = self end,
    ClearFocus = function(self) if FM.focus == self then FM.focus = nil end end,
    HasFocus = function(self) return FM.focus == self end,
    Insert = function(self, text) self._text = (self._text or "") .. text end,
    -- like the game: a dropdown builds its menu the moment it is set up, calling the addon's functions
    SetupMenu = function(self, generator)
      self._generator = generator
      local root = { CreateRadio = function(_, text, isSelected) isSelected(); return {} end }
      generator(self, root)
    end,
    GenerateMenu = function(self)
      if self._generator then
        self._generator(self, { CreateRadio = function(_, text, isSelected) isSelected(); return {} end })
      end
    end,
  }
  setmetatable(f, { __index = function(_, k)
    local m = methods[k]
    if m then return m end
    -- child frames a template would add: absent here, so the addon's own fallbacks are exercised
    if k == "CloseButton" or k == "Inset" or k == "Bg" or k == "NineSlice" or k == "TitleContainer"
        or k == "TitleText" or k == "Instructions" or k == "Text" or k == "Tabs" then
      return nil
    end
    if type(k) == "string" and k:find("^[A-Z]") and not k:find("^[A-Z][a-z]*$") or k == "Show" then
      return function() end
    end
    if type(k) == "string" and (k:find("^Set") or k:find("^Clear") or k:find("^Enable") or k:find("^Register")
        or k:find("^Start") or k:find("^Stop") or k:find("^Lock") or k:find("^Unlock") or k:find("^Add")
        or k:find("^Hook")) then
      return function() end
    end
    return nil
  end })
  FM.frames[#FM.frames + 1] = f
  if name then _G[name] = f end
  return f
end
FM.newFrame = newFrame

function CreateFrame(frameType, name, parent, template)
  if FM.missingTemplates and template and FM.missingTemplates[template] then
    error("Couldn't find inherited node: " .. template)
  end
  return newFrame(frameType, name, parent, template)
end

UIParent = newFrame("Frame", "UIParent")
Minimap = newFrame("Frame", "Minimap")
Minimap._w = 140
GameTooltip = newFrame("GameTooltip", "GameTooltip")
DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) FM.printed[#FM.printed + 1] = text end }
UISpecialFrames = {}
SlashCmdList = {}
StaticPopupDialogs = {}
function StaticPopup_Show(which)
  FM.popup = which
  local d = StaticPopupDialogs[which]
  if d and d.OnAccept and FM.acceptPopups then d.OnAccept() end
end

function GetServerTime() return FM.now end
function time() return FM.now end
function GetCursorPosition() return 120, 80 end
-- The character "logged in". Tests with two players switch this before calling into each addon instance.
FM.player = { first = "Tester", last = "Testsson", guid = "Player-1-0000ABCD" }
function UnitGUID(unit) if unit == "player" then return FM.player.guid end end
function UnitName(unit)
  if unit == "player" then return FM.player.first end
  if unit == "NPC" then return FM.tradePartner end
end
function GetUnitName(unit) return UnitName(unit) end
function UnitFullName(unit) if unit == "player" then return FM.player.first, FM.player.last end end
function IsInGuild() return FM.inGuild == true end
function IsInGroup() return FM.inGroup == true end
function IsInRaid() return false end
ERR_TRADE_COMPLETE = "Trade complete."
function GetTradePlayerItemInfo(slot) local it = FM.tradeGave and FM.tradeGave[slot]; if it then return it[1], 1, it[2] end end
function GetTradeTargetItemInfo(slot) local it = FM.tradeGot and FM.tradeGot[slot]; if it then return it[1], 1, it[2] end end
function GetPlayerTradeMoney() return FM.tradeGaveMoney or 0 end
function GetTargetTradeMoney() return FM.tradeGotMoney or 0 end
function GetChannelList() return 1, "General - City", false, 2, "Trade - City", false, 5, "ForeverMarket", false end
-- FM.spellNames: what the game answers for a spell number (nil: it does not say)
FM.spellNames = {}
C_Spell = { GetSpellName = function(id) return FM.spellNames[id] end }
-- FM.channels: the custom channels the player is in (name -> number), besides ForeverMarket
FM.channels, FM.hidden, FM.filters = {}, {}, {}
function GetChannelName(name)
  if name == "ForeverMarket" then return FM.marketJoined and 5 or 0, name end
  return FM.channels[name] or 0, name
end
function JoinPermanentChannel(name) FM.marketJoined = true; return 0, name end
function JoinTemporaryChannel(name)
  if FM.joinRefused then return end
  FM.channels[name] = 6
end
function LeaveChannelByName(name)
  if name == "ForeverMarket" then FM.marketJoined = false else FM.channels[name] = nil end
end
NUM_CHAT_WINDOWS = 2
ChatFrame1, ChatFrame2 = {}, {}
function ChatFrame_RemoveChannel(frame, name) FM.hidden[name] = (FM.hidden[name] or 0) + 1 end
function ChatFrame_AddMessageEventFilter(event, fn) FM.filters[event] = fn end
FM.posted = {}
C_ChatInfo = {
  SendChatMessage = function(text, chatType, lang, target) FM.posted[#FM.posted + 1] = { text = text, chatType = chatType, target = target } end,
  RegisterAddonMessagePrefix = function() return true end,
  SendAddonMessage = function() return true end,
}
function UnitFactionGroup() return "Alliance", "Alliance" end
function RegionalUniqueNamesEnabled() return true end
Enum = { GameRule = { PvPRuleset = 1, RPRuleset = 2, HardcoreRuleset = 3 } }
C_GameRules = { IsGameRuleActive = function() return false end }

-- secret values: tables registered in FM.secret stand in for them
function issecretvalue(v) return type(v) == "table" and FM.secret[v] == true end
function FM.makeSecret()
  local s = setmetatable({}, { __concat = function() error("secret value used in string operation") end,
    __len = function() error("secret value length") end })
  FM.secret[s] = true
  return s
end

C_Timer = {
  NewTicker = function(seconds, fn)
    local t = { seconds = seconds, fn = fn }
    FM.tickers[#FM.tickers + 1] = t
    return t
  end,
}
-- Runs every ticker `times` times.
function FM.tick(times)
  for _ = 1, times or 1 do
    for _, t in ipairs(FM.tickers) do t.fn() end
  end
end

C_Item = {
  GetItemInfoInstant = function(id) return id, "Trade Goods", "Cloth", "", 134400, 7, 5 end,
  GetItemInfo = function(id)
    local name = FM.itemNames and FM.itemNames[id]
    if name then return name, "|cffffffff|Hitem:" .. id .. "::::::::60:::::::::|h[" .. name .. "]|h|r" end
  end,
  GetItemIconByID = function() return 134400 end,
  GetItemNameByID = function(id) return FM.itemNames and FM.itemNames[id] or nil end,
  GetItemQualityByID = function() return 1 end,
  RequestLoadItemDataByID = function() end,
  GetItemClassInfo = function(id) return "Class" .. id end,
}

ChatFrameUtil = {
  SendTellWithMessage = function(name, text) FM.whispers[#FM.whispers + 1] = { name = name, text = text } end,
  -- the game's "insert a link" function: false when no chat box is open
  InsertLink = function(link) return false end,
}
-- like the game: the hook runs after the original, with the same arguments
function hooksecurefunc(tbl, name, hook)
  if type(tbl) == "string" then tbl, name, hook = _G, tbl, name end
  local original = tbl[name]
  tbl[name] = function(...)
    local a, b, c = original(...)
    hook(...)
    return a, b, c
  end
end

-- The modern list widgets; left out when FM.noScrollBox is set before the addon loads.
function FM.installScrollBox()
  function CreateScrollBoxListLinearView()
    return { SetElementExtent = function() end,
      SetElementInitializer = function(self, kind, fn) self.kind, self.init = kind, fn; FM.listView = self end }
  end
  ScrollUtil = { InitScrollBoxListWithScrollBar = function() end }
  function CreateDataProvider(tbl) return { rows = tbl } end
  ScrollBoxConstants = { RetainScrollPosition = true }
end

-- Loads the addon the way the game does: every file in the .toc, in order, with (addonName, namespace).
function FM.load(tocName)
  local root = FM_TEST_ROOT .. "/ForeverMarketplace/"
  local ns = {}
  for line in io.lines(root .. (tocName or "ForeverMarketplace.toc")) do
    line = line:gsub("\r", "")
    if line ~= "" and not line:find("^#") then
      local path = root .. line:gsub("\\", "/")
      local fh = assert(io.open(path, "rb"), "missing file listed in toc: " .. line)
      local src = fh:read("*a")
      fh:close()
      local chunk, err = loadstring(src, "@" .. line)
      if not chunk then error(err, 0) end
      chunk("ForeverMarketplace", ns)
    end
  end
  FM.ns = ns
  return ns
end

-- Loads the addon and takes it through login.
function FM.boot(saved)
  ForeverMarketplaceDB = saved
  FM.channels = {}                 -- a fresh login: not in any custom channel
  local ns = FM.load()
  local frame = ns.Events.frame
  frame._scripts.OnEvent(frame, "ADDON_LOADED", "ForeverMarketplace")
  frame._scripts.OnEvent(frame, "PLAYER_LOGIN")
  return ns, frame
end

-- Delivers a chat line as the game would.
function FM.chat(frame, text, sender, opts)
  opts = opts or {}
  local event = opts.event or "CHAT_MSG_CHANNEL"
  if not frame._events[event] then return false end
  frame._scripts.OnEvent(frame, event, text, sender, "", "2. Trade - City", sender, "",
    opts.zoneChannelID or 2, 2, opts.channel or "Trade - City", 0, opts.lineID or 1, opts.guid)
  return true
end

function FM.eq(a, b, what)
  if a ~= b then error((what or "value") .. ": expected " .. tostring(b) .. ", got " .. tostring(a), 2) end
end
function FM.ok(v, what)
  if not v then error((what or "condition") .. " is false", 2) end
end
function FM.link(id, name)
  return "|cffffffff|Hitem:" .. id .. "::::::::60:::::::::|h[" .. name .. "]|h|r"
end
