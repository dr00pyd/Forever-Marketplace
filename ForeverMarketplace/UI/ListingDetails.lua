-- Forever Marketplace - the details of the selected listing and everything a player can do with it.
-- Somebody else's listing: whisper, watch, favourite, rate, see the player's other listings, dismiss.
-- The player's own listing: edit, post to chat, confirm or renew, reserve, pause, mark as sold, delete.
local _, ns = ...
local C = ns.C
local U = ns.U
local L = ns.L
local Skin = ns.Skin
local Money = ns.Money
local ItemInfo = ns.ItemInfo
local Store = ns.ListingStore
local Life = ns.ListingLifecycle
local M = ns.ListingModel
local Reviews = ns.Reviews
local Prices = ns.PriceHistory
local Watch = ns.Watchlist
local T = C.TYPE
local S = C.STATUS

local Details = {}
ns.ListingDetails = Details

local WIDTH = 330

-- The text suggested for a whisper, built from the listing. The player can change it before sending.
function Details.whisperText(l)
  local title = M.title(l)
  if l.listing_type == T.SELL then
    if l.price_copper and l.price_copper > 0 then
      return L.WHISPER_TEMPLATE_SELL_PRICE:format(title, Money.listing(l, Money.plain))
    end
    return L.WHISPER_TEMPLATE_SELL:format(title)
  elseif l.listing_type == T.BUY then
    return L.WHISPER_TEMPLATE_BUY:format(title)
  elseif l.listing_type == T.TRADE then
    return L.WHISPER_TEMPLATE_TRADE:format(title)
  elseif l.listing_type == T.SERVICE_OFFER then
    return L.WHISPER_TEMPLATE_SERVICE_OFFER:format(title)
  end
  return L.WHISPER_TEMPLATE_SERVICE_REQUEST:format(title)
end

-- Opens the chat box addressed to the poster with the suggested text in it. Nothing is sent: the player
-- presses Enter themself.
function Details.openWhisper(l)
  return Details.openWhisperTo(l.seller_character_name, l.seller_character_guid, Details.whisperText(l))
end

-- The same for any player and any text (the Groups tab uses it).
function Details.openWhisperTo(name, guid, text)
  -- ask the game whether this player can be whispered at all; the answer arrives a moment later and is
  -- shown as a line in chat if the answer is no
  local chat = rawget(_G, "C_ChatInfo")
  if guid and type(chat) == "table" and type(chat.RequestCanLocalWhisperTarget) == "function" then
    Details.asked = { guid = guid, name = name }
    U.try(chat.RequestCanLocalWhisperTarget, guid)
  end
  local util = rawget(_G, "ChatFrameUtil")
  -- The target is set on the chat box itself, the way the game's own "reply" does it. Building "/w name
  -- text" and letting the game split it would cut a two-word name, or swallow the first word of the text.
  if type(util) == "table" and type(util.ChooseBoxForSend) == "function" and type(util.OpenChat) == "function" then
    local ok = pcall(function()
      local box = util.ChooseBoxForSend()
      box:SetChatType("WHISPER")
      box:SetTellTarget(name)
      util.OpenChat(text)
      box:UpdateHeader()
    end)
    if ok then return true end
  end
  if type(util) == "table" and type(util.SendTellWithMessage) == "function" then
    if pcall(util.SendTellWithMessage, name, text) then return true end
  end
  local legacy = rawget(_G, "ChatFrame_SendTellWithMessage")
  if type(legacy) == "function" and pcall(legacy, name, text) then return true end
  local open = (type(util) == "table" and util.OpenChat) or rawget(_G, "ChatFrame_OpenChat")
  if type(open) == "function" and pcall(open, "/w " .. name .. " " .. text) then return true end
  ns.Print(L.WHISPER_FAILED:format(name))
  return false
end

-- The game's answer to "can this player be whispered": 0 yes, 1 yes (guild), 2 offline, 3 other faction.
ns.Bus.on("WHISPER_CHECK", function(guid, status)
  local asked = Details.asked
  if not asked or asked.guid ~= guid then return end
  Details.asked = nil
  if status == 2 then ns.Print(L.WHISPER_OFFLINE:format(asked.name))
  elseif status == 3 then ns.Print(L.WHISPER_FACTION:format(asked.name)) end
end)

