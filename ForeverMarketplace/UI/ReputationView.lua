-- Forever Marketplace - the player's own notes about other players, and their own trade history.
-- Everything here is personal and stays on this computer. It is never shown as a community rating.
local _, ns = ...
local U = ns.U
local L = ns.L
local Skin = ns.Skin
local Reviews = ns.Reviews
local TradeLog = ns.TradeLog
local Money = ns.Money

local View = {}
ns.ReputationView = View

local ROW = 30
local LEFT = 470

function View.create(parent)
  local view = CreateFrame("Frame", nil, parent)
  view:SetAllPoints()
  view:Hide()

  -- players -----------------------------------------------------------------------------------------
  local title = Skin.font(view, "OVERLAY", "GameFontNormalLarge", "LEFT")
  title:SetPoint("TOPLEFT", 12, -4)
  title:SetText(L.REP_PLAYERS)
  local sub = Skin.font(view, "OVERLAY", "GameFontDisableSmall", "LEFT")
  sub:SetPoint("TOPLEFT", 12, -26)
  sub:SetWidth(LEFT - 20)
  sub:SetText(L.REP_PRIVATE)

  -- the editor for the selected player
  local editor = CreateFrame("Frame", nil, view)
  editor:SetPoint("BOTTOMLEFT", 8, 4)
  editor:SetSize(LEFT - 8, 78)
  local editorBg = editor:CreateTexture(nil, "BACKGROUND")
  editorBg:SetAllPoints()
  editorBg:SetColorTexture(0, 0, 0, 0.3)
  local editName = Skin.font(editor, "OVERLAY", "GameFontNormal", "LEFT")
  editName:SetPoint("TOPLEFT", 8, -8)
  local stars = Skin.stars(editor, function(value)
    if not view.selected then return end
    Reviews.setStars(view.selected, value, U.now())
    view:Refresh()
    ns.Bus.fire("REVIEWS_CHANGED")
  end)
  stars:SetPoint("TOPLEFT", 8, -28)
  local favorite = Skin.checkbox(editor, L.FAVORITE,
    function() return view.selected and Reviews.isFavorite(view.selected) end,
    function()
      if not view.selected then return end
      Reviews.toggleFavorite(view.selected, U.now())
      view:Refresh()
      ns.Bus.fire("REVIEWS_CHANGED")
    end)
  favorite:SetPoint("LEFT", stars, "RIGHT", 14, 0)
  local hidden = Skin.checkbox(editor, L.REP_HIDDEN,
    function() return view.selected and Reviews.isIgnored(view.selected) end,
    function(v)
      if not view.selected then return end
      Reviews.setIgnored(view.selected, v, U.now())
      view:Refresh()
      ns.Bus.fire("REVIEWS_CHANGED")
    end)
  hidden:SetPoint("LEFT", favorite, "RIGHT", 90, 0)
  local note = Skin.editBox(editor, LEFT - 130, 200)
  note:SetPoint("BOTTOMLEFT", 12, 6)
  local saveNote = Skin.button(editor, L.REP_SAVE_NOTE, 96, function()
    if not view.selected then return end
    Reviews.setNote(view.selected, U.str(note:GetText()), U.now())
    note:ClearFocus()
    view:Refresh()
    ns.Bus.fire("REVIEWS_CHANGED")
  end)
  saveNote:SetPoint("LEFT", note, "RIGHT", 8, 0)
  local listings = Skin.button(editor, L.BTN_SELLER, 110, function()
    if view.selected then ns.Bus.fire("SHOW_SELLER", view.selected) end
  end)
  listings:SetPoint("TOPRIGHT", -6, -6)

  local function fillPlayer(row, p)
    if not row.built then
      row.built = true
      row:SetHeight(ROW)
      row:RegisterForClicks("LeftButtonUp")
      local stripe = row:CreateTexture(nil, "BACKGROUND")
      stripe:SetAllPoints()
      stripe:SetColorTexture(1, 1, 1, 0.03)
      row.sel = row:CreateTexture(nil, "BORDER")
      row.sel:SetAllPoints()
      row.sel:SetColorTexture(1, 0.82, 0, 0.16)
      local hl = row:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints()
      hl:SetColorTexture(1, 1, 1, 0.08)
      row.name = Skin.font(row, "OVERLAY", "GameFontHighlight", "LEFT")
      row.name:SetPoint("LEFT", 8, 0)
      row.name:SetWidth(170)
      row.stars = Skin.font(row, "OVERLAY", "GameFontHighlightSmall", "LEFT")
      row.stars:SetPoint("LEFT", row.name, "RIGHT", 6, 0)
      row.stars:SetWidth(70)
      row.note = Skin.font(row, "OVERLAY", "GameFontDisableSmall", "LEFT")
      row.note:SetPoint("LEFT", row.stars, "RIGHT", 6, 0)
      row.note:SetPoint("RIGHT", -6, 0)
      row:SetScript("OnClick", function(self)
        view.selected = self.player and self.player.name or nil
        view:Refresh()
      end)
    end
    row.player = p
    row.name:SetText(p.name)
    if p.favorite then row.name:SetTextColor(1, 0.82, 0) else row.name:SetTextColor(1, 1, 1) end
    row.stars:SetText(Reviews.starText(p.stars))
    local parts = {}
    if p.ignored then parts[#parts + 1] = "|cffff8040" .. L.REP_HIDDEN_TAG .. "|r" end
    if p.trades then parts[#parts + 1] = L.REP_TRADES:format(p.trades) end
    if p.note then parts[#parts + 1] = p.note end
    row.note:SetText(table.concat(parts, "  "))
    row.sel:SetShown(view.selected ~= nil and ns.ListingModel.nameKey(view.selected) == ns.ListingModel.nameKey(p.name))
  end
  local players = ns.ListWidget.create(view, ROW, fillPlayer)
  players.frame:SetPoint("TOPLEFT", 8, -46)
  players.frame:SetPoint("BOTTOMLEFT", 8, 88)
  players.frame:SetWidth(LEFT - 8)

  local emptyPlayers = Skin.font(view, "OVERLAY", "GameFontDisable", "CENTER")
  emptyPlayers:SetPoint("TOP", players.frame, "TOP", 0, -50)
  emptyPlayers:SetWidth(LEFT - 60)
  if emptyPlayers.SetWordWrap then emptyPlayers:SetWordWrap(true) end
  emptyPlayers:SetText(L.REP_EMPTY)

  -- trade history -----------------------------------------------------------------------------------
  local tradesTitle = Skin.font(view, "OVERLAY", "GameFontNormalLarge", "LEFT")
  tradesTitle:SetPoint("TOPLEFT", LEFT + 16, -4)
  tradesTitle:SetText(L.REP_HISTORY)
  local tradesSub = Skin.font(view, "OVERLAY", "GameFontDisableSmall", "LEFT")
  tradesSub:SetPoint("TOPLEFT", LEFT + 16, -26)
  tradesSub:SetText(L.REP_HISTORY_SUB)

  local function fillTrade(row, t)
    if not row.built then
      row.built = true
      row:SetHeight(40)
      row:RegisterForClicks("LeftButtonUp")
      local stripe = row:CreateTexture(nil, "BACKGROUND")
      stripe:SetAllPoints()
      stripe:SetColorTexture(1, 1, 1, 0.03)
      local hl = row:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints()
      hl:SetColorTexture(1, 1, 1, 0.08)
      row.head = Skin.font(row, "OVERLAY", "GameFontHighlight", "LEFT")
      row.head:SetPoint("TOPLEFT", 8, -4)
      row.head:SetPoint("RIGHT", -6, 0)
      row.body = Skin.font(row, "OVERLAY", "GameFontDisableSmall", "LEFT")
      row.body:SetPoint("BOTTOMLEFT", 8, 5)
      row.body:SetPoint("RIGHT", -6, 0)
      row:SetScript("OnClick", function(self)
        view.selected = self.trade and self.trade.partner or nil
        view:Refresh()
      end)
    end
    row.trade = t
    row.head:SetText(L.REP_TRADE_HEAD:format(t.partner, Skin.age(U.now() - (t.t or 0))))
    row.body:SetText(TradeLog.describe(t, Money.plain, L))
  end
  local trades = ns.ListWidget.create(view, 40, fillTrade)
  trades.frame:SetPoint("TOPLEFT", LEFT + 12, -46)
  trades.frame:SetPoint("BOTTOMRIGHT", -4, 4)

  local emptyTrades = Skin.font(view, "OVERLAY", "GameFontDisable", "CENTER")
  emptyTrades:SetPoint("TOP", trades.frame, "TOP", 0, -50)
  emptyTrades:SetWidth(320)
  if emptyTrades.SetWordWrap then emptyTrades:SetWordWrap(true) end
  emptyTrades:SetText(L.REP_HISTORY_EMPTY)

  function view:Refresh()
    local list = Reviews.list()
    players:SetRows(list)
    emptyPlayers:SetShown(#list == 0)
    local history = {}
    local all = TradeLog.all()
    for i = #all, 1, -1 do history[#history + 1] = all[i] end        -- newest first
    trades:SetRows(history)
    emptyTrades:SetShown(#history == 0)
    if self.selected then
      local p = Reviews.get(self.selected)
      local live = #ns.ListingStore.query({ sellerName = ns.ListingModel.nameKey(self.selected) }, "newest", U.now())
      editName:SetText(self.selected .. "  |cffbfbfbf" .. L.REP_PROFILE:format(live, p and p.trades or 0) .. "|r")
      stars:Set(p and p.stars or nil)
      if not note:HasFocus() then note:SetText(p and p.note or "") end
      favorite:Refresh()
      hidden:Refresh()
      editor:Show()
    else
      editor:Hide()
    end
  end

  -- Opens the view on one player (after a trade, or from a listing).
  function view:ShowPlayer(name)
    self.selected = name
    self:Refresh()
  end

  for _, message in ipairs({ "REVIEWS_CHANGED", "TRADE_RECORDED" }) do
    ns.Bus.on(message, function() if view:IsShown() then U.guard("reputation", view.Refresh, view) end end)
  end
  return view
end
