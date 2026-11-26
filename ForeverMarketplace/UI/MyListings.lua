-- Forever Marketplace - the player's own listings: the ones found in chat and the ones written here.
local _, ns = ...
local C = ns.C
local U = ns.U
local L = ns.L
local Skin = ns.Skin
local Store = ns.ListingStore
local Life = ns.ListingLifecycle
local S = C.STATUS

local Mine = {}
ns.MyListings = Mine

-- The groups of the view, in the order of the buttons.
local GROUPS = {
  { key = "active", label = "MY_ACTIVE" },
  { key = "pending", label = "MY_PENDING" },
  { key = "reserved", label = "MY_RESERVED" },
  { key = "paused", label = "MY_PAUSED" },
  { key = "sold", label = "MY_SOLD" },
  { key = "expired", label = "MY_EXPIRED" },
  { key = "archive", label = "MY_ARCHIVE" },
}

-- Which group an own listing belongs to.
--   pending: found in chat and still live, but not yet confirmed by the player
--   archive: cancelled, or sold more than a day ago
function Mine.groupOf(l, now)
  if l.status == S.RESERVED then return "reserved" end
  if l.status == S.PAUSED then return "paused" end
  if l.status == S.CANCELLED then return "archive" end
  if l.status == S.SOLD then
    return (now - (l.updated_at or 0) > 24 * 60 * 60) and "archive" or "sold"
  end
  if l.status == S.EXPIRED or not Life.isLive(l, now) then return "expired" end
  if not l.owner_confirmed then return "pending" end
  return "active"
end

function Mine.create(parent)
  local view = CreateFrame("Frame", nil, parent)
  view:SetAllPoints()
  view:Hide()
  view.group = "active"
  view.state = { sort = "newest" }
  view.showType, view.showStatus = true, true
  local DETAIL_WIDTH = ns.ListingDetails.WIDTH

  local create = Skin.button(view, L.MY_CREATE, 130, function()
    ns.EditListing.open(nil, function()
      view.group = "active"
      ns.Bus.fire("LISTINGS_CHANGED")
      view:Refresh()
    end)
  end)
  create:SetPoint("TOPLEFT", 4, 0)

  local groupButtons = {}
  local previous = create
  for i, g in ipairs(GROUPS) do
    local b = Skin.button(view, L[g.label], 84, function()
      view.group = g.key
      view.selectedId = nil
      view:Refresh()
    end)
    b:SetPoint("LEFT", previous, "RIGHT", i == 1 and 14 or 3, 0)
    b.key, b.label = g.key, L[g.label]
    groupButtons[i] = b
    previous = b
  end

  local details = ns.ListingDetails.create(view, view)
  details:SetPoint("TOPRIGHT", 0, -34)
  details:SetPoint("BOTTOMRIGHT", 0, 0)
  details:SetWidth(DETAIL_WIDTH)

  local header = ns.BrowseView.header(view, view, function(key)
    view.state.sort = key
    view:Refresh()
  end, true)
  header:SetPoint("TOPLEFT", 0, -34)
  header:SetPoint("RIGHT", details, "LEFT", -6, 0)

  local list = ns.ListWidget.create(view, Skin.ROW_HEIGHT, function(row, l) ns.BrowseView.fillRow(row, l, view) end)
  list.frame:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -2)
  list.frame:SetPoint("BOTTOMRIGHT", details, "BOTTOMLEFT", -6, 22)

  local empty = Skin.font(view, "OVERLAY", "GameFontDisable", "CENTER")
  empty:SetPoint("TOP", header, "BOTTOM", 0, -60)
  empty:SetWidth(380)
  if empty.SetWordWrap then empty:SetWordWrap(true) end

  local hint = Skin.font(view, "OVERLAY", "GameFontDisableSmall", "LEFT")
  hint:SetPoint("BOTTOMLEFT", 8, 4)
  hint:SetPoint("RIGHT", details, "LEFT", -10, 0)

  function view:Refresh()
    self.now = U.now()
    local counts, rows = {}, {}
    for _, l in ipairs(Store.own()) do
      local g = Mine.groupOf(l, self.now)
      counts[g] = (counts[g] or 0) + 1
      if g == self.group then rows[#rows + 1] = l end
    end
    table.sort(rows, Store.SORTS[self.state.sort] or Store.SORTS.newest)   -- rating/relevance: newest
    self.results = rows
    for _, b in ipairs(groupButtons) do
      local n = counts[b.key] or 0
      b:SetText(n > 0 and (b.label .. " " .. n) or b.label)
      if b.key == self.group then b:LockHighlight() else b:UnlockHighlight() end
    end
    if self.selectedId then
      local still = false
      for _, l in ipairs(rows) do
        if l.listing_id == self.selectedId then still = true break end
      end
      if not still then self.selectedId = nil end
    end
    list:SetRows(rows)
    header:Update()
    if #rows == 0 then
      empty:SetText(self.group == "active" and L.MY_EMPTY_ACTIVE or L.MY_EMPTY)
      empty:Show()
    else
      empty:Hide()
    end
    hint:SetText(self.group == "pending" and L.MY_PENDING_HINT or L.MY_HINT)
    details:SetListing(self.selectedId and Store.get(self.selectedId) or nil)
  end

  function view:Select(id)
    self.selectedId = id
    self:Refresh()
  end

  ns.Bus.on("LISTINGS_CHANGED", function() if view:IsShown() then U.guard("mine", view.Refresh, view) end end)
  return view
end
