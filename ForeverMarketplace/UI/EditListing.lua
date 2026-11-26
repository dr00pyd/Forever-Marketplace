-- Forever Marketplace - the form for writing or changing an own listing.
-- An item can be dragged from a bag onto the item box, or its name typed (a name that matches exactly one
-- item gets that item's id; anything else stays as the words the player wrote).
local _, ns = ...
local C = ns.C
local U = ns.U
local L = ns.L
local Skin = ns.Skin
local Store = ns.ListingStore
local T = C.TYPE

local Edit = {}
ns.EditListing = Edit

local TYPES = {
  { value = T.SELL, label = "TYPE_SELL" }, { value = T.BUY, label = "TYPE_BUY" }, { value = T.TRADE, label = "TYPE_TRADE" },
  { value = T.SERVICE_OFFER, label = "TYPE_SERVICE_OFFER" }, { value = T.SERVICE_REQUEST, label = "TYPE_SERVICE_REQUEST" },
}
local PRICE_TYPES = {
  { value = C.PRICE.UNIT, label = "PRICE_EACH" }, { value = C.PRICE.STACK, label = "PRICE_STACK" },
  { value = C.PRICE.TOTAL, label = "PRICE_TOTAL" }, { value = C.PRICE.UNSPECIFIED, label = "FORM_PRICE_PLAIN" },
}
local MATS = {
  { value = C.MATS.UNKNOWN, label = "FORM_MATS_UNKNOWN" }, { value = C.MATS.CUSTOMER, label = "FORM_MATS_CUSTOMER" },
  { value = C.MATS.CRAFTER, label = "FORM_MATS_CRAFTER" },
}

local frame, form, state, onDone, editingId
local layout

local function isService(t) return t == T.SERVICE_OFFER or t == T.SERVICE_REQUEST end

local function professions()
  local out = { { value = nil, text = L.FORM_NO_PROFESSION } }
  for _, p in ipairs(ns.ServiceParser.PROFESSIONS) do out[#out + 1] = { value = p.key, text = p.key } end
  return out
end

local function indexOf(list, value)
  for i, o in ipairs(list) do
    if o.value == value then return i end
  end
  return 1
end

local function number(box)
  local n = tonumber(U.str(box:GetText()) or "")
  if n and n >= 0 and n == math.floor(n) then return n end
  return nil
end

-- Reads the form into listing fields.
local function collect()
  local f = { listing_type = TYPES[state.type].value, negotiable = state.negotiable }
  local g, s, c = number(frame.gold), number(frame.silver), number(frame.copper)
  if g or s or c then
    f.price_copper = (g or 0) * C.COPPER_PER_GOLD + (s or 0) * C.COPPER_PER_SILVER + (c or 0)
  end
  f.description = U.str(frame.description:GetText())
  if isService(f.listing_type) then
    f.profession = professions()[state.profession].value
    f.service = U.str(frame.service:GetText())
    -- the link is kept only while the field still shows what was linked
    if state.service_link and state.service_name == f.service then
      f.service_link, f.spell_id = state.service_link, state.spell_id
    end
    f.materials_requirement = MATS[state.mats].value
    if f.price_copper then f.price_type = C.PRICE.FEE end
  else
    local name = U.str(frame.item:GetText())
    f.item_name = name
    if name then
      if state.item_id and state.item_name == name then
        f.item_id, f.item_link = state.item_id, state.item_link
      else
        local id, shown = ns.ItemParser.resolve(name)      -- an exact, unique name gets its item id
        f.item_id, f.item_name = id, shown
      end
    end
    f.quantity = number(frame.quantity)
    if f.quantity == 0 then f.quantity = nil end
    if f.price_copper then f.price_type = PRICE_TYPES[state.priceType].value end
    if f.listing_type == T.TRADE then f.want_name = U.str(frame.want:GetText()) end
  end
  return f
end

local ERRORS = { ITEM = "FORM_ERR_ITEM", SERVICE = "FORM_ERR_SERVICE", PRICE = "FORM_ERR_PRICE",
  QUANTITY = "FORM_ERR_QUANTITY", DUPLICATE = "FORM_ERR_DUPLICATE", TYPE = "FORM_ERR_TYPE", NOT_OWN = "FORM_ERR_TYPE" }

local function save(thenPost)
  local fields = collect()
  local result, reason
  if editingId then
    result, reason = Store.edit(editingId, fields, U.now())
  else
    result, reason = Store.createManual(fields, ns.Events.ownMeta())
  end
  if not result then
    frame.error:SetText(L[ERRORS[reason] or "FORM_ERR_TYPE"])
    return
  end
  frame:Hide()
  if onDone then U.guard("form done", onDone, result) end
  if thenPost then ns.PostDialog.open(result) end
end

-- The other direction: a trade message typed or pasted here fills in the form. The same reader that reads
-- the chat is used, so what the form shows is exactly how others' addons will understand the message.
local function fillFromText()
  local text = U.str(frame.paste:GetText())
  if not text then return end
  local result = ns.ChatParser.parse(text)
  local p = result.listings and result.listings[1]
  if not p then
    frame.error:SetText(L.FORM_ERR_READ)
    return
  end
  frame.error:SetText("")
  for i, t in ipairs(TYPES) do
    if t.value == p.type then state.type = i end
  end
  state.item_id, state.item_link, state.item_name = p.item_id, p.item_link, p.item_name
  state.negotiable = p.negotiable or false
  state.priceType = indexOf(PRICE_TYPES, p.price_type or C.PRICE.UNIT)
  state.mats = indexOf(MATS, p.materials or C.MATS.UNKNOWN)
  state.profession = indexOf(professions(), p.profession)
  frame.item:SetText(p.item_name or "")
  frame.quantity:SetText(p.quantity and tostring(p.quantity) or "")
  frame.service:SetText(p.service or "")
  state.service_link, state.service_name, state.spell_id = nil, nil, nil
  frame.want:SetText(p.want_name or "")
  local price = p.price_copper
  frame.gold:SetText(price and tostring(math.floor(price / C.COPPER_PER_GOLD)) or "")
  frame.silver:SetText(price and tostring(math.floor((price % C.COPPER_PER_GOLD) / C.COPPER_PER_SILVER)) or "")
  frame.copper:SetText(price and tostring(price % C.COPPER_PER_SILVER) or "")
  frame.negotiable:Refresh()
  for _, dd in ipairs({ frame.typeDrop, frame.profDrop, frame.matsDrop, frame.priceTypeDrop }) do
    if dd.Rebuild then dd:Rebuild() end
  end
  layout()
  if #result.listings > 1 then
    frame.error:SetText(L.FORM_READ_FIRST:format(#result.listings))
  elseif p.price_max then
    frame.error:SetText(L.FORM_READ_RANGE)       -- "5-10g": the form holds one price, the lower one
  elseif p.flags and p.flags.price_ambiguous then
    frame.error:SetText(L.PRICE_UNCLEAR)
  end
end

-- Shows the rows that belong to the chosen type.
function layout()
  local t = TYPES[state.type].value
  local service = isService(t)
  for _, w in ipairs(frame.itemRows) do w:SetShown(not service) end
  for _, w in ipairs(frame.serviceRows) do w:SetShown(service) end
  for _, w in ipairs(frame.tradeRows) do w:SetShown(t == T.TRADE) end
  frame.priceLabel:SetText(service and L.FORM_FEE or L.FORM_PRICE)
  frame.priceTypeDrop:SetShown(not service)
end

-- Shift-clicking something in the game (an item in a bag, a recipe in the profession window, a link in
-- chat) asks the game to "insert a link". While one of the form's fields has the cursor, the link goes there.
--   item field:     an item link sets the item (name, id and link)
--   service field:  a recipe or enchant link sets what is offered, and the profession it belongs to
--   other fields:   the name is typed in; the message field gets the link itself
local function onInsertLink(link)
  if not frame or not frame:IsShown() or type(link) ~= "string" or U.isSecret(link) then return end
  local kind = link:match("|H(%a+):")
  local name = link:match("|h%[(.-)%]|h")
  local id = tonumber(link:match("|H%a+:(%d+)"))
  if not kind or not name or name == "" then return end
  if frame.item:HasFocus() then
    if kind == "item" then
      state.item_id, state.item_link, state.item_name = id, link, name
      frame.item:SetText(name)
    else
      frame.item:Insert(name)
    end
  elseif frame.service:HasFocus() then
    local shown = name
    local key, ps = ns.ServiceParser.findProfession(ns.Normalizer.lower(name))
    if key and ps == 1 and name:find("^[%a ]+:%s*%S") then
      shown = name:gsub("^[%a ]+:%s*", "")            -- "Enchanting: Enchant Weapon - Crusader"
      state.profession = indexOf(professions(), key)
      if frame.profDrop.Rebuild then frame.profDrop:Rebuild() end
    end
    shown = ns.Normalizer.cut(shown, C.MAX_NAME_LEN)
    state.service_link, state.service_name, state.spell_id = link, shown, (kind ~= "item") and id or nil
    frame.service:SetText(shown)
  elseif frame.paste:HasFocus() then
    frame.paste:Insert(link)
  elseif frame.want:HasFocus() then
    frame.want:Insert(name)
  elseif frame.description:HasFocus() then
    frame.description:Insert(name)
  end
end

local linkHooked = false
local function hookLinks()
  if linkHooked then return end
  local hook = rawget(_G, "hooksecurefunc")
  local util = rawget(_G, "ChatFrameUtil")
  if type(hook) ~= "function" then return end
  local function safe(link) U.guard("link", onInsertLink, link) end
  if type(util) == "table" and type(util.InsertLink) == "function" then
    hook(util, "InsertLink", safe)
    linkHooked = true
  elseif type(rawget(_G, "ChatEdit_InsertLink")) == "function" then
    hook("ChatEdit_InsertLink", safe)
    linkHooked = true
  end
end

-- An item dropped on the item box: take its link, name and id.
local function takeCursorItem()
  local kind, id, link = U.try(rawget(_G, "GetCursorInfo"))
  if U.clean(kind) ~= "item" then return end
  id, link = U.num(id), U.str(link)
  local name = link and link:match("%[(.-)%]") or nil
  if not name and id then
    local api = rawget(_G, "C_Item")
    name = U.str(U.try(type(api) == "table" and api.GetItemNameByID or nil, id))
  end
  if not name then return end
  state.item_id, state.item_link, state.item_name = id, link, name
  frame.item:SetText(name)
  U.try(rawget(_G, "ClearCursor"))
end

local function label(text, x, y)
  local fs = Skin.font(form, "OVERLAY", "GameFontNormalSmall", "LEFT")
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetText(text)
  return fs
end

local function build()
  local frame = Skin.panel("ForeverMarketplaceEditFrame", UIParent, 440, 462)
  form = frame
  frame:SetPoint("CENTER", 0, 40)
  frame:SetFrameStrata("DIALOG")
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:SetClampedToScreen(true)
  local special = rawget(_G, "UISpecialFrames")
  if type(special) == "table" then special[#special + 1] = "ForeverMarketplaceEditFrame" end

  frame.title = Skin.font(frame, "OVERLAY", "GameFontNormalLarge", "LEFT")
  frame.title:SetPoint("TOPLEFT", 16, -14)

  local X, W = 16, 250
  label(L.FORM_TYPE, X, -46)
  frame.typeDrop = Skin.dropdown(frame, 220, nil, function() return TYPES end,
    function() return state.type end,
    function(i) state.type = i; if frame then layout() end end,
    function(o) return L[o.label] end)
  frame.typeDrop:SetPoint("TOPLEFT", X, -60)

  -- items
  local itemLabel = label(L.FORM_ITEM, X, -96)
  frame.item = Skin.editBox(frame, W, C.MAX_NAME_LEN)
  frame.item:SetPoint("TOPLEFT", X + 4, -110)
  frame.item:SetScript("OnReceiveDrag", function() U.guard("drop", takeCursorItem) end)
  frame.item:HookScript("OnMouseDown", function() U.guard("drop", takeCursorItem) end)
  local itemHint = Skin.font(frame, "OVERLAY", "GameFontDisableSmall", "LEFT")
  itemHint:SetPoint("TOPLEFT", X, -134)
  itemHint:SetText(L.FORM_ITEM_HINT)
  local qtyLabel = label(L.FORM_QUANTITY, X + W + 30, -96)
  frame.quantity = Skin.editBox(frame, 70, 6, true)
  frame.quantity:SetPoint("TOPLEFT", X + W + 34, -110)
  frame.itemRows = { itemLabel, frame.item, itemHint, qtyLabel, frame.quantity }

  -- services
  local profLabel = label(L.FORM_PROFESSION, X, -96)
  frame.profDrop = Skin.dropdown(frame, 180, nil, professions,
    function() return state.profession end, function(i) state.profession = i end,
    function(o) return o.text end)
  frame.profDrop:SetPoint("TOPLEFT", X, -110)
  local matsLabel = label(L.FORM_MATS, X + 200, -96)
  frame.matsDrop = Skin.dropdown(frame, 200, nil, function() return MATS end,
    function() return state.mats end, function(i) state.mats = i end,
    function(o) return L[o.label] end)
  frame.matsDrop:SetPoint("TOPLEFT", X + 200, -110)
  local serviceLabel = label(L.FORM_SERVICE, X, -144)
  frame.service = Skin.editBox(frame, 396, C.MAX_NAME_LEN)
  frame.service:SetPoint("TOPLEFT", X + 4, -158)
  local serviceHint = Skin.font(frame, "OVERLAY", "GameFontDisableSmall", "LEFT")
  serviceHint:SetPoint("TOPLEFT", X, -182)
  serviceHint:SetText(L.FORM_SERVICE_HINT)
  frame.serviceRows = { profLabel, frame.profDrop, matsLabel, frame.matsDrop, serviceLabel, frame.service,
    serviceHint }

  -- trade: what is wanted in return
  local wantLabel = label(L.FORM_WANT, X, -152)
  frame.want = Skin.editBox(frame, 396, C.MAX_NAME_LEN)
  frame.want:SetPoint("TOPLEFT", X + 4, -166)
  frame.tradeRows = { wantLabel, frame.want }

  -- price
  frame.priceLabel = label(L.FORM_PRICE, X, -200)
  local function coin(x, texture)
    local box = Skin.editBox(frame, 56, 6, true)
    box:SetPoint("TOPLEFT", x, -214)
    local icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetSize(14, 14)
    icon:SetPoint("LEFT", box, "RIGHT", 3, 0)
    icon:SetTexture(texture)
    return box
  end
  frame.gold = coin(X + 4, "Interface\\MoneyFrame\\UI-GoldIcon")
  frame.silver = coin(X + 88, "Interface\\MoneyFrame\\UI-SilverIcon")
  frame.copper = coin(X + 172, "Interface\\MoneyFrame\\UI-CopperIcon")
  frame.silver:SetMaxLetters(2)
  frame.copper:SetMaxLetters(2)
  frame.priceTypeDrop = Skin.dropdown(frame, 130, nil, function() return PRICE_TYPES end,
    function() return state.priceType end, function(i) state.priceType = i end,
    function(o) return L[o.label] end)
  frame.priceTypeDrop:SetPoint("TOPLEFT", X + 262, -213)
  frame.negotiable = Skin.checkbox(frame, L.NEGOTIABLE, function() return state.negotiable end,
    function(v) state.negotiable = v end)
  frame.negotiable:SetPoint("TOPLEFT", X, -242)
  local priceHint = Skin.font(frame, "OVERLAY", "GameFontDisableSmall", "LEFT")
  priceHint:SetPoint("LEFT", frame.negotiable, "RIGHT", 110, 0)
  priceHint:SetText(L.FORM_PRICE_HINT)

  label(L.FORM_DESCRIPTION, X, -276)
  frame.description = Skin.editBox(frame, 396, C.MAX_DESCRIPTION_LEN)
  frame.description:SetPoint("TOPLEFT", X + 4, -290)

  label(L.FORM_PASTE, X, -326)
  frame.paste = Skin.editBox(frame, 300, 1200)
  frame.paste:SetPoint("TOPLEFT", X + 4, -340)
  frame.paste:SetScript("OnEnterPressed", function(self) self:ClearFocus(); U.guard("read", fillFromText) end)
  local read = Skin.button(frame, L.FORM_READ, 90, function() fillFromText() end)
  read:SetPoint("LEFT", frame.paste, "RIGHT", 8, 0)
  Skin.tip(read, L.FORM_READ, L.FORM_READ_TIP)

  frame.error = Skin.font(frame, "OVERLAY", "GameFontRedSmall", "LEFT")
  frame.error:SetPoint("BOTTOMLEFT", 16, 46)
  frame.error:SetWidth(400)

  local saveButton = Skin.button(frame, L.FORM_SAVE, 90, function() save(false) end)
  saveButton:SetPoint("BOTTOMLEFT", 16, 14)
  local savePost = Skin.button(frame, L.FORM_SAVE_POST, 150, function() save(true) end)
  savePost:SetPoint("LEFT", saveButton, "RIGHT", 6, 0)
  Skin.tip(savePost, L.FORM_SAVE_POST, L.FORM_SAVE_POST_TIP)
  local cancel = Skin.button(frame, L.FORM_CANCEL, 90, function() frame:Hide() end)
  cancel:SetPoint("BOTTOMRIGHT", -16, 14)
  hookLinks()
end

-- Opens the form. `listing` nil = a new listing; `asCopy` = a new listing filled in from `listing`.
function Edit.open(listing, done, asCopy)
  onDone = done
  editingId = (listing and not asCopy) and listing.listing_id or nil
  local l = listing or {}
  -- the state exists before the form is built: the dropdowns read it the moment they are created
  state = {
    type = indexOf(TYPES, l.listing_type or T.SELL),
    priceType = indexOf(PRICE_TYPES, l.price_type or C.PRICE.UNIT),
    mats = indexOf(MATS, l.materials_requirement or C.MATS.UNKNOWN),
    profession = indexOf(professions(), l.profession),
    negotiable = l.negotiable or false,
    item_id = l.item_id, item_link = l.item_link, item_name = l.item_name,
    service_link = l.service_link, service_name = l.service, spell_id = l.spell_id,
  }
  if not frame then
    local ok, err = pcall(build)
    if not ok then
      ns.Log.error("form", err)
      ns.Print(L.WINDOW_FAILED:format(tostring(err)))
      if form then form:Hide() end
      return
    end
    frame = form               -- only a completely built form is kept
  end
  frame.title:SetText(editingId and L.FORM_TITLE_EDIT or L.FORM_TITLE_NEW)
  frame.item:SetText(l.item_name or "")
  frame.quantity:SetText(l.quantity and tostring(l.quantity) or "")
  frame.service:SetText(l.service or "")
  frame.want:SetText(l.want_name or "")
  frame.description:SetText(l.description or "")
  frame.paste:SetText("")
  local p = l.price_copper
  frame.gold:SetText(p and tostring(math.floor(p / C.COPPER_PER_GOLD)) or "")
  frame.silver:SetText(p and tostring(math.floor((p % C.COPPER_PER_GOLD) / C.COPPER_PER_SILVER)) or "")
  frame.copper:SetText(p and tostring(p % C.COPPER_PER_SILVER) or "")
  frame.error:SetText("")
  frame.negotiable:Refresh()
  for _, dd in ipairs({ frame.typeDrop, frame.profDrop, frame.matsDrop, frame.priceTypeDrop }) do
    if dd.Rebuild then dd:Rebuild() end
  end
  layout()
  frame:Show()
end

-- For the offline tests.
Edit._collect = function() return collect() end
Edit._save = function(thenPost) save(thenPost) end
Edit._read = function() fillFromText() end
Edit._link = function(link) onInsertLink(link) end
Edit._frame = function() return frame end
