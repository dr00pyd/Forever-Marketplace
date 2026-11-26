-- Forever Marketplace - quiet notices: a watch matched, a favourite player posted, a trade was recorded.
-- A notice is a small panel on the player's own screen and, if wanted, one short sound. Nothing is sent to
-- anybody. Clicking the notice opens the listing.
local _, ns = ...
local U = ns.U
local L = ns.L
local DB = ns.DB
local Skin = ns.Skin
local Money = ns.Money
local M = ns.ListingModel
local Watch = ns.Watchlist

local Notify = {}
ns.Notifications = Notify

local SHOW_SECONDS = 8
local MIN_GAP = 3            -- at most one notice this often; the rest are counted into the next one
local frame, hideAt, lastShown, queued = nil, 0, 0, 0
Notify.shown = 0

local function build()
  frame = Skin.panel("ForeverMarketplaceNotice", UIParent, 340, 58)
  frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
  frame:SetFrameStrata("HIGH")
  frame:EnableMouse(true)
  frame:Hide()
  frame.title = Skin.font(frame, "OVERLAY", "GameFontNormal", "LEFT")
  frame.title:SetPoint("TOPLEFT", 12, -10)
  frame.title:SetWidth(316)
  frame.text = Skin.font(frame, "OVERLAY", "GameFontHighlightSmall", "LEFT")
  frame.text:SetPoint("TOPLEFT", 12, -30)
  frame.text:SetWidth(316)
  frame:SetScript("OnMouseUp", function(self)
    self:Hide()
    if self.open then U.guard("notice", self.open) end
  end)
  frame:SetScript("OnUpdate", function(self)
    if U.now() >= hideAt then self:Hide() end
  end)
end

-- Shows a notice. `open` is what a click does.
function Notify.show(title, text, open)
  local config = DB.config()
  local now = U.now()
  if now - lastShown < MIN_GAP then
    queued = queued + 1
    return false
  end
  if config.notifySound then
    local sound, kit = rawget(_G, "PlaySound"), rawget(_G, "SOUNDKIT")
    local id = type(kit) == "table" and (kit.AUCTION_WINDOW_OPEN or kit.IG_QUEST_LIST_OPEN) or nil
    if sound and id then pcall(sound, id) end
  end
  Notify.shown = Notify.shown + 1
  lastShown = now
  if not config.notifyToast then return true end
  if not frame then build() end
  if queued > 0 then
    text = text .. "  " .. L.NOTICE_MORE:format(queued)
    queued = 0
  end
  frame.title:SetText(title)
  frame.text:SetText(text)
  frame.open = open
  hideAt = now + SHOW_SECONDS
  frame:Show()
  return true
end

local function line(l)
  local price = Money.listing(l, Money.plain)
  return ("%s - %s - %s"):format(M.title(l), price, l.seller_character_name)
end

ns.Bus.on("WATCH_HIT", function(l, watches, favorite)
  local title
  if watches and watches[1] then
    title = L.NOTICE_WATCH:format(Watch.describe(watches[1], Money.plain, L))
  elseif favorite then
    title = L.NOTICE_FAVORITE:format(l.seller_character_name)
  else
    return
  end
  Notify.show(title, line(l), function() ns.Bus.fire("SHOW_LISTING", l.listing_id) end)
end)

ns.Bus.on("TRADE_RECORDED", function(entry)
  Notify.show(L.NOTICE_TRADE:format(entry.partner), L.NOTICE_TRADE_HINT,
    function() ns.Bus.fire("SHOW_PLAYER", entry.partner) end)
end)

function Notify.reset()
  lastShown, queued, Notify.shown = 0, 0, 0
  if frame then frame:Hide() end
end
Notify._frame = function() return frame end
