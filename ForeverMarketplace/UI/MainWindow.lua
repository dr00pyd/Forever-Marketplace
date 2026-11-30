-- Forever Marketplace - the main window: frame, tabs and the mode badge.
-- Built the first time it is opened, so the addon costs nothing at login beyond reading chat.
local _, ns = ...
local U = ns.U
local L = ns.L
local DB = ns.DB
local Skin = ns.Skin
local Sync = ns.CommunitySync
local Watch = ns.Watchlist
local Store = ns.ListingStore

local Win = {}
ns.MainWindow = Win

local MIN_W, MIN_H, MAX_W, MAX_H = 980, 580, 1500, 1000
local TABS = {
  { key = "browse", label = "TAB_BROWSE", view = "browse" },
  { key = "selling", label = "TAB_SELLING", view = "browse" },
  { key = "buying", label = "TAB_BUYING", view = "browse" },
  { key = "services", label = "TAB_SERVICES", view = "browse" },
  { key = "trading", label = "TAB_TRADING", view = "browse" },
  { key = "groups", label = "TAB_GROUPS", view = "groups" },
  { key = "mine", label = "TAB_MINE", view = "mine" },
  { key = "watch", label = "TAB_WATCHLIST", view = "watch" },
  { key = "rep", label = "TAB_REPUTATION", view = "rep" },
  { key = "settings", label = "TAB_SETTINGS", view = "settings" },
}
Win.TABS = TABS

local frame
local views = {}
local built = false
local current = 1

local function setTitle(f, text)
  if f.SetTitle and pcall(f.SetTitle, f, text) then return end
  local title = (f.TitleContainer and f.TitleContainer.TitleText) or f.TitleText
  if title and title.SetText then title:SetText(text) return end
  local fs = Skin.font(f, "OVERLAY", "GameFontNormal", "CENTER")
  fs:SetPoint("TOP", 0, -6)
  fs:SetText(text)
end

local function savePlace()
  local w = DB.config().window
  w.width, w.height = math.floor(frame:GetWidth() + 0.5), math.floor(frame:GetHeight() + 0.5)
  local point, _, relPoint, x, y = frame:GetPoint(1)
  if point then w.point, w.relPoint, w.x, w.y = point, relPoint, math.floor(x + 0.5), math.floor(y + 0.5) end
end

local function tabIndex(key)
  for i, tab in ipairs(TABS) do
    if tab.key == key then return i end
  end
  return 1
end

local function selectTab(index)
  current = index
  local tab = TABS[index]
  DB.config().ui.tab = tab.key
  if rawget(_G, "PanelTemplates_SetTab") then pcall(PanelTemplates_SetTab, frame, index) end
  for i, button in ipairs(frame.tabButtons) do
    if button.plain then button:SetAlpha(i == index and 1 or 0.6) end
  end
  for name, view in pairs(views) do
    if name ~= tab.view then view:Hide() end
  end
  local view = views[tab.view]
  view:Show()
  if tab.view == "browse" then view:SetTab(tab.key) else view:Refresh() end
end

-- The Watchlist tab shows how many matches came in since it was last opened.
local function updateTabLabels()
  if not frame then return end
  local button = frame.tabButtons[tabIndex("watch")]
  local text = L.TAB_WATCHLIST
  if Watch.unseen > 0 then text = text .. " (" .. math.min(Watch.unseen, 99) .. ")" end
  if button.shownText ~= text then
    button.shownText = text
    button:SetText(text)
    if not button.plain and rawget(_G, "PanelTemplates_TabResize") then pcall(PanelTemplates_TabResize, button, 0) end
  end
end