local function materialsLine(l)
  local offer = l.listing_type == T.SERVICE_OFFER
  if l.materials_requirement == C.MATS.CUSTOMER then
    return offer and L.DETAIL_MATS_CUSTOMER or L.DETAIL_MATS_CUSTOMER_REQ
  elseif l.materials_requirement == C.MATS.CRAFTER then
    return offer and L.DETAIL_MATS_CRAFTER or L.DETAIL_MATS_CRAFTER_REQ
  end
  return nil
end

local PAYMENT = { COD = "DETAIL_PAY_COD", MAIL = "DETAIL_PAY_MAIL", TRADE = "DETAIL_PAY_TRADE" }
local STATUS_LABEL = { [S.ACTIVE] = "STATUS_ACTIVE", [S.RESERVED] = "STATUS_RESERVED", [S.PAUSED] = "STATUS_PAUSED",
  [S.SOLD] = "STATUS_SOLD", [S.CANCELLED] = "STATUS_CANCELLED", [S.EXPIRED] = "STATUS_EXPIRED",
  [S.PENDING] = "STATUS_PENDING" }
Details.STATUS_LABEL = STATUS_LABEL
local ORIGIN_LABEL = { [C.ORIGIN.CHAT] = "ORIGIN_CHAT", [C.ORIGIN.MANUAL] = "ORIGIN_MANUAL", [C.ORIGIN.SYNC] = "ORIGIN_SYNC" }

