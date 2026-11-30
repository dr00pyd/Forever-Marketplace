-- Forever Marketplace - the Groups tab: who is looking for a group, and which groups are looking for players.
-- Read from the same chat channels as the board. Right-click a row, or its button, to whisper the player.
local _, ns = ...
local U = ns.U
local L = ns.L
local N = ns.Normalizer
local Skin = ns.Skin
local Store = ns.GroupStore
local Parser = ns.GroupParser

local Groups = {}
ns.GroupsView = Groups

local ROW = 38
local TAG = { LFM = "|cff4dd959LFM|r", LFG = "|cff59a6ffLFG|r" }
local ROLE_LABEL = { tank = "ROLE_TANK", healer = "ROLE_HEALER", dps = "ROLE_DPS" }

local KINDS = { { label = "ALL" }, { label = "GROUPS_KIND_LFM", value = Parser.LFM },
  { label = "GROUPS_KIND_LFG", value = Parser.LFG } }
local CATEGORIES = { { label = "ALL" }, { label = "GROUPS_CAT_DUNGEON", value = "dungeon" },
  { label = "GROUPS_CAT_RAID", value = "raid" }, { label = "GROUPS_CAT_QUEST", value = "quest" },
  { label = "GROUPS_CAT_PVP", value = "pvp" }, { label = "GROUPS_CAT_OTHER", value = "other" } }
local ROLES = { { label = "ANY" }, { label = "ROLE_TANK", value = "tank" }, { label = "ROLE_HEALER", value = "healer" },
  { label = "ROLE_DPS", value = "dps" } }

-- The text suggested for a whisper. It is written to another player, so it is English whatever the
-- addon's language. The player can change it before sending.
function Groups.whisperText(row)
  if row.kind == Parser.LFM then
    return row.title and L.WHISPER_TEMPLATE_GROUP_LFM:format(row.title) or L.WHISPER_TEMPLATE_GROUP_LFM_PLAIN
  end
  return row.title and L.WHISPER_TEMPLATE_GROUP_LFG:format(row.title) or L.WHISPER_TEMPLATE_GROUP_LFG_PLAIN
end