local function buildTabs()
  frame.tabButtons = {}
  local previous
  for i, tab in ipairs(TABS) do
    local button, template = Skin.create("Button", "ForeverMarketplaceFrameTab" .. i, frame,
      "PanelTabButtonTemplate")
    button:SetID(i)
    button:SetText(L[tab.label])
    if not template then
      button.plain = true
      button:SetSize(92, 24)
      local fs = Skin.font(button, "OVERLAY", "GameFontNormalSmall", "CENTER")
      fs:SetAllPoints()
      button:SetFontString(fs)
      button:SetText(L[tab.label])
    end
    if previous then
      button:SetPoint("TOPLEFT", previous, "TOPRIGHT", template and 1 or 4, 0)
    else
      button:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 11, 2)
    end
    button:SetScript("OnClick", function(self)
      local sound = rawget(_G, "PlaySound")
      local kit = rawget(_G, "SOUNDKIT")
      if sound and kit and kit.IG_CHARACTER_INFO_TAB then pcall(sound, kit.IG_CHARACTER_INFO_TAB) end
      U.guard("tab", selectTab, self:GetID())
    end)
    if template and rawget(_G, "PanelTemplates_TabResize") then pcall(PanelTemplates_TabResize, button, 0) end
    frame.tabButtons[i] = button
    previous = button
  end
  if rawget(_G, "PanelTemplates_SetNumTabs") then pcall(PanelTemplates_SetNumTabs, frame, #TABS) end
end

-- The mode badge: says where the data comes from, nothing else.
local function buildBadge()
  local badge = CreateFrame("Frame", nil, frame)
  badge:SetSize(96, 18)
  badge:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -34, -3)
  badge:SetFrameLevel(frame:GetFrameLevel() + 20)
  local text = Skin.font(badge, "OVERLAY", "GameFontNormalSmall", "RIGHT")
  text:SetAllPoints()
  badge.text = text
  badge:EnableMouse(true)
  badge:SetScript("OnEnter", function(self)
    local tip = rawget(_G, "GameTooltip")
    if not tip then return end
    local now = U.now()
    tip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    if Sync.mode(now) == "COMMUNITY" then
      local total, by = Sync.peerCounts(now)
      tip:AddLine(L.MODE_COMMUNITY_TITLE, 1, 0.82, 0)
      tip:AddLine(L.MODE_COMMUNITY_1:format(total), 1, 1, 1, true)
      for _, way in ipairs({ { "CHANNEL", L.NET_WAY_CHANNEL }, { "GUILD", L.NET_WAY_GUILD }, { "PARTY", L.NET_WAY_GROUP },
          { "RAID", L.NET_WAY_RAID } }) do
        if by[way[1]] then tip:AddLine(L.MODE_COMMUNITY_WAY:format(way[2], by[way[1]]), 0.8, 0.8, 0.8) end
      end
      tip:AddLine(L.MODE_COMMUNITY_CITY:format(by.CITY or 0), 0.45, 0.9, 0.45)
      tip:AddLine(Sync.inTradeCity(now) and L.MODE_YOU_CITY or L.MODE_YOU_AWAY, 0.8, 0.8, 0.8, true)
      tip:AddLine(L.MODE_COMMUNITY_2, 1, 1, 1, true)
    else
      tip:AddLine(L.MODE_TOOLTIP_TITLE, 1, 0.82, 0)
      tip:AddLine(L.MODE_TOOLTIP_1, 1, 1, 1, true)
      if Sync.enabled() then
        tip:AddLine(L.MODE_SHARING_NO_PEERS, 1, 1, 1, true)
      else
        tip:AddLine(L.MODE_TOOLTIP_2, 1, 1, 1, true)
      end
    end
    tip:AddLine(L.MODE_TOOLTIP_COUNT:format(Store.liveCount(now)), 0.7, 0.7, 0.7)
    tip:Show()
  end)
  badge:SetScript("OnLeave", Skin.hideTooltip)
  -- "NETWORK 12": how many other players' addons are active on the network right now
  function badge:Update()
    local now = U.now()
    if Sync.mode(now) == "COMMUNITY" then
      self.text:SetText(L.MODE_NETWORK:format(Sync.peerCount(now)))
      self.text:SetTextColor(0.45, 0.9, 0.45)
    else
      self.text:SetText(L.MODE_LOCAL)
      self.text:SetTextColor(1, 0.82, 0)
    end
  end
  -- players come and go without a message saying so: the number is brought up to date now and then
  badge.since = 0
  badge:SetScript("OnUpdate", function(self, elapsed)
    self.since = self.since + (elapsed or 0)
    if self.since >= 10 then
      self.since = 0
      self:Update()
    end
  end)
  badge:Update()
  frame.badge = badge
end

local function buildResizer()
  frame:SetResizable(true)
  if frame.SetResizeBounds then
    frame:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
  elseif frame.SetMinResize then
    frame:SetMinResize(MIN_W, MIN_H)
    frame:SetMaxResize(MAX_W, MAX_H)
  end
  local grip = CreateFrame("Button", nil, frame)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", -3, 3)
  grip:SetFrameLevel(510)                    -- above the window border (level 500)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  local function relayout()
    local view = views[TABS[current].view]
    if view and view:IsShown() then
      if view.Layout then view:Layout() end
      view:Refresh()
    end
  end
  grip:SetScript("OnMouseDown", function() frame:StartSizing("BOTTOMRIGHT") end)
  grip:SetScript("OnMouseUp", function()
    frame:StopMovingOrSizing()
    savePlace()
    U.guard("resize", relayout)
  end)
end

