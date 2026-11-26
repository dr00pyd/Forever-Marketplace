-- Forever Marketplace - the minimap button. Left-click opens the window; dragging moves the button along
-- the edge of the minimap. Built from the game's own minimap button textures.
local _, ns = ...
local U = ns.U
local L = ns.L
local DB = ns.DB

local Button = {}
ns.MinimapButton = Button

local button

local function place()
  local angle = math.rad(DB.config().minimap.angle or 215)
  local minimap = rawget(_G, "Minimap")
  local radius = (minimap:GetWidth() / 2) + 6
  button:ClearAllPoints()
  button:SetPoint("CENTER", minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function onDragUpdate()
  local minimap = rawget(_G, "Minimap")
  local mx, my = minimap:GetCenter()
  local scale = minimap:GetEffectiveScale()
  local cx, cy = GetCursorPosition()
  if not (mx and cx) then return end
  DB.config().minimap.angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx)) % 360
  place()
end

local function build()
  local minimap = rawget(_G, "Minimap")
  if not minimap then return end
  button = CreateFrame("Button", "ForeverMarketplaceMinimapButton", minimap)
  button:SetSize(31, 31)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp")
  button:RegisterForDrag("LeftButton")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local icon = button:CreateTexture(nil, "BACKGROUND")
  icon:SetSize(20, 20)
  icon:SetPoint("CENTER", 0, 1)
  icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  button:SetScript("OnClick", function() ns.Bus.fire("TOGGLE_WINDOW") end)
  button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", function() U.guard("drag", onDragUpdate) end) end)
  button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  button:SetScript("OnEnter", function(self)
    local tip = rawget(_G, "GameTooltip")
    if not tip then return end
    tip:SetOwner(self, "ANCHOR_LEFT")
    tip:AddLine(L.TITLE, 1, 0.82, 0)
    tip:AddLine(L.MINIMAP_TIP_1, 1, 1, 1)
    tip:AddLine(L.MINIMAP_TIP_2, 1, 1, 1)
    tip:Show()
  end)
  button:SetScript("OnLeave", ns.Skin.hideTooltip)
  place()
end

function Button.update()
  if not DB.db then return end
  local show = DB.config().minimap.show
  if show and not button then U.guard("minimap", build) end
  if button then button:SetShown(show and true or false) end
end

ns.Bus.on("READY", Button.update)