-- "Tank, Healer - 1 more - 4/5": the roles named, and how many are wanted or there, when the line says so.
function Groups.rolesText(row)
  local parts, roles = {}, {}
  for _, role in ipairs(Parser.ROLES) do
    if row.roles[role] then roles[#roles + 1] = L[ROLE_LABEL[role]] end
  end
  if #roles > 0 then parts[#parts + 1] = table.concat(roles, ", ") end
  if row.need then parts[#parts + 1] = L.GROUPS_NEED:format(row.need) end
  if row.have then parts[#parts + 1] = L.GROUPS_SIZE:format(row.have, row.size) end
  return table.concat(parts, " - ")
end

function Groups.create(parent)
  local view = CreateFrame("Frame", nil, parent)
  view:SetAllPoints()
  view:Hide()
  local state = { kind = 1, category = 1, role = 1, text = "" }

  local function whisper(row)
    if not row or row.own then return end
    ns.ListingDetails.openWhisperTo(row.name, row.guid, Groups.whisperText(row))
  end

  -- filters -------------------------------------------------------------------------------------------
  local search = Skin.editBox(view, 230, 40)
  search:SetPoint("TOPLEFT", 14, -6)
  local hint = Skin.font(search, "OVERLAY", "GameFontDisable", "LEFT")
  hint:SetPoint("LEFT", 6, 0)
  hint:SetText(L.GROUPS_SEARCH)
  search:HookScript("OnTextChanged", function(self)
    local text = U.str(self:GetText()) or ""
    hint:SetShown(text == "")
    state.text = N.lower(N.trim(text))
    view.dirty = true
  end)

  local function labelOf(opt) return L[opt.label] end
  local function drop(width, title, list, field, anchor)
    local dd = Skin.dropdown(view, width, title, function() return list end,
      function() return state[field] end,
      function(i)
        state[field] = i
        view:Refresh()
      end, labelOf)
    dd:SetPoint("LEFT", anchor, "RIGHT", 10, 0)
    return dd
  end
  local kindDrop = drop(230, L.FILTER_SHOW, KINDS, "kind", search)
  local categoryDrop = drop(150, L.GROUPS_CATEGORY, CATEGORIES, "category", kindDrop)
  local roleDrop = drop(130, L.GROUPS_ROLE, ROLES, "role", categoryDrop)

  local total = Skin.font(view, "OVERLAY", "GameFontDisableSmall", "RIGHT")
  total:SetPoint("TOPRIGHT", -12, -12)

  -- column heads --------------------------------------------------------------------------------------
  local function head(text, x, width)
    local fs = Skin.font(view, "OVERLAY", "GameFontNormalSmall", "LEFT")
    fs:SetPoint("TOPLEFT", x, -40)
    fs:SetWidth(width)
    fs:SetText(text)
  end
  head(L.GROUPS_COL_ACTIVITY, 60, 400)
  head(L.GROUPS_COL_ROLES, 480, 160)
  head(L.COL_SELLER, 650, 130)
  head(L.COL_AGE, 786, 50)

  -- the list ------------------------------------------------------------------------------------------
  local function fill(line, row)
    if not line.built then
      line.built = true
      line:SetHeight(ROW)
      local stripe = line:CreateTexture(nil, "BACKGROUND")
      stripe:SetAllPoints()
      stripe:SetColorTexture(1, 1, 1, 0.03)
      line.tag = Skin.font(line, "OVERLAY", "GameFontNormal", "LEFT")
      line.tag:SetPoint("TOPLEFT", 8, -5)
      line.tag:SetWidth(40)
      line.title = Skin.font(line, "OVERLAY", "GameFontHighlight", "LEFT")
      line.title:SetPoint("TOPLEFT", 52, -4)
      line.title:SetWidth(410)
      if line.title.SetWordWrap then line.title:SetWordWrap(false) end
      line.said = Skin.font(line, "OVERLAY", "GameFontDisableSmall", "LEFT")
      line.said:SetPoint("TOPLEFT", 52, -21)
      line.said:SetWidth(770)
      if line.said.SetWordWrap then line.said:SetWordWrap(false) end
      line.roles = Skin.font(line, "OVERLAY", "GameFontHighlightSmall", "LEFT")
      line.roles:SetPoint("TOPLEFT", 472, -6)
      line.roles:SetWidth(160)
      if line.roles.SetWordWrap then line.roles:SetWordWrap(false) end
      line.player = Skin.font(line, "OVERLAY", "GameFontHighlightSmall", "LEFT")
      line.player:SetPoint("TOPLEFT", 642, -6)
      line.player:SetWidth(130)
      if line.player.SetWordWrap then line.player:SetWordWrap(false) end
      line.age = Skin.font(line, "OVERLAY", "GameFontDisableSmall", "LEFT")
      line.age:SetPoint("TOPLEFT", 778, -6)
      line.age:SetWidth(50)
      line.whisper = Skin.button(line, L.BTN_WHISPER, 90, function() whisper(line.row) end)
      line.whisper:SetPoint("RIGHT", -6, 0)
      if line.RegisterForClicks then line:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
      line:SetScript("OnClick", function(self, button)
        if button == "RightButton" then U.guard("whisper", whisper, self.row) end
      end)
      line:SetScript("OnEnter", function(self)
        local r = self.row
        local tip = rawget(_G, "GameTooltip")
        if not r or not tip then return end
        tip:SetOwner(self, "ANCHOR_CURSOR")
        tip:AddLine(r.title or r.name, 1, 0.82, 0)
        tip:AddLine(r.shown, 1, 1, 1, true)
        if r.channel then tip:AddLine(L.DETAIL_SOURCE:format(r.channel), 0.7, 0.7, 0.7) end
        if not r.own then tip:AddLine(L.GROUPS_TIP_CLICK, 0.7, 0.7, 0.7) end
        tip:Show()
      end)
      line:SetScript("OnLeave", Skin.hideTooltip)
    end
    line.row = row
    line.tag:SetText(TAG[row.kind] or "")
    line.title:SetText(row.title or row.shown)
    line.said:SetText(row.title and row.shown or "")
    line.roles:SetText(Groups.rolesText(row))
    line.player:SetText(row.name)
    line.age:SetText(Skin.age(math.max(0, U.now() - row.last)))
    line.whisper:SetShown(not row.own)
  end
  local list = ns.ListWidget.create(view, ROW, fill)
  list.frame:SetPoint("TOPLEFT", 8, -58)
  list.frame:SetPoint("BOTTOMRIGHT", -8, 24)

  local empty = Skin.font(view, "OVERLAY", "GameFontDisable", "CENTER")
  empty:SetPoint("TOP", 0, -150)
  empty:SetWidth(520)
  if empty.SetWordWrap then empty:SetWordWrap(true) end

  local note = Skin.font(view, "OVERLAY", "GameFontDisableSmall", "LEFT")
  note:SetPoint("BOTTOMLEFT", 12, 4)
  note:SetText(L.GROUPS_NOTE)

  function view:Refresh()
    local now = U.now()
    local rows = Store.query({ kind = KINDS[state.kind].value, category = CATEGORIES[state.category].value,
      role = ROLES[state.role].value, text = state.text }, now)
    list:SetRows(rows)
    view.rows = rows
    local all = Store.count(now)
    empty:SetText(all == 0 and L.GROUPS_EMPTY or L.GROUPS_EMPTY_FILTER)
    empty:SetShown(#rows == 0)
    total:SetText(L.GROUPS_COUNT:format(#rows))
    for _, dd in ipairs({ kindDrop, categoryDrop, roleDrop }) do
      if dd.Rebuild then dd:Rebuild() end
    end
  end

  ns.Bus.on("GROUPS_CHANGED", function() if view:IsShown() then view.dirty = true end end)
  view.since, view.aged = 0, 0
  view:SetScript("OnUpdate", function(self, elapsed)
    self.since = self.since + elapsed
    if self.since < 1 then return end
    self.aged = self.aged + self.since
    self.since = 0
    if self.dirty or self.aged >= 30 then       -- the ages move on even when nothing new is said
      self.dirty = false
      self.aged = 0
      U.guard("groups", self.Refresh, self)
    end
  end)
  return view
end
