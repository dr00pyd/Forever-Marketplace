-- Forever Marketplace - the watchlist: what the player wants to be told about.
local _, ns = ...
local C = ns.C
local U = ns.U
local L = ns.L
local Skin = ns.Skin
local Store = ns.ListingStore
local Watch = ns.Watchlist
local Money = ns.Money

local View = {}
ns.WatchlistView = View

local KINDS = {
  { value = "item", label = "WATCH_KIND_ITEM_OPT" }, { value = "profession", label = "WATCH_KIND_PROFESSION_OPT" },
  { value = "seller", label = "WATCH_KIND_SELLER_OPT" },
}
local SIDES = {
  { value = "ANY", label = "WATCH_SIDE_ANY" }, { value = "SELL", label = "WATCH_SIDE_SELL" },
  { value = "BUY", label = "WATCH_SIDE_BUY" },
}
local ROW = 30

function View.create(parent)
  local view = CreateFrame("Frame", nil, parent)
  view:SetAllPoints()
  view:Hide()
  local state = { kind = 1, side = 2 }

  -- the form ----------------------------------------------------------------------------------------
  local title = Skin.font(view, "OVERLAY", "GameFontNormalLarge", "LEFT")
  title:SetPoint("TOPLEFT", 12, -4)
  title:SetText(L.WATCH_ADD_TITLE)

  local kindDrop = Skin.dropdown(view, 130, nil, function() return KINDS end,
    function() return state.kind end, function(i) state.kind = i; view:Layout() end,
    function(o) return L[o.label] end)
  kindDrop:SetPoint("TOPLEFT", 12, -30)
  local text = Skin.editBox(view, 220, 60)
  text:SetPoint("LEFT", kindDrop, "RIGHT", 12, 0)
  local sideDrop = Skin.dropdown(view, 130, nil, function() return SIDES end,
    function() return state.side end, function(i) state.side = i end,
    function(o) return L[o.label] end)
  sideDrop:SetPoint("LEFT", text, "RIGHT", 10, 0)
  local maxLabel = Skin.font(view, "OVERLAY", "GameFontHighlightSmall", "LEFT")
  maxLabel:SetPoint("LEFT", sideDrop, "RIGHT", 10, 0)
  maxLabel:SetText(L.WATCH_MAX)
  local gold = Skin.editBox(view, 54, 6, true)
  gold:SetPoint("LEFT", maxLabel, "RIGHT", 8, 0)
  local goldIcon = view:CreateTexture(nil, "ARTWORK")
  goldIcon:SetSize(14, 14)
  goldIcon:SetPoint("LEFT", gold, "RIGHT", 3, 0)
  goldIcon:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
  local silver = Skin.editBox(view, 34, 2, true)
  silver:SetPoint("LEFT", goldIcon, "RIGHT", 6, 0)
  local silverIcon = view:CreateTexture(nil, "ARTWORK")
  silverIcon:SetSize(14, 14)
  silverIcon:SetPoint("LEFT", silver, "RIGHT", 3, 0)
  silverIcon:SetTexture("Interface\\MoneyFrame\\UI-SilverIcon")

  local status = Skin.font(view, "OVERLAY", "GameFontHighlightSmall", "LEFT")
  status:SetPoint("TOPLEFT", 12, -62)
  status:SetWidth(700)
  status:SetTextColor(0.75, 0.75, 0.75)

  local function addWatch()
    local kind = KINDS[state.kind].value
    local typed = U.str(text:GetText())
    local spec = { kind = kind, text = typed, name = typed, types = SIDES[state.side].value }
    if kind == "item" and typed then
      local id, shown = ns.ItemParser.resolve(typed)       -- an exact item name is watched by its id
      spec.item_id, spec.name, spec.text = id, shown, shown
    end
    local g, s = tonumber(U.str(gold:GetText()) or ""), tonumber(U.str(silver:GetText()) or "")
    if g or s then spec.max_price = (g or 0) * C.COPPER_PER_GOLD + (s or 0) * C.COPPER_PER_SILVER end
    local w, reason = Watch.add(spec, U.now())
    if w then
      text:SetText("")
      gold:SetText("")
      silver:SetText("")
      status:SetText(L.WATCH_ADDED:format(Watch.describe(w, Money.plain, L)))
    else
      status:SetText(L["WATCH_FAIL_" .. tostring(reason)])
    end
    view:Refresh()
    ns.Bus.fire("WATCHES_CHANGED")
  end
  local add = Skin.button(view, L.WATCH_ADD, 90, addWatch)
  add:SetPoint("LEFT", silverIcon, "RIGHT", 12, 0)
  text:SetScript("OnEnterPressed", function(self) self:ClearFocus(); U.guard("watch", addWatch) end)

  function view:Layout()
    local kind = KINDS[state.kind].value
    local priced = kind ~= "seller"
    for _, w in ipairs({ maxLabel, gold, goldIcon, silver, silverIcon }) do w:SetShown(priced) end
    sideDrop:SetShown(kind ~= "seller")
  end

  -- the list ----------------------------------------------------------------------------------------
  local header = Skin.font(view, "OVERLAY", "GameFontNormalLarge", "LEFT")
  header:SetPoint("TOPLEFT", 12, -90)
  header:SetText(L.WATCH_LIST_TITLE)

  local function fill(row, w)
    if not row.built then
      row.built = true
      row:SetHeight(ROW)
      local stripe = row:CreateTexture(nil, "BACKGROUND")
      stripe:SetAllPoints()
      stripe:SetColorTexture(1, 1, 1, 0.03)
      row.text = Skin.font(row, "OVERLAY", "GameFontHighlight", "LEFT")
      row.text:SetPoint("LEFT", 34, 0)
      row.text:SetWidth(430)
      row.info = Skin.font(row, "OVERLAY", "GameFontDisableSmall", "LEFT")
      row.info:SetPoint("LEFT", row.text, "RIGHT", 10, 0)
      row.info:SetWidth(190)
      row.enabled = Skin.checkbox(row, "", function() return row.watch and row.watch.enabled end,
        function(v) if row.watch then row.watch.enabled = v end end)
      row.enabled:SetPoint("LEFT", 4, 0)
      row.remove = Skin.button(row, L.WATCH_REMOVE, 80, function()
        if row.watch then Watch.remove(row.watch.id) end
        view:Refresh()
        ns.Bus.fire("WATCHES_CHANGED")
      end)
      row.remove:SetPoint("RIGHT", -6, 0)
      row.show = Skin.button(row, L.WATCH_SHOW, 110, function()
        if row.watch then ns.Bus.fire("SHOW_WATCH", row.watch) end
      end)
      row.show:SetPoint("RIGHT", row.remove, "LEFT", -6, 0)
    end
    row.watch = w
    row.text:SetText(Watch.describe(w, Money.plain, L))
    local now = U.now()
    local live = #Store.query(Watch.filter(w), "newest", now)
    row.info:SetText(L.WATCH_ROW_INFO:format(live, w.hits or 0))
    row.enabled:Refresh()
    row.show:SetEnabled(live > 0)
  end
  local list = ns.ListWidget.create(view, ROW, fill)
  list.frame:SetPoint("TOPLEFT", 8, -114)
  list.frame:SetPoint("BOTTOMRIGHT", -8, 26)

  local empty = Skin.font(view, "OVERLAY", "GameFontDisable", "CENTER")
  empty:SetPoint("TOP", 0, -170)
  empty:SetWidth(460)
  if empty.SetWordWrap then empty:SetWordWrap(true) end
  empty:SetText(L.WATCH_EMPTY)

  local note = Skin.font(view, "OVERLAY", "GameFontDisableSmall", "LEFT")
  note:SetPoint("BOTTOMLEFT", 12, 4)
  note:SetText(L.WATCH_NOTE)

  function view:Refresh()
    Watch.unseen = 0
    local rows = {}
    for _, w in ipairs(Watch.all()) do rows[#rows + 1] = w end
    list:SetRows(rows)
    empty:SetShown(#rows == 0)
    self:Layout()
    ns.Bus.fire("WATCH_SEEN")
  end

  ns.Bus.on("LISTINGS_CHANGED", function() if view:IsShown() then view.dirty = true end end)
  view.since = 0
  view:SetScript("OnUpdate", function(self, elapsed)
    self.since = self.since + elapsed
    if self.since < 2 then return end
    self.since = 0
    if self.dirty then
      self.dirty = false
      U.guard("watchlist", self.Refresh, self)
    end
  end)
  return view
end