-- The fact lines under the price, in reading order.
function Details.lines(l, now)
  local out = {}
  local function add(text, r, g, b) out[#out + 1] = { text, r or 0.9, g or 0.9, b or 0.9 } end
  local head = Skin.typeLabel(l)
  if l.status ~= S.ACTIVE and STATUS_LABEL[l.status] then head = head .. "  -  " .. L[STATUS_LABEL[l.status]] end
  add(head, 1, 0.82, 0)
  if l.quantity then
    add(L.DETAIL_QUANTITY:format(l.quantity_in_stacks and L.DETAIL_STACKS:format(l.quantity) or tostring(l.quantity)))
  end
  -- price per item and price for all of it, whichever of the two the listing did not state
  if l.price_copper and l.price_copper > 0 and l.quantity and l.quantity > 1 and not l.quantity_in_stacks
      and not l.price_max then
    if l.price_type == C.PRICE.UNIT then
      add(L.DETAIL_TOTAL:format(Money.icons(l.price_copper * l.quantity)))
    elseif l.price_type == C.PRICE.TOTAL then
      add(L.DETAIL_PER_ITEM:format(Money.icons(math.floor(l.price_copper / l.quantity + 0.5))))
    end
  end
  if l.bundle_price then add(L.BUNDLE_PRICE:format(Money.icons(l.bundle_price))) end
  if l.want_name then add(L.DETAIL_WANTS:format(l.want_name)) end
  if M.isService(l) then
    if l.profession then add(L.DETAIL_PROFESSION:format(l.profession)) end
    if l.service then add(L.DETAIL_SERVICE:format(l.service)) end
    -- the enchants the message names that are one certain recipe each, as links: hovering one opens the
    -- game's own tooltip for it (what it does, what it takes)
    local recipes = ns.Recipes.ofListing(l)
    if #recipes > 0 then
      local links = {}
      for i, entry in ipairs(recipes) do links[i] = ns.Recipes.link(entry) end
      add(L.DETAIL_RECIPES:format(table.concat(links, " ")))
    end
    local mats = materialsLine(l)
    if mats then add(mats) end
  end
  if l.negotiable then add(L.NEGOTIABLE) end
  if l.firm then add(L.DETAIL_FIRM) end
  if l.location then add(L.DETAIL_LOCATION:format(l.location)) end
  if l.payment_method and PAYMENT[l.payment_method] then add(L[PAYMENT[l.payment_method]]) end
  if l.description then add(l.description) end
  local who = l.seller_character_name
  if l.faction == "Alliance" then who = who .. "  |cff8fb8ff" .. L.FACTION_ALLIANCE .. "|r"
  elseif l.faction == "Horde" then who = who .. "  |cffff7a7a" .. L.FACTION_HORDE .. "|r" end
  add(L.DETAIL_PLAYER:format(who))
  if (l.seen_count or 1) > 1 then
    add(L.DETAIL_SEEN:format(Skin.age(now - l.last_seen_at), l.seen_count), 0.7, 0.7, 0.7)
  else
    add(L.DETAIL_LISTED:format(Skin.age(now - l.created_at)), 0.7, 0.7, 0.7)
  end
  if (l.revision or 1) > 1 and l.updated_at and l.updated_at ~= l.created_at then
    add(L.DETAIL_UPDATED:format(Skin.age(now - l.updated_at)), 0.7, 0.7, 0.7)
  end
  if l.is_own and l.confirmed_at then
    add(L.DETAIL_CONFIRMED:format(Skin.age(now - l.confirmed_at)), 0.7, 0.7, 0.7)
  elseif l.origin == C.ORIGIN.SYNC then
    -- a listing its owner stands behind: when the owner's addon last said so
    add(L.DETAIL_OWNER_CONFIRMED:format(Skin.age(now - (l.last_seen_at or now))), 0.7, 0.7, 0.7)
  end
  local mine = ns.Identity.ruleset()
  if l.ruleset and l.ruleset ~= "unknown" and mine ~= "unknown" and l.ruleset ~= mine then
    add(L.DETAIL_MARKET:format(l.ruleset), 0.7, 0.7, 0.7)
  end
  local left = Life.remaining(l, now)
  if left and (l.status == S.ACTIVE or l.status == S.RESERVED or l.status == S.EXPIRED) then
    add(left > 0 and L.DETAIL_EXPIRES:format(Skin.age(left)) or L.DETAIL_EXPIRED, 0.7, 0.7, 0.7)
  end
  local source = L[ORIGIN_LABEL[l.origin] or "ORIGIN_CHAT"]
  if l.source_channel then source = source .. " (" .. l.source_channel .. ")" end
  add(L.DETAIL_SOURCE:format(source), 0.7, 0.7, 0.7)
  -- How a line from chat got here: this addon read it in the player's own chat, or another player's addon
  -- read it and passed it on.
  if l.origin == C.ORIGIN.CHAT and not l.is_own then
    if l.relayed_by then
      add(L.DETAIL_REACH_PASSED:format(l.relayed_by), 0.55, 0.78, 1)
    else
      add(L.DETAIL_REACH_DIRECT, 0.7, 0.7, 0.7)
    end
  end
  return out
end

-- What earlier listings asked for the same item. Always worded as asking prices, never as sales.
function Details.priceLine(l, now)
  if not l.item_id then return nil end
  local verdict, s = Prices.compare(l, now)
  if not s then s = Prices.summary(l.item_id, l.listing_type == T.BUY and "B" or "S", now) end
  if not s then return nil end
  local label = l.listing_type == T.BUY and L.PRICES_OFFERED or L.PRICES_ASKED
  local text = label:format(Money.icons(s.median), s.n, Skin.age(s.latest))
  if s.n > 1 and s.low ~= s.high then
    text = text .. "\n" .. L.PRICES_RANGE:format(Money.icons(s.low), Money.icons(s.high), Money.icons(s.average))
  end
  if s.latestPrice then text = text .. "\n" .. L.PRICES_LATEST:format(Money.icons(s.latestPrice)) end
  if s.recentMedian and s.recentN < s.n then
    local trend = L.PRICES_STEADY
    if s.recentMedian > s.median * 1.1 then trend = L.PRICES_RISING
    elseif s.recentMedian < s.median * 0.9 then trend = L.PRICES_FALLING end
    text = text .. "\n" .. L.PRICES_WEEK:format(Money.icons(s.recentMedian), s.recentN, trend)
  end
  if verdict == "LOW" then text = text .. "\n|cff6fd96f" .. L.PRICES_LOW .. "|r"
  elseif verdict == "HIGH" then text = text .. "\n|cffff9a5c" .. L.PRICES_HIGH .. "|r" end
  return text
end

-- Notes that keep the player from reading more into a listing than it says.
function Details.notes(l)
  local out = {}
  if l.price_ambiguous then out[#out + 1] = L.PRICE_UNCLEAR end
  if l.origin == C.ORIGIN.CHAT and (l.parser_confidence or 1) < C.UNSURE_BELOW + 0.2 then
    out[#out + 1] = L.DETAIL_UNSURE
  end
  return out
end

-- The buttons for a listing: { { label, action, tip, enabled }, ... }. `host` is the view that owns the panel.
function Details.actions(l, host)
  local now = U.now()
  local out = {}
  local function add(label, fn, tip, enabled) out[#out + 1] = { label = label, fn = fn, tip = tip, enabled = enabled ~= false } end
  local function changed()
    ns.Bus.fire("LISTINGS_CHANGED")
    host:Refresh()
  end
  if l.is_own then
    local function status(to)
      return function()
        Store.setStatus(l.listing_id, to, U.now())
        if to == S.DELETED then host.selectedId = nil end
        changed()
      end
    end
    add(L.BTN_EDIT, function() ns.EditListing.open(l, changed) end, L.BTN_EDIT_TIP)
    if Life.isLive(l, now) then
      add(L.BTN_POST, function() ns.PostDialog.open(l) end, L.BTN_POST_TIP)
    end
    if not l.owner_confirmed then
      add(L.BTN_CONFIRM, function() Store.confirm(l.listing_id, U.now()); changed() end, L.BTN_CONFIRM_TIP)
    elseif l.status == S.ACTIVE or l.status == S.EXPIRED or l.status == S.RESERVED then
      add(L.BTN_RENEW, function() Store.confirm(l.listing_id, U.now()); changed() end, L.BTN_RENEW_TIP)
    end
    if l.status == S.ACTIVE then add(L.BTN_RESERVE, status(S.RESERVED), L.BTN_RESERVE_TIP) end
    if l.status == S.RESERVED then add(L.BTN_UNRESERVE, status(S.ACTIVE)) end
    if l.status == S.ACTIVE or l.status == S.RESERVED then add(L.BTN_PAUSE, status(S.PAUSED), L.BTN_PAUSE_TIP) end
    if l.status == S.PAUSED or l.status == S.SOLD or l.status == S.CANCELLED then
      add(L.BTN_RESUME, status(S.ACTIVE))
    end
    if Life.canChange(l, S.SOLD) then add(L.BTN_SOLD, status(S.SOLD), L.BTN_SOLD_TIP) end
    if l.status ~= S.CANCELLED and Life.canChange(l, S.CANCELLED) then
      add(L.BTN_CANCEL, status(S.CANCELLED), L.BTN_CANCEL_TIP)
    end
    if l.status ~= S.RESERVED and l.status ~= S.PAUSED then
      add(L.BTN_DUPLICATE, function() ns.EditListing.open(l, changed, true) end, L.BTN_DUPLICATE_TIP)
    end
    add(L.BTN_DELETE, status(S.DELETED), L.BTN_DELETE_TIP)
  else
    add(L.BTN_WHISPER, function() Details.openWhisper(l) end)
    add(L.BTN_WATCH, function()
      local sellSide = l.listing_type ~= T.BUY and l.listing_type ~= T.SERVICE_REQUEST
      local spec
      if M.isService(l) and l.profession then
        spec = { kind = "profession", text = l.profession, name = l.profession, types = sellSide and "SELL" or "BUY" }
      else
        spec = { kind = "item", item_id = l.item_id, text = l.item_name, name = l.item_name,
          types = sellSide and "SELL" or "BUY" }
      end
      local w, reason = Watch.add(spec, U.now())
      ns.Print(w and L.WATCH_ADDED:format(Watch.describe(w, Money.plain, L)) or L["WATCH_FAIL_" .. tostring(reason)])
      ns.Bus.fire("WATCHES_CHANGED")
    end, L.BTN_WATCH_TIP)
    add(L.BTN_SELLER, function() ns.Bus.fire("SHOW_SELLER", l.seller_character_name) end, L.BTN_SELLER_TIP)
    add(L.BTN_DISMISS, function()
      Store.dismiss(l.listing_id, U.now())
      host.selectedId = nil
      changed()
    end, L.BTN_DISMISS_TIP)
    add(L.BTN_IGNORE, function()
      Reviews.setIgnored(l.seller_character_name, true, U.now())
      ns.Print(L.IGNORED:format(l.seller_character_name))
      host.selectedId = nil
      ns.Bus.fire("REVIEWS_CHANGED")
      changed()
    end, L.BTN_IGNORE_TIP)
    if ns.DB.config().dev and l.origin == C.ORIGIN.CHAT and l.original_message then
      -- developer mode: one click marks a listing as read wrongly. The message is kept without the name.
      add(L.BTN_WRONG, function()
        local db = ns.DB.db
        if type(db.review) ~= "table" then db.review = {} end
        if #db.review < C.REVIEW_MAX then db.review[#db.review + 1] = "wrong|" .. l.original_message end
        ns.Print(L.WRONG_SAVED:format(#db.review))
      end, L.BTN_WRONG_TIP)
    end
  end
  return out
end

function Details.create(parent, host)
  local panel = Skin.create("Frame", nil, parent, "InsetFrameTemplate")
  if not panel.Bg and not panel.NineSlice then
    local bg = panel:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.35)
  end
  local PAD = Skin.PAD
  local TEXT_WIDTH = WIDTH - 2 * PAD

  local empty = Skin.font(panel, "OVERLAY", "GameFontDisable", "CENTER")
  empty:SetPoint("CENTER", 0, 20)
  empty:SetWidth(240)
  if empty.SetWordWrap then empty:SetWordWrap(true) end
  empty:SetText(L.DETAIL_EMPTY)

  local body = CreateFrame("Frame", nil, panel)
  body:SetAllPoints()
  body:Hide()
  if body.SetClipsChildren then body:SetClipsChildren(true) end

  local iconButton = CreateFrame("Button", nil, body)
  iconButton:SetSize(48, 48)
  iconButton:SetPoint("TOPLEFT", PAD, -PAD)
  local icon = iconButton:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints()
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  iconButton:SetScript("OnEnter", function(self)
    if panel.listing then ItemInfo.tooltip(self, panel.listing, "ANCHOR_LEFT") end
  end)
  iconButton:SetScript("OnLeave", Skin.hideTooltip)

  local title = Skin.font(body, "OVERLAY", "GameFontNormalLarge", "LEFT")
  title:SetPoint("TOPLEFT", iconButton, "TOPRIGHT", 10, -2)
  title:SetWidth(TEXT_WIDTH - 58)
  if title.SetWordWrap then title:SetWordWrap(true) end
  if title.SetMaxLines then title:SetMaxLines(2) end
  local price = Skin.font(body, "OVERLAY", "GameFontHighlightLarge", "LEFT")
  price:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
  price:SetWidth(TEXT_WIDTH - 58)

  -- links in the text (the enchants a listing names) show the game's own tooltip when hovered, and go
  -- into the chat box when shift-clicked, like links anywhere in the game
  if body.SetHyperlinksEnabled then
    body:SetHyperlinksEnabled(true)
    body:SetScript("OnHyperlinkEnter", function(self, link)
      local tip = rawget(_G, "GameTooltip")
      if not tip or type(link) ~= "string" then return end
      tip:SetOwner(self, "ANCHOR_CURSOR")
      if pcall(tip.SetHyperlink, tip, link) then tip:Show() else tip:Hide() end
    end)
    body:SetScript("OnHyperlinkLeave", Skin.hideTooltip)
    body:SetScript("OnHyperlinkClick", function(_, _, text)
      local shift = rawget(_G, "IsModifiedClick")
      if type(shift) ~= "function" or not U.try(shift, "CHATLINK") then return end
      local util = rawget(_G, "ChatFrameUtil")
      local insert = (type(util) == "table" and util.InsertLink) or rawget(_G, "ChatEdit_InsertLink")
      if type(insert) == "function" and type(text) == "string" then pcall(insert, text) end
    end)
  end

  -- everything below the header flows downward in one text block, so nothing can overlap
  local facts = Skin.font(body, "OVERLAY", "GameFontHighlightSmall", "LEFT")
  facts:SetWidth(TEXT_WIDTH)
  facts:SetJustifyV("TOP")
  if facts.SetWordWrap then facts:SetWordWrap(true) end
  if facts.SetSpacing then facts:SetSpacing(3) end

  -- the player's own notes about the poster
  local reviewRow = CreateFrame("Frame", nil, body)
  reviewRow:SetSize(TEXT_WIDTH, 20)
  local stars = Skin.stars(reviewRow, function(value)
    if not panel.listing then return end
    Reviews.setStars(panel.listing.seller_character_name, value, U.now())
    panel:SetListing(panel.listing)
    ns.Bus.fire("REVIEWS_CHANGED")
  end)
  stars:SetPoint("LEFT", 0, 0)
  local favorite = Skin.checkbox(reviewRow, L.FAVORITE,
    function() return panel.listing and Reviews.isFavorite(panel.listing.seller_character_name) end,
    function()
      if not panel.listing then return end
      Reviews.toggleFavorite(panel.listing.seller_character_name, U.now())
      ns.Bus.fire("REVIEWS_CHANGED")
    end)
  favorite:SetPoint("LEFT", stars, "RIGHT", 12, 0)
  Skin.tip(favorite, L.FAVORITE, L.FAVORITE_TIP)

  local reminder = Skin.font(body, "OVERLAY", "GameFontDisableSmall", "LEFT")
  reminder:SetPoint("BOTTOMLEFT", PAD, PAD - 2)
  reminder:SetWidth(TEXT_WIDTH)

  -- up to nine buttons, three to a row, from the bottom up
  local buttons = {}
  local BW, BH, GAP = 100, 22, 5
  for i = 1, 9 do
    local b = Skin.button(body, "", BW, function(self) if self.fn then self.fn() end end)
    b:SetHeight(BH)
    b:HookScript("OnEnter", function(self)
      local tip = rawget(_G, "GameTooltip")
      if not tip or not self.tipText then return end
      tip:SetOwner(self, "ANCHOR_TOP")
      tip:AddLine(self.labelText or "", 1, 1, 1)
      tip:AddLine(self.tipText, 1, 0.82, 0, true)
      tip:Show()
    end)
    b:HookScript("OnLeave", Skin.hideTooltip)
    buttons[i] = b
  end
  panel.buttons = buttons

  local function layoutButtons(actions)
    local rows = math.ceil(#actions / 3)
    for i, b in ipairs(buttons) do
      local a = actions[i]
      if a then
        local row = math.floor((i - 1) / 3)
        local col = (i - 1) % 3
        b:ClearAllPoints()
        b:SetPoint("BOTTOMLEFT", PAD + col * (BW + GAP), PAD + 14 + (rows - 1 - row) * (BH + 4))
        b:SetText(a.label)
        b.fn, b.tipText, b.labelText = a.fn, a.tip, a.label
        b:SetEnabled(a.enabled)
        b:Show()
      else
        b.fn = nil
        b:Hide()
      end
    end
    return rows
  end

  function panel:SetListing(l)
    self.listing = l
    if not l then
      body:Hide()
      empty:Show()
      return
    end
    empty:Hide()
    body:Show()
    local now = U.now()
    icon:SetTexture(ItemInfo.icon(l))
    title:SetText(ItemInfo.coloredTitle(l))
    local priceText, hasPrice = Money.listing(l)
    price:SetText(priceText)
    if hasPrice then price:SetTextColor(1, 1, 1) else price:SetTextColor(0.65, 0.65, 0.65) end

    local rows = {}
    -- what the player must not miss comes first: it is the part that is cut last when space runs out
    for _, note in ipairs(Details.notes(l)) do rows[#rows + 1] = "|cffff8040" .. note .. "|r" end
    for _, line in ipairs(Details.lines(l, now)) do
      rows[#rows + 1] = ("|cff%02x%02x%02x%s|r"):format(line[2] * 255, line[3] * 255, line[4] * 255, line[1])
    end
    local review = (not l.is_own) and Reviews.get(l.seller_character_name) or nil
    if review and review.note then rows[#rows + 1] = "|cffffd100" .. L.YOUR_NOTE .. ":|r " .. review.note end
    local priceLine = Details.priceLine(l, now)
    if priceLine then rows[#rows + 1] = "\n|cffffd100" .. L.PRICES_TITLE .. "|r\n" .. priceLine end
    if l.original_message then
      -- the message exactly as it was posted; "|" doubled so stray codes cannot change how it is drawn
      local shown = l.original_message:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", "")
        :gsub("|H.-|h(.-)|h", "%1"):gsub("|", "||")
      if #shown > 260 then shown = ns.Normalizer.cut(shown, 260) .. "..." end
      rows[#rows + 1] = "\n|cffffd100" .. L.DETAIL_ORIGINAL .. "|r\n|cffbfbfbf" .. shown .. "|r"
    end
    facts:SetText(table.concat(rows, "\n"))

    local headerHeight = math.max(48, (title:GetStringHeight() or 16) + 4 + (price:GetStringHeight() or 14))
    facts:ClearAllPoints()
    facts:SetPoint("TOPLEFT", body, "TOPLEFT", PAD, -(PAD + headerHeight + 10))

    local buttonRows = layoutButtons(Details.actions(l, host))
    -- the text gets exactly the room between the header and the buttons: a long listing is cut, never
    -- drawn across the buttons
    local below = PAD + 14 + buttonRows * (BH + 4) + 4 + (l.is_own and 0 or 24)
    local room = (self:GetHeight() or 400) - (PAD + headerHeight + 10) - below - 4
    facts:SetHeight(math.max(40, room))
    reviewRow:SetShown(not l.is_own)
    reviewRow:ClearAllPoints()
    reviewRow:SetPoint("BOTTOMLEFT", PAD, PAD + 14 + buttonRows * (BH + 4) + 4)
    stars:Set(review and review.stars or nil)
    favorite:Refresh()
    reminder:SetText(l.is_own and L.DETAIL_OWN_HINT or L.DETAIL_NOT_ONLINE)
  end

  panel:SetListing(nil)
  return panel
end

Details.WIDTH = WIDTH