local function build()
  local w = DB.config().window
  frame = rawget(_G, "ForeverMarketplaceFrame")       -- left over from a failed first attempt
  if not frame then
    frame = Skin.create("Frame", "ForeverMarketplaceFrame", UIParent, "ButtonFrameTemplate",
      "BasicFrameTemplateWithInset", BackdropTemplateMixin and "BackdropTemplate" or nil)
  end
  frame:Hide()
  frame:SetSize(math.max(MIN_W, math.min(MAX_W, w.width or 1000)), math.max(MIN_H, math.min(MAX_H, w.height or 620)))
  if w.point then
    frame:SetPoint(w.point, UIParent, w.relPoint or w.point, w.x or 0, w.y or 0)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
  end
  frame:SetFrameStrata("HIGH")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); savePlace() end)
  if not frame.Bg and not frame.NineSlice and frame.SetBackdrop then
    frame:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 24,
      insets = { left = 6, right = 6, top = 6, bottom = 6 } })
  end
  setTitle(frame, L.TITLE)
  if frame.SetPortraitToAsset then pcall(frame.SetPortraitToAsset, frame, "Interface\\Icons\\INV_Misc_Coin_01") end
  -- The template's own close button asks the panel manager to hide the window, which is refused in
  -- combat for addon windows. Hiding the frame directly always works.
  local close = frame.CloseButton
  if not close then
    close = Skin.create("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, 0)
  end
  close:SetScript("OnClick", function() frame:Hide() end)
  local special = rawget(_G, "UISpecialFrames")
  if type(special) == "table" then special[#special + 1] = "ForeverMarketplaceFrame" end

  local content = CreateFrame("Frame", nil, frame)
  content:SetPoint("TOPLEFT", 12, -66)
  content:SetPoint("BOTTOMRIGHT", -12, 32)
  frame.content = content

  current = tabIndex(DB.config().ui.tab)
  views.browse = ns.BrowseView.create(content)
  views.groups = ns.GroupsView.create(content)
  views.mine = ns.MyListings.create(content)
  views.watch = ns.WatchlistView.create(content)
  views.rep = ns.ReputationView.create(content)
  views.settings = ns.SettingsView.create(content)
  buildTabs()
  buildBadge()
  buildResizer()

  frame:SetScript("OnShow", function()
    local sound, kit = rawget(_G, "PlaySound"), rawget(_G, "SOUNDKIT")
    if sound and kit and kit.IG_CHARACTER_INFO_OPEN then pcall(sound, kit.IG_CHARACTER_INFO_OPEN) end
    frame.badge:Update()
    updateTabLabels()
    U.guard("show", selectTab, current)
  end)
  frame:SetScript("OnHide", Skin.hideTooltip)
end

local function ensure()
  if built then return true end
  if not DB.db then return false end
  local ok, err = pcall(build)
  if not ok then
    -- a half-built window is worse than none: say so, and try again from scratch next time
    ns.Log.error("window", err)
    ns.Print(L.WINDOW_FAILED:format(tostring(err)))
    if frame then frame:Hide() end
    frame, views = nil, {}
    return false
  end
  built = true
  return true
end

function Win.toggle()
  if not ensure() then return end
  if frame:IsShown() then frame:Hide() else frame:Show() end
end

function Win.isShown()
  return built and frame ~= nil and frame:IsShown()
end

-- Opens the window on a tab; `after(view)` runs once that view is showing.
local function open(key, after)
  if not ensure() then return end
  current = tabIndex(key)
  if frame:IsShown() then selectTab(current) else frame:Show() end
  if after then U.guard("open", after, views[TABS[current].view]) end
end
Win.open = open

ns.Bus.on("TOGGLE_WINDOW", function() Win.toggle() end)
ns.Bus.on("SHOW_SELLER", function(name) open("browse", function(view) view:ShowSeller(name) end) end)
ns.Bus.on("SHOW_WATCH", function(w) open("browse", function(view) view:ShowWatch(w) end) end)
ns.Bus.on("SHOW_PLAYER", function(name) open("rep", function(view) view:ShowPlayer(name) end) end)
ns.Bus.on("SHOW_LISTING", function(id)
  local l = Store.get(id)
  if not l then return end
  open(l.is_own and "mine" or "browse", function(view)
    if view.Reset and not l.is_own then view:Reset() end
    view:Select(id)
  end)
end)
ns.Bus.on("SYNC_ACTIVITY", function() if frame and frame.badge then frame.badge:Update() end end)
for _, message in ipairs({ "WATCH_HIT", "WATCH_SEEN" }) do
  ns.Bus.on(message, function() U.guard("tabs", updateTabLabels) end)
end

-- The addon list button next to the minimap (declared in the .toc).
function ForeverMarketplace_OnCompartmentClick()
  U.guard("compartment", Win.toggle)
end
