-- Forever Marketplace - the listing list: search, filters, sortable columns, and the details beside it.
-- The list is the game's own virtual scroll box: only the visible rows exist as frames, however many
-- listings there are.
local _, ns = ...
local C = ns.C
local U = ns.U
local L = ns.L
local DB = ns.DB
local Skin = ns.Skin
local Store = ns.ListingStore
local Money = ns.Money
local ItemInfo = ns.ItemInfo
local Reviews = ns.Reviews
local Watch = ns.Watchlist
local M = ns.ListingModel
local T = C.TYPE

local Browse = {}
ns.BrowseView = Browse

local COL_PRICE, COL_SELLER, COL_AGE = 160, 120, 46
local REFRESH_SECONDS = 0.4      -- at most this often while listings stream in
local AGE_SECONDS = 15           -- the "age" column is brought up to date this often

local TAB_TYPES = {
  browse = nil,
  selling = { [T.SELL] = true },
  buying = { [T.BUY] = true },
  services = { [T.SERVICE_OFFER] = true, [T.SERVICE_REQUEST] = true },
  trading = { [T.TRADE] = true },
}

local TYPE_OPTIONS = {
  { label = "ALL", value = nil },
  { label = "TYPE_SELL", value = T.SELL },
  { label = "TYPE_BUY", value = T.BUY },
  { label = "TYPE_TRADE", value = T.TRADE },
  { label = "TYPE_SERVICE_OFFER", value = T.SERVICE_OFFER },
  { label = "TYPE_SERVICE_REQUEST", value = T.SERVICE_REQUEST },
}
local SERVICE_TYPE_OPTIONS = {
  { label = "ALL", value = nil },
  { label = "TYPE_SERVICE_OFFER", value = T.SERVICE_OFFER },
  { label = "TYPE_SERVICE_REQUEST", value = T.SERVICE_REQUEST },
}

-- Item classes of the game (the numbers are the same in every language).
local ITEM_CLASSES = {
  { id = 2, fallback = "Weapons" }, { id = 4, fallback = "Armor" }, { id = 0, fallback = "Consumables" },
  { id = 7, fallback = "Trade goods" }, { id = 9, fallback = "Recipes" }, { id = 1, fallback = "Bags" },
}

local PRICE_OPTIONS = {
  { label = "ANY" },
  { label = "PRICE_HAS", hasPrice = true },
  { under = 1 * C.COPPER_PER_GOLD },
  { under = 10 * C.COPPER_PER_GOLD },
  { under = 100 * C.COPPER_PER_GOLD },
  { over = 100 * C.COPPER_PER_GOLD },
}
local AGE_OPTIONS = { { label = "ANY" }, { maxAge = 5 * 60 }, { maxAge = 15 * 60 }, { maxAge = 60 * 60 } }
-- who posted it and where it came from
local SHOW_OPTIONS = {
  { label = "ALL" },
  { label = "SHOW_FAVORITES", favorites = true },
  { label = "SHOW_RATED", minStars = 4 },
  { label = "SHOW_SHARED", origin = C.ORIGIN.SYNC },
  { label = "SHOW_CHAT", origin = C.ORIGIN.CHAT },
  { label = "SHOW_PRICED_SURE", sure = true },
}

local function optionLabel(opt)
  if opt.label then return L[opt.label] end
  if opt.under then return L.PRICE_UNDER:format(Money.plain(opt.under)) end
  if opt.over then return L.PRICE_OVER:format(Money.plain(opt.over)) end
  if opt.maxAge then return L.AGE_UNDER:format(Skin.age(opt.maxAge)) end
  if opt.text then return opt.text end
  return "?"
end

