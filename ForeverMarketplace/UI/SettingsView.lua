-- Forever Marketplace - settings. Every control here changes something that works today.
local _, ns = ...
local C = ns.C
local U = ns.U
local L = ns.L
local DB = ns.DB
local Skin = ns.Skin
local Store = ns.ListingStore
local Sync = ns.CommunitySync
local Compose = ns.Compose

local Settings = {}
ns.SettingsView = Settings

local ITEM_MINUTES = { 30, 60, 120, 240 }
local FAST_MINUTES = { 10, 15, 30 }
local COLUMN = 320

local function heading(parent, text, x, y)
  local fs = Skin.font(parent, "OVERLAY", "GameFontNormalLarge", "LEFT")
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetText(text)
  return fs
end

local function help(parent, text, x, y, width)
  local fs = Skin.font(parent, "OVERLAY", "GameFontHighlightSmall", "LEFT")
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetWidth(width)
  fs:SetJustifyV("TOP")
  if fs.SetWordWrap then fs:SetWordWrap(true) end
  fs:SetTextColor(0.75, 0.75, 0.75)
  fs:SetText(text)
  return fs
end

function Settings.create(parent)
  local view = CreateFrame("Frame", nil, parent)
  view:SetAllPoints()
  view:Hide()
  local config = function() return DB.config() end
  local controls = {}

  local function check(label, x, y, get, set, tipText)
    local cb = Skin.checkbox(view, label, get, function(v)
      set(v)
      ns.Bus.fire("SETTINGS_CHANGED")
      view:Refresh()
    end)
    cb:SetPoint("TOPLEFT", x, y)
    if tipText then Skin.tip(cb, label, tipText) end
    controls[#controls + 1] = cb
    return cb
  end

  -- A row of buttons of which one is the current choice.
  local function choice(x, y, label, values, get, set)
    local title = Skin.font(view, "OVERLAY", "GameFontHighlight", "LEFT")
    title:SetPoint("TOPLEFT", x, y)
    title:SetText(label)
    local previous
    for _, value in ipairs(values) do
      local b = Skin.button(view, L.SET_MINUTES:format(value), 70, function()
        set(value)
        ns.Bus.fire("SETTINGS_CHANGED")
        view:Refresh()
      end)
      if previous then b:SetPoint("LEFT", previous, "RIGHT", 3, 0) else b:SetPoint("TOPLEFT", x, y - 18) end
      b.Refresh = function(self)
        if get() == value then
          self:LockHighlight()
          self:SetAlpha(1)
        else
          self:UnlockHighlight()
          self:SetAlpha(0.7)
        end
      end
      controls[#controls + 1] = b
      previous = b
    end
  end

  -- column 1: what is read ----------------------------------------------------------------------------
  local x1 = 12
  heading(view, L.SET_CHANNELS, x1, -4)
  help(view, L.SET_CHANNELS_HELP, x1, -26, COLUMN - 24)
  local y = -72
  for _, def in ipairs({
    { "trade", L.SET_CH_TRADE }, { "market", L.SET_CH_MARKET }, { "general", L.SET_CH_GENERAL },
    { "lfg", L.SET_CH_LFG }, { "say", L.SET_CH_SAY }, { "yell", L.SET_CH_YELL },
  }) do
    local key = def[1]
    check(def[2], x1, y, function() return config().channels[key] end, function(v)
      config().channels[key] = v
      ns.Events.applyChannels()
    end)
    y = y - 24
  end
  heading(view, L.SET_LIFETIME, x1, y - 12)
  choice(x1, y - 38, L.SET_LIFETIME_ITEMS, ITEM_MINUTES,
    function() return math.floor((config().ttlItem or C.TTL.item) / 60) end,
    function(v) config().ttlItem = v * 60 end)
  choice(x1, y - 86, L.SET_LIFETIME_PORTALS, FAST_MINUTES,
    function() return math.floor((config().ttlFast or C.TTL.portal) / 60) end,
    function(v) config().ttlFast = v * 60 end)
  help(view, L.SET_LIFETIME_HELP, x1, y - 136, COLUMN - 24)

  -- column 2: sharing and the market channel -----------------------------------------------------------
  local x2 = COLUMN + 12
  heading(view, L.SET_SHARE_TITLE, x2, -4)
  help(view, L.SET_SHARE_HELP, x2, -26, COLUMN - 24)
  check(L.SET_RELAY, x2, -106, function() return config().relay end, function(v)
    config().relay = v
    Sync.apply(U.now())
  end, L.SET_RELAY_TIP)
  check(L.SET_SHARE, x2, -130, function() return config().share end, function(v)
    config().share = v
    Sync.apply(U.now())
  end, L.SET_SHARE_TIP)
  local shareStatus = help(view, "", x2, -158, COLUMN - 24)

  heading(view, L.SET_MARKET_TITLE, x2, -232)
  help(view, L.SET_MARKET_HELP:format(Compose.MARKET_CHANNEL), x2, -254, COLUMN - 24)
  local marketStatus = help(view, "", x2, -316, COLUMN - 24)
  local marketButton = Skin.button(view, "", 170, function()
    if Compose.marketChannelId() then Compose.leaveMarketChannel() else Compose.joinMarketChannel() end
    local timer = rawget(_G, "C_Timer")
    if timer and timer.After then timer.After(1, function() if view:IsShown() then view:Refresh() end end) end
    view:Refresh()
  end)
  marketButton:SetPoint("TOPLEFT", x2, -336)

  -- one click: one message about the addon in Trade (or General outside a city)
  local REASON = { NO_CHANNEL = "POST_ERR_CHANNEL", FAILED = "POST_ERR_FAILED", LOCKED = "POST_ERR_LOCKED",
    TOO_LONG = "POST_ERR_LONG" }
  local adButton = Skin.button(view, L.SET_AD, 230, function()
    local now = U.now()
    local ok, what = Compose.advertise(now)
    if ok then
      ns.Print(L.POST_DONE:format(what.label))
    elseif what == "AD_WAIT" then
      ns.Print(L.SET_AD_WAIT:format(math.ceil(Compose.adWait(now) / 60)))
    elseif what == "WAIT" then
      ns.Print(L.POST_ERR_WAIT:format(math.ceil(Compose.wait(now))))
    else
      ns.Print(L[REASON[what] or "POST_ERR_FAILED"])
    end
  end)
  adButton:SetPoint("TOPLEFT", x2, -372)
  Skin.tip(adButton, L.SET_AD, L.SET_AD_TIP)

  -- column 3: display, notices, data -------------------------------------------------------------------
  local x3 = 2 * COLUMN + 12
  heading(view, L.SET_DISPLAY, x3, -4)
  check(L.SET_SHOW_UNSURE, x3, -28, function() return config().showUnsure end, function(v) config().showUnsure = v end)
  check(L.SET_SHOW_OWN, x3, -52, function() return config().showOwn end, function(v) config().showOwn = v end)
  check(L.SET_MINIMAP, x3, -76, function() return config().minimap.show end, function(v)
    config().minimap.show = v
    if ns.MinimapButton then ns.MinimapButton.update() end
  end)

  heading(view, L.SET_NOTICES, x3, -116)
  check(L.SET_NOTICE_TOAST, x3, -140, function() return config().notifyToast end, function(v) config().notifyToast = v end)
  check(L.SET_NOTICE_SOUND, x3, -164, function() return config().notifySound end, function(v) config().notifySound = v end)
  check(L.SET_NOTICE_FAVORITES, x3, -188, function() return config().notifyFavorites end,
    function(v) config().notifyFavorites = v end)

  heading(view, L.SET_DATA, x3, -228)
  help(view, L.SET_DATA_HELP, x3, -250, COLUMN - 30)
  local stats = help(view, "", x3, -296, COLUMN - 30)

  local dialogs = rawget(_G, "StaticPopupDialogs")
  local function doClear()
    Store.clear()
    ns.GroupStore.clear()
    ns.Bus.fire("GROUPS_CHANGED")
    ns.Print(L.SET_CLEARED)
    ns.Bus.fire("LISTINGS_CHANGED")
    view:Refresh()
  end
  if type(dialogs) == "table" then
    dialogs.FOREVERMARKETPLACE_CLEAR = {
      text = L.SET_CLEAR_CONFIRM, button1 = rawget(_G, "YES") or "Yes", button2 = rawget(_G, "NO") or "No",
      OnAccept = function() U.guard("clear", doClear) end,
      timeout = 0, whileDead = true, hideOnEscape = true,
    }
  end
  local clear = Skin.button(view, L.SET_CLEAR, 190, function()
    local show = rawget(_G, "StaticPopup_Show")
    if type(dialogs) == "table" and type(show) == "function" then
      show("FOREVERMARKETPLACE_CLEAR")
    else
      doClear()
    end
  end)
  clear:SetPoint("TOPLEFT", x3, -352)

  -- the language of the addon's own texts. Chat is read the same way whatever is chosen.
  heading(view, L.SET_LANGUAGE, x3, -388)
  -- A window is written once, so a new language needs the interface loaded again. The choice asks first
  -- and does it itself; nothing is left half in one language and half in another.
  local wanted
  if type(dialogs) == "table" then
    dialogs.FOREVERMARKETPLACE_LANGUAGE = {
      text = "", button1 = rawget(_G, "YES") or "Yes", button2 = rawget(_G, "NO") or "No",
      OnAccept = function()
        if not wanted then return end
        config().language = wanted
        U.try(rawget(_G, "ReloadUI"))
      end,
      timeout = 0, whileDead = true, hideOnEscape = true,
    }
  end
  local previousLanguage
  for _, code in ipairs(ns.Locale.CHOICES) do
    local b = Skin.button(view, ns.Locale.NAMES[code] or L.SET_LANG_AUTO, 68, function()
      if (config().language or "auto") == code then return end
      local show = rawget(_G, "StaticPopup_Show")
      if type(dialogs) == "table" and type(show) == "function" and type(rawget(_G, "ReloadUI")) == "function" then
        wanted = code
        dialogs.FOREVERMARKETPLACE_LANGUAGE.text =
          L.SET_LANG_RELOAD_ASK:format(ns.Locale.NAMES[code] or L.SET_LANG_AUTO)
        show("FOREVERMARKETPLACE_LANGUAGE")
        return
      end
      -- a client that cannot load the interface again from here: say how
      config().language = code
      local shown = ns.Locale.apply(code)
      ns.Print(L.SET_LANG_CHANGED:format(ns.Locale.NAMES[shown] or shown))
      view:Refresh()
    end)
    if previousLanguage then b:SetPoint("LEFT", previousLanguage, "RIGHT", 3, 0) else b:SetPoint("TOPLEFT", x3, -412) end
    b.Refresh = function(self)
      if (config().language or "auto") == code then
        self:LockHighlight()
        self:SetAlpha(1)
      else
        self:UnlockHighlight()
        self:SetAlpha(0.7)
      end
    end
    controls[#controls + 1] = b
    previousLanguage = b
  end

  local version = Skin.font(view, "OVERLAY", "GameFontDisableSmall", "RIGHT")
  version:SetPoint("BOTTOMRIGHT", -8, 4)
  version:SetText(L.SET_VERSION:format(ns.VERSION))

  function view:Refresh()
    for _, control in ipairs(controls) do control:Refresh() end
    local now = U.now()
    local s = ns.Events.stats
    stats:SetText(L.SET_STATS:format(Store.liveCount(now), C.MAX_LISTINGS, s.read, s.ads))
    if Sync.enabled() then
      local places = Sync.transport.distributions()
      local where = #places > 0 and table.concat(places, ", "):lower() or L.SET_SHARE_NOWHERE
      local st = Sync.stats
      shareStatus:SetText(L.SET_SHARE_STATUS:format(where, Sync.peerCount(now), st.relaySent, st.relayApplied,
        st.applied))
    else
      shareStatus:SetText(L.SET_SHARE_OFF)
    end
    local id = Compose.marketChannelId()
    marketStatus:SetText(id and L.SET_MARKET_JOINED:format(id) or L.SET_MARKET_NOT_JOINED)
    marketButton:SetText(id and L.SET_MARKET_LEAVE or L.SET_MARKET_JOIN)
  end
  ns.Bus.on("SYNC_ACTIVITY", function() if view:IsShown() then view.dirty = true end end)
  view.since = 0
  view:SetScript("OnUpdate", function(self, elapsed)
    self.since = self.since + elapsed
    if self.since < 2 then return end
    self.since = 0
    if self.dirty then
      self.dirty = false
      U.guard("settings", self.Refresh, self)
    end
  end)
  return view
end
