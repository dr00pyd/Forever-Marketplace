-- Forever Marketplace - widgets shared by several views. Only the game's own templates and textures.
local _, ns = ...
local U = ns.U
local Skin = ns.Skin

-- A dropdown that picks one of `options()`. `get`/`set` hold the chosen index; `labelOf(option)` gives
-- the text. With the game's menu system it is a real dropdown; without it, a button that steps through.
function Skin.dropdown(parent, width, title, options, get, set, labelOf)
  local dd, template = Skin.create("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
  dd:SetSize(width, 25)
  if template and dd.SetupMenu then
    dd:SetupMenu(function(_, root)
      for i, opt in ipairs(options()) do
        root:CreateRadio(labelOf(opt), function() return get() == i end, function() set(i) end)
      end
    end)
    dd.Rebuild = function(self) if self.GenerateMenu then pcall(self.GenerateMenu, self) end end
    local menuUtil = rawget(_G, "MenuUtil")
    if title and dd.SetSelectionTranslator and menuUtil and menuUtil.GetElementText then
      -- "Price: Any" while nothing is chosen; just the choice once there is one, so it is not cut off
      pcall(dd.SetSelectionTranslator, dd, function(selection)
        local text = tostring(menuUtil.GetElementText(selection))
        if text == ns.L.ALL or text == ns.L.ANY then return title .. ": " .. text end
        return text
      end)
    end
    local setTitle = rawget(_G, "GameTooltip_SetTitle")
    if title and dd.SetTooltip and setTitle then
      pcall(dd.SetTooltip, dd, function(tip) setTitle(tip, title) end)
    end
    return dd
  end
  local fs = Skin.font(dd, "OVERLAY", "GameFontHighlightSmall", "LEFT")
  fs:SetPoint("LEFT", 6, 0)
  fs:SetPoint("RIGHT", -6, 0)
  local bg = dd:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.5)
  dd.Rebuild = function()
    local list = options()
    local opt = list[get()] or list[1]
    fs:SetText((title and (title .. ": ") or "") .. (opt and labelOf(opt) or ""))
  end
  dd:SetScript("OnClick", function()
    local n = #options()
    if n > 0 then set(get() % n + 1) end
    dd:Rebuild()
  end)
  dd:Rebuild()
  return dd
end

-- A one-line text box.
function Skin.editBox(parent, width, maxLetters, numeric)
  local e = Skin.create("EditBox", nil, parent, "InputBoxTemplate")
  e:SetSize(width, 22)
  e:SetAutoFocus(false)
  e:SetMaxLetters(maxLetters or 60)
  if numeric and e.SetNumeric then e:SetNumeric(true) end
  if not e.Left and not e.Middle then
    local bg = e:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.6)
    e:SetFontObject("GameFontHighlight")
    e:SetTextInsets(4, 4, 0, 0)
  end
  e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  return e
end

-- A checkbox with a label. `button:Refresh()` reads the value again.
function Skin.checkbox(parent, label, get, set)
  local cb = Skin.create("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  local text = cb.Text or cb.text
  if not text then
    text = Skin.font(cb, "OVERLAY", "GameFontHighlight", "LEFT")
    text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    local box = cb:CreateTexture(nil, "BACKGROUND")
    box:SetAllPoints()
    box:SetColorTexture(0, 0, 0, 0.6)
    cb:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
  end
  text:SetText(label)
  if text.SetFontObject then text:SetFontObject("GameFontHighlight") end
  cb.label = text
  cb:SetScript("OnClick", function(self)
    U.guard("setting", set, self:GetChecked() and true or false)
  end)
  cb.Refresh = function(self) self:SetChecked(get() and true or false) end
  return cb
end

-- Five stars to click. Clicking the current rating again removes it.
function Skin.stars(parent, onPick)
  local holder = CreateFrame("Frame", nil, parent)
  holder:SetSize(5 * 18, 18)
  holder.buttons = {}
  for i = 1, 5 do
    local b = CreateFrame("Button", nil, holder)
    b:SetSize(16, 16)
    b:SetPoint("LEFT", (i - 1) * 18, 0)
    local tex = b:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints()
    tex:SetTexture("Interface\\Common\\ReputationStar")
    b.tex = tex
    b:SetScript("OnClick", function()
      local value = i
      if holder.value == i then value = nil end
      U.guard("stars", onPick, value)
    end)
    holder.buttons[i] = b
  end
  function holder:Set(value)
    self.value = value
    for i, b in ipairs(self.buttons) do
      if value and i <= value then b.tex:SetTexCoord(0, 0.5, 0, 0.5) else b.tex:SetTexCoord(0.5, 1, 0, 0.5) end
    end
  end
  holder:Set(nil)
  return holder
end

-- A dark panel with the tooltip border, for dialogs and notices.
function Skin.panel(name, parent, width, height)
  local f = Skin.create("Frame", name, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  f:SetSize(width, height)
  if f.SetBackdrop then
    f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 32, edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 } })
  else
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.05, 0.04, 0.03, 0.95)
  end
  return f
