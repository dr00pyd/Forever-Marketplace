-- Forever Marketplace - posting an own listing to a chat channel.
-- The player sees the message, can change it, picks the channel and clicks Post. One click, one message.
local _, ns = ...
local U = ns.U
local L = ns.L
local Skin = ns.Skin
local Compose = ns.Compose

local Post = {}
ns.PostDialog = Post

local frame, form
local channels, picked = {}, 1

local REASONS = { EMPTY = "POST_ERR_EMPTY", TOO_LONG = "POST_ERR_LONG", WAIT = "POST_ERR_WAIT",
  LOCKED = "POST_ERR_LOCKED",
  NO_CHANNEL = "POST_ERR_CHANNEL", FAILED = "POST_ERR_FAILED" }

local function updateCount()
  local frame = frame or form
  local text = U.str(frame.text:GetText()) or ""
  local n = Compose.visibleLength(text)
  frame.count:SetText(L.POST_COUNT:format(n, Compose.MAX_LEN))
  if n > Compose.MAX_LEN then frame.count:SetTextColor(1, 0.3, 0.3) else frame.count:SetTextColor(0.7, 0.7, 0.7) end
end

local function send()
  local now = U.now()
  local ok, reason = Compose.post(U.str(frame.text:GetText()), channels[picked], now)
  if ok then
    frame:Hide()
    ns.Print(L.POST_DONE:format(channels[picked].label))
    return
  end
  if reason == "WAIT" then
    frame.status:SetText(L.POST_ERR_WAIT:format(math.ceil(Compose.wait(now))))
  else
    frame.status:SetText(L[REASONS[reason] or "POST_ERR_FAILED"])
  end
end

local function build()
  local frame = Skin.panel("ForeverMarketplacePostFrame", UIParent, 560, 210)
  form = frame
  frame:SetPoint("CENTER", 0, 120)
  frame:SetFrameStrata("DIALOG")
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:SetClampedToScreen(true)
  local special = rawget(_G, "UISpecialFrames")
  if type(special) == "table" then special[#special + 1] = "ForeverMarketplacePostFrame" end

  local title = Skin.font(frame, "OVERLAY", "GameFontNormalLarge", "LEFT")
  title:SetPoint("TOPLEFT", 16, -14)
  title:SetText(L.POST_TITLE)
  local hint = Skin.font(frame, "OVERLAY", "GameFontHighlightSmall", "LEFT")
  hint:SetPoint("TOPLEFT", 16, -38)
  hint:SetWidth(528)
  if hint.SetWordWrap then hint:SetWordWrap(true) end
  hint:SetTextColor(0.75, 0.75, 0.75)
  hint:SetText(L.POST_HINT)

  -- item links are far longer than what is shown, so the box holds more bytes than the visible limit
  frame.text = Skin.editBox(frame, 520, 1200)
  frame.text:SetPoint("TOPLEFT", 20, -76)
  frame.text:HookScript("OnTextChanged", function() if form.count then U.guard("count", updateCount) end end)
  frame.text:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

  frame.count = Skin.font(frame, "OVERLAY", "GameFontDisableSmall", "RIGHT")
  frame.count:SetPoint("TOPRIGHT", -18, -102)

  frame.channelDrop = Skin.dropdown(frame, 260, L.POST_CHANNEL, function() return channels end,
    function() return picked end, function(i) picked = i end, function(o) return o.label end)
  frame.channelDrop:SetPoint("TOPLEFT", 16, -122)

  frame.status = Skin.font(frame, "OVERLAY", "GameFontRedSmall", "LEFT")
  frame.status:SetPoint("BOTTOMLEFT", 16, 48)
  frame.status:SetWidth(520)

  local post = Skin.button(frame, L.POST_SEND, 120, send)
  post:SetPoint("BOTTOMRIGHT", -140, 14)
  local cancel = Skin.button(frame, L.FORM_CANCEL, 110, function() frame:Hide() end)
  cancel:SetPoint("BOTTOMRIGHT", -16, 14)
end

function Post.open(listing)
  channels = Compose.channels()        -- before the dialog is built: its dropdown reads this at once
  picked = 1
  if not frame then
    local ok, err = pcall(build)
    if not ok then
      ns.Log.error("post dialog", err)
      ns.Print(L.WINDOW_FAILED:format(tostring(err)))
      if form then form:Hide() end
      return
    end
    frame = form
  end
  frame.text:SetText(Compose.text(listing))
  frame.status:SetText(#channels == 0 and L.POST_ERR_CHANNEL or "")
  if frame.channelDrop.Rebuild then frame.channelDrop:Rebuild() end
  updateCount()
  frame:Show()
end

Post._send = function() send() end
Post._frame = function() return frame end