local function categoryOptions(tab)
  local out = { { label = "ALL" } }
  if tab ~= "services" then
    if tab == "browse" then
      out[#out + 1] = { label = "CAT_ITEMS", category = "ITEM" }
      out[#out + 1] = { label = "CAT_SERVICES", category = "SERVICE" }
    end
    local api = rawget(_G, "C_Item")
    local classInfo = (type(api) == "table" and api.GetItemClassInfo) or rawget(_G, "GetItemClassInfo")
    for _, cls in ipairs(ITEM_CLASSES) do
      local name = U.str(U.try(classInfo, cls.id)) or cls.fallback
      out[#out + 1] = { text = name, itemClass = cls.id }
    end
  end
  if tab == "browse" or tab == "services" then
    for _, p in ipairs(ns.ServiceParser.PROFESSIONS) do
      out[#out + 1] = { text = p.key, profession = p.key }
    end
  end
  return out
end

-- ---------------------------------------------------------------------------------------------------
-- Rows (also used by the My Listings view)
-- ---------------------------------------------------------------------------------------------------
local function buildRow(row, view)
  row.built = true
  row:SetHeight(Skin.ROW_HEIGHT)
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local stripe = row:CreateTexture(nil, "BACKGROUND")
  stripe:SetAllPoints()
  stripe:SetColorTexture(1, 1, 1, 0.03)
  local selected = row:CreateTexture(nil, "BORDER")
  selected:SetAllPoints()
  selected:SetColorTexture(1, 0.82, 0, 0.16)
  selected:Hide()
  row.selected = selected
  local hl = row:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.08)
  -- with /fm dev on: how the line reached this player, as a coloured edge and a faint tint
  row.reachTint = row:CreateTexture(nil, "BACKGROUND")
  row.reachTint:SetAllPoints()
  row.reachTint:Hide()
  row.reach = row:CreateTexture(nil, "BORDER")
  row.reach:SetPoint("TOPLEFT", 0, 0)
  row.reach:SetPoint("BOTTOMLEFT", 0, 0)
  row.reach:SetWidth(4)
  row.reach:Hide()

  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(30, 30)
  row.icon:SetPoint("LEFT", 4, 0)
  row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

  row.age = Skin.font(row, "OVERLAY", "GameFontHighlightSmall", "RIGHT")
  row.age:SetPoint("RIGHT", -6, 0)
  row.age:SetWidth(COL_AGE)
  row.seller = Skin.font(row, "OVERLAY", "GameFontHighlightSmall", "LEFT")
  row.seller:SetPoint("RIGHT", row.age, "LEFT", -6, 0)
  row.seller:SetWidth(COL_SELLER)
  row.price = Skin.font(row, "OVERLAY", "GameFontHighlightSmall", "RIGHT")
  row.price:SetPoint("RIGHT", row.seller, "LEFT", -10, 0)
  row.price:SetWidth(COL_PRICE)

  row.name = Skin.font(row, "OVERLAY", "GameFontNormal", "LEFT")
  row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, -1)
  row.name:SetPoint("RIGHT", row.price, "LEFT", -8, 0)
  row.sub = Skin.font(row, "OVERLAY", "GameFontDisableSmall", "LEFT")
  row.sub:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 8, 1)
  row.sub:SetPoint("RIGHT", row.price, "LEFT", -8, 0)

  row:SetScript("OnClick", function(self, button)
    local l = self.listing
    if not l then return end
    if button == "RightButton" then
      -- right-click: the chat box opens to the poster (nothing is sent)
      U.guard("select", view.Select, view, l.listing_id)
      if not l.is_own then U.guard("whisper", ns.ListingDetails.openWhisper, l) end
    elseif l.item_id and Browse.isLinkClick() then
      -- the game's own "link this" click (shift-click by default): the item link goes into the chat box.
      -- With no chat box open there is nowhere to put it, and the click selects as usual.
      if not Browse.insertLink(l) then U.guard("select", view.Select, view, l.listing_id) end
    else
      U.guard("select", view.Select, view, l.listing_id)
    end
  end)
  row:SetScript("OnEnter", function(self)
    if self.listing then ItemInfo.tooltip(self, self.listing, "ANCHOR_RIGHT") end
  end)
  row:SetScript("OnLeave", Skin.hideTooltip)
end

local function subLine(l, view)
  local parts = {}
  if view.showType then parts[#parts + 1] = Skin.typeTag(l) end
  if view.showStatus and l.status ~= C.STATUS.ACTIVE then
    local key = ns.ListingDetails.STATUS_LABEL[l.status]
    if key then parts[#parts + 1] = "|cffffd100" .. L[key] .. "|r" end
  elseif l.status == C.STATUS.RESERVED then
    parts[#parts + 1] = "|cffffd100" .. L.STATUS_RESERVED .. "|r"
  end
  if l.quantity then
    parts[#parts + 1] = l.quantity_in_stacks and L.DETAIL_STACKS:format(l.quantity) or ("x" .. l.quantity)
  end
  if l.want_name then parts[#parts + 1] = L.DETAIL_WANTS:format(l.want_name) end
  if l.negotiable then parts[#parts + 1] = L.NEGOTIABLE end
  if l.location and not (M.isShortLived(l) and not l.service) then parts[#parts + 1] = l.location end
  if l.origin == C.ORIGIN.SYNC then parts[#parts + 1] = "|cff6fd96f" .. L.ORIGIN_SYNC_SHORT .. "|r" end
  return table.concat(parts, "  ")
end

-- How a listing reached this player, shown only with /fm dev on: "direct" (heard in their own chat),
-- "passed" (a chat line passed on by another player's addon), "shared" (announced by its owner's addon).
Browse.REACH_COLOR = { direct = { 0.30, 0.85, 0.35 }, passed = { 0.35, 0.65, 1 }, shared = { 0.75, 0.50, 1 } }
function Browse.reachKind(l)
  if not ns.DB.config().dev or l.is_own then return nil end
  if l.relayed_by then return "passed" end
  if l.origin == C.ORIGIN.CHAT then return "direct" end
  if l.origin == C.ORIGIN.SYNC then return "shared" end
  return nil
end

-- Draws one listing into a row. `view` needs .selectedId, .showType, .showStatus and :Select(id).
function Browse.fillRow(row, l, view)
  if not row.built then buildRow(row, view) end
  local now = view.now or U.now()
  row.listing = l
  row.icon:SetTexture(ItemInfo.icon(l))
  row.name:SetText(ItemInfo.coloredTitle(l))
  row.sub:SetText(subLine(l, view))
  local priceText, hasPrice = Money.listing(l)
  row.price:SetText(priceText)
  if hasPrice then row.price:SetTextColor(1, 1, 1) else row.price:SetTextColor(0.6, 0.6, 0.6) end
  local who = l.seller_character_name
  local review = (not l.is_own) and Reviews.get(who) or nil
  if review and review.stars then who = review.stars .. "|TInterface\\Common\\ReputationStar:10:10:0:0:32:32:0:16:0:16|t " .. who end
  row.seller:SetText(who)
  if l.is_own or (review and review.favorite) then
    row.seller:SetTextColor(1, 0.82, 0)
  else
    row.seller:SetTextColor(0.85, 0.85, 0.85)
  end
  row.age:SetText(Skin.age(now - (l.last_seen_at or now)))
  row.selected:SetShown(view.selectedId == l.listing_id)
  local kind = Browse.reachKind(l)
  row.reachKind = kind
  if kind then
    local c = Browse.REACH_COLOR[kind]
    row.reach:SetColorTexture(c[1], c[2], c[3], 0.95)
    row.reachTint:SetColorTexture(c[1], c[2], c[3], 0.10)
  end
  row.reach:SetShown(kind ~= nil)
  row.reachTint:SetShown(kind ~= nil)
end

function Browse.isLinkClick()
  local modified = rawget(_G, "IsModifiedClick")
  if type(modified) == "function" then return U.try(modified, "CHATLINK") == true end
  local shift = rawget(_G, "IsShiftKeyDown")
  return type(shift) == "function" and U.try(shift) == true
end

-- Puts the listing's item link into the open chat box, as shift-clicking an item does anywhere in the game.
function Browse.insertLink(l)
  local api = rawget(_G, "C_Item")
  local _, link = U.try(type(api) == "table" and api.GetItemInfo or rawget(_G, "GetItemInfo"), l.item_id)
  link = U.str(link)
  if not link then return false end
  local util = rawget(_G, "ChatFrameUtil")
  local insert = (type(util) == "table" and util.InsertLink) or rawget(_G, "ChatEdit_InsertLink")
  if type(insert) ~= "function" then return false end
  return U.try(insert, link) and true or false
end

-- The column headers above a listing list. Returns the header frame; `onSort(key)` is called on a click.
function Browse.header(parent, view, onSort, plain)
  local header = CreateFrame("Frame", nil, parent)
  header:SetHeight(22)
  local bg = header:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.35)
  local buttons = {}
  local function button(text, sortA, sortB, justify)
    local b = CreateFrame("Button", nil, header)
    b:SetHeight(22)
    local fs = Skin.font(b, "OVERLAY", "GameFontNormalSmall", justify)
    fs:SetAllPoints()
    b.fs, b.text, b.sortA, b.sortB = fs, text, sortA, sortB
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.06)
    b:SetScript("OnClick", function(self)
      onSort((view.state.sort == self.sortA) and self.sortB or self.sortA)
    end)
    buttons[#buttons + 1] = b
    return b
  end
  local hAge = button(L.COL_AGE, "newest", "oldest", "RIGHT")
  hAge:SetPoint("RIGHT", -24, 0)
  hAge:SetWidth(COL_AGE)
  local hSeller = button(L.COL_SELLER, "seller", plain and "seller" or "rating", "LEFT")
  hSeller:SetPoint("RIGHT", hAge, "LEFT", -6, 0)
  hSeller:SetWidth(COL_SELLER)
  local hPrice = button(L.COL_PRICE, "price_low", "price_high", "RIGHT")
  hPrice:SetPoint("RIGHT", hSeller, "LEFT", -10, 0)
  hPrice:SetWidth(COL_PRICE)
  local hItem = button(L.COL_ITEM, "name", plain and "name" or "relevance", "LEFT")
  hItem:SetPoint("LEFT", 42, 0)
  hItem:SetPoint("RIGHT", hPrice, "LEFT", -8, 0)
  function header:Update()
    for _, h in ipairs(buttons) do
      local arrow = ""
      local words = { rating = L.SORT_RATING, relevance = L.SORT_RELEVANCE }
      if view.state.sort == h.sortA then arrow = " |cffffd100v|r"
      elseif view.state.sort == h.sortB then
        arrow = words[h.sortB] and (" |cffffd100(" .. words[h.sortB] .. ")|r") or " |cffffd100^|r"
      end
      h.fs:SetText(h.text .. arrow)
    end
  end
  return header
end

-- ---------------------------------------------------------------------------------------------------
-- The view
-- ---------------------------------------------------------------------------------------------------
function Browse.create(parent)
  local view = CreateFrame("Frame", nil, parent)
  view:SetAllPoints()
  view:Hide()
  view.tab = "browse"
  view.state = { search = "", type = 1, category = 1, price = 1, age = 1, show = 1,
    sort = (Store.SORTS[DB.config().ui.sort] or DB.config().ui.sort == "rating"
      or DB.config().ui.sort == "relevance") and DB.config().ui.sort or "newest" }
  view.results = {}
  local DETAIL_WIDTH = ns.ListingDetails.WIDTH

  -- filter bar ------------------------------------------------------------------------------------
  local search = Skin.create("EditBox", nil, view, "SearchBoxTemplate", "InputBoxTemplate")
  search:SetSize(210, 22)
  search:SetPoint("TOPLEFT", 8, 0)
  search:SetAutoFocus(false)
  search:SetMaxLetters(60)
  if search.Instructions then
    search.Instructions:SetText(L.SEARCH)
  else                                          -- the plain input box does not do this by itself
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  end
  search:HookScript("OnTextChanged", function(self)
    local text = U.str(self:GetText()) or ""
    if text ~= view.state.search then
      view.state.search = text
      view.dirty = true
    end
  end)
  view.search = search

  local function option(listFn, key)
    return function() return listFn()[view.state[key]] or listFn()[1] end
  end
  local typeList = function() return view.tab == "services" and SERVICE_TYPE_OPTIONS or TYPE_OPTIONS end
  local categoryList = function() return categoryOptions(view.tab) end
  local priceList = function() return PRICE_OPTIONS end
  local ageList = function() return AGE_OPTIONS end
  local showList = function() return SHOW_OPTIONS end
  view.picked = { type = option(typeList, "type"), category = option(categoryList, "category"),
    price = option(priceList, "price"), age = option(ageList, "age"), show = option(showList, "show") }
  local function setter(key)
    return function(i)
      view.state[key] = i
      view:Refresh()
    end
  end
  local function getter(key) return function() return view.state[key] end end

  view.typeDrop = Skin.dropdown(view, 140, L.FILTER_TYPE, typeList, getter("type"), setter("type"), optionLabel)
  view.typeDrop:SetPoint("LEFT", search, "RIGHT", 8, 0)
  view.categoryDrop = Skin.dropdown(view, 140, L.FILTER_CATEGORY, categoryList, getter("category"),
    setter("category"), optionLabel)
  view.priceDrop = Skin.dropdown(view, 120, L.FILTER_PRICE, priceList, getter("price"), setter("price"), optionLabel)
  view.ageDrop = Skin.dropdown(view, 120, L.FILTER_AGE, ageList, getter("age"), setter("age"), optionLabel)
  view.showDrop = Skin.dropdown(view, 120, L.FILTER_SHOW, showList, getter("show"), setter("show"), optionLabel)
  view.priceDrop:SetPoint("LEFT", view.categoryDrop, "RIGHT", 6, 0)
  view.ageDrop:SetPoint("LEFT", view.priceDrop, "RIGHT", 6, 0)
  view.showDrop:SetPoint("LEFT", view.ageDrop, "RIGHT", 6, 0)

  local reset = Skin.button(view, L.RESET_FILTERS, 60, function() view:Reset() end)
  reset:SetPoint("LEFT", view.showDrop, "RIGHT", 6, 0)

  -- details ---------------------------------------------------------------------------------------
  local details = ns.ListingDetails.create(view, view)
  details:SetPoint("TOPRIGHT", 0, -34)
  details:SetPoint("BOTTOMRIGHT", 0, 0)
  details:SetWidth(DETAIL_WIDTH)
  view.details = details

  -- a line that says the list is narrowed to one watch or one player, with a way out
  local chip = CreateFrame("Button", nil, view)
  chip:SetHeight(18)
  chip:SetPoint("BOTTOMLEFT", 150, 2)
  chip:SetPoint("RIGHT", details, "LEFT", -24, 0)
  local chipText = Skin.font(chip, "OVERLAY", "GameFontNormalSmall", "LEFT")
  chipText:SetAllPoints()
  chip:SetScript("OnClick", function()
    view.watch, view.seller = nil, nil
    view:Refresh()
  end)
  chip:Hide()

  local header = Browse.header(view, view, function(key)
    view.state.sort = key
    DB.config().ui.sort = key
    view:Refresh()
  end)
  header:SetPoint("TOPLEFT", 0, -34)
  header:SetPoint("RIGHT", details, "LEFT", -6, 0)

  view.showType = true
  local list = ns.ListWidget.create(view, Skin.ROW_HEIGHT, function(row, l) Browse.fillRow(row, l, view) end)
  list.frame:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -2)
  list.frame:SetPoint("BOTTOMRIGHT", details, "BOTTOMLEFT", -6, 22)
  view.list = list

  local empty = Skin.font(view, "OVERLAY", "GameFontDisable", "CENTER")
  empty:SetPoint("TOP", header, "BOTTOM", 0, -60)
  empty:SetWidth(360)
  if empty.SetWordWrap then empty:SetWordWrap(true) end

  local count = Skin.font(view, "OVERLAY", "GameFontDisableSmall", "LEFT")
  count:SetPoint("BOTTOMLEFT", 8, 4)

  -- behaviour -------------------------------------------------------------------------------------
  function view:RebuildDropdowns()
    for _, dd in ipairs({ self.typeDrop, self.categoryDrop, self.priceDrop, self.ageDrop, self.showDrop }) do
      if dd.Rebuild then dd:Rebuild() end
    end
  end

  function view:Reset()
    self.state.search, self.state.type, self.state.category = "", 1, 1
    self.state.price, self.state.age, self.state.show = 1, 1, 1
    self.watch, self.seller = nil, nil
    search:SetText("")
    self:RebuildDropdowns()
    self:Refresh()
  end

  function view:Layout()
    local showType = self.tab == "browse" or self.tab == "services"
    self.showType = showType
    self.typeDrop:SetShown(showType)
    self.categoryDrop:ClearAllPoints()
    if showType then
      self.categoryDrop:SetPoint("LEFT", self.typeDrop, "RIGHT", 6, 0)
    else
      self.categoryDrop:SetPoint("LEFT", self.search, "RIGHT", 8, 0)
    end
    -- narrow windows: the search box gives way first
    local free = self:GetWidth() - (showType and 146 or 0) - 146 - 126 - 126 - 126 - 66 - 24
    self.search:SetWidth(math.max(110, math.min(230, free)))
  end

  function view:SetTab(tab)
    if self.tab ~= tab then
      self.tab = tab
      self.state.type, self.state.category = 1, 1
      self.selectedId = nil
      self.watch, self.seller = nil, nil
    end
    self:Layout()
    self:RebuildDropdowns()
    self:Refresh()
  end

  -- Narrows the list to what one watch matches, or to one player's listings.
  function view:ShowWatch(w)
    self.watch, self.seller = w, nil
    self:Refresh()
  end
  function view:ShowSeller(name)
    self.seller, self.watch = name, nil
    self:Refresh()
  end

  function view:Filter()
    local config = DB.config()
    local f = { search = self.state.search, hideOwn = not config.showOwn,
      faction = ns.Identity.faction(), ruleset = ns.Identity.ruleset() }
    if f.ruleset == "unknown" then f.ruleset = nil end
    if not config.showUnsure then f.minConfidence = C.UNSURE_BELOW end
    local types = TAB_TYPES[self.tab]
    local picked = self.picked.type()
    if picked and picked.value and (self.tab == "browse" or self.tab == "services") then
      types = { [picked.value] = true }
    end
    f.types = types
    local cat = self.picked.category()
    f.category, f.itemClass, f.profession = cat.category, cat.itemClass, cat.profession
    local price = self.picked.price()
    f.hasPrice, f.priceMax, f.priceMin = price.hasPrice, price.under, price.over
    f.maxAge = self.picked.age().maxAge
    f.rate = function(name)
      local p = Reviews.get(name)
      return p and p.stars or nil
    end
    local show = self.picked.show()
    f.origin = show.origin
    if show.sure then f.hasPrice, f.minConfidence = true, 0.85 end
    local watched = self.watch and Watch.filter(self.watch).predicate or nil
    if show.favorites or show.minStars then
      local inner = watched
      watched = function(l)
        local p = Reviews.get(l.seller_character_name)
        if show.favorites and not (p and p.favorite) then return false end
        if show.minStars and not (p and p.stars and p.stars >= show.minStars) then return false end
        return inner == nil or inner(l)
      end
    end
    if self.seller then
      f.sellerName = M.nameKey(self.seller)       -- asked for by name: shown even if hidden
      f.predicate = watched
    else
      f.predicate = function(l)
        if Reviews.isIgnored(l.seller_character_name) then return false end
        return watched == nil or watched(l)
      end
    end
    return f
  end

  function view:Render()
    self.now = U.now()
    local n = #self.results
    list:SetRows(self.results)
    local countText = n == 1 and L.RESULT_COUNT_ONE or L.RESULT_COUNT:format(n)
    if ns.Events.readingPaused() then countText = countText .. "   |cffff8040" .. L.PAUSED_LOCKDOWN .. "|r" end
    count:SetText(countText)
    if self.watch then
      chipText:SetText(L.CHIP_WATCH:format(Watch.describe(self.watch, Money.plain, L)))
      chip:Show()
    elseif self.seller then
      chipText:SetText(L.CHIP_SELLER:format(self.seller))
      chip:Show()
    else
      chip:Hide()
    end
    if n == 0 then
      local filtered = self.state.search ~= "" or self.state.type > 1 or self.state.category > 1
        or self.state.price > 1 or self.state.age > 1 or self.state.show > 1 or self.watch or self.seller
      if filtered or Store.liveCount(self.now) > 0 then
        empty:SetText(L.EMPTY_FILTER)
      else
        empty:SetText(L.EMPTY_LIST .. "\n\n" .. L.EMPTY_HINT)
      end
      empty:Show()
    else
      empty:Hide()
    end
    header:Update()
  end

  function view:Refresh()
    self.dirty = false
    self.sinceAge = 0
    self.results = Store.query(self:Filter(), self.state.sort, U.now())
    -- keep the selection only while that listing is still in the list
    if self.selectedId then
      local still = false
      for _, l in ipairs(self.results) do
        if l.listing_id == self.selectedId then still = true break end
      end
      if not still then self.selectedId = nil end
    end
    self:Render()
    self.details:SetListing(self.selectedId and Store.get(self.selectedId) or nil)
  end

  function view:Select(id)
    self.selectedId = id
    self:Render()
    self.details:SetListing(Store.get(id))
  end

  view.sinceRefresh, view.sinceAge = 0, 0
  view:SetScript("OnUpdate", function(self, elapsed)
    self.sinceRefresh = self.sinceRefresh + elapsed
    self.sinceAge = self.sinceAge + elapsed
    if self.sinceRefresh < REFRESH_SECONDS then return end
    self.sinceRefresh = 0
    if self.dirty or self.sinceAge >= AGE_SECONDS then U.guard("refresh", self.Refresh, self) end
  end)
  for _, message in ipairs({ "LISTINGS_CHANGED", "SETTINGS_CHANGED", "REVIEWS_CHANGED" }) do
    ns.Bus.on(message, function() view.dirty = true end)
  end
  return view
end