end

-- A small tooltip with a title and one explaining line.
function Skin.tip(widget, title, text)
  widget:HookScript("OnEnter", function(self)
    local tip = rawget(_G, "GameTooltip")
    if not tip then return end
    tip:SetOwner(self, "ANCHOR_TOP")
    tip:AddLine(title, 1, 1, 1)
    if text then tip:AddLine(text, 1, 0.82, 0, true) end
    tip:Show()
  end)
  widget:HookScript("OnLeave", Skin.hideTooltip)
end

-- ---------------------------------------------------------------------------------------------------
-- A list that only builds the rows that are visible.
--   fill(row, data) draws one row. Returns an object with :SetRows(array) and .frame.
-- ---------------------------------------------------------------------------------------------------
local ListWidget = {}
ns.ListWidget = ListWidget

function ListWidget.create(parent, rowHeight, fill)
  local self = { rows = {} }
  local frame = CreateFrame("Frame", nil, parent)
  self.frame = frame
  local box, bar
  if rawget(_G, "CreateScrollBoxListLinearView") and rawget(_G, "ScrollUtil") and rawget(_G, "CreateDataProvider") then
    local okBox, b = pcall(CreateFrame, "Frame", nil, frame, "WowScrollBoxList")
    local okBar, s = pcall(CreateFrame, "EventFrame", nil, frame, "MinimalScrollBar")
    if okBox and okBar and b and s then box, bar = b, s end
  end
  if box then
    box:SetPoint("TOPLEFT")
    box:SetPoint("BOTTOMRIGHT", -18, 0)
    bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 4, 0)
    bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 4, 0)
    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(rowHeight)
    view:SetElementInitializer("Button", function(row, data) U.guard("row", fill, row, data) end)
    ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
    self.view = view
    function self:SetRows(rows)
      self.rows = rows
      box:SetDataProvider(CreateDataProvider(rows), ScrollBoxConstants.RetainScrollPosition)
    end
  else
    -- clients without the scroll box: a fixed pool of rows moved with the mouse wheel
    local pool, offset = {}, 0
    local function render()
      local visible = math.max(1, math.floor((frame:GetHeight() or 300) / rowHeight))
      offset = math.max(0, math.min(offset, math.max(0, #self.rows - visible)))
      for i = 1, visible do
        local row = pool[i]
        if not row then
          row = CreateFrame("Button", nil, frame)
          row:SetHeight(rowHeight)
          row:SetPoint("TOPLEFT", 0, -(i - 1) * rowHeight)
          row:SetPoint("RIGHT", 0, 0)
          pool[i] = row
        end
        local data = self.rows[i + offset]
        if data then
          U.guard("row", fill, row, data)
          row:Show()
        else
          row:Hide()
        end
      end
      for i = visible + 1, #pool do pool[i]:Hide() end
    end
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, delta)
      offset = offset - delta * 3
      render()
    end)
    function self:SetRows(rows)
      self.rows = rows
      render()
    end
  end
  return self
end
