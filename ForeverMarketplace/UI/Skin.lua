-- Forever Marketplace - shared look and small helpers for every view.
-- Only the game's own frames, textures and fonts are used: no image files ship with the addon.
local _, ns = ...
local C = ns.C
local U = ns.U
local L = ns.L

local Skin = {}
ns.Skin = Skin

Skin.ROW_HEIGHT = 38
Skin.PAD = 10
Skin.COLOR = {
  gold = { 1, 0.82, 0 },
  dim = { 0.62, 0.62, 0.62 },
  text = { 0.93, 0.9, 0.82 },
  sell = "ffe6b422",
  buy = "ff5fb4ff",
  trade = "ffc79cff",
  offer = "ff6fd96f",
  request = "ffff9a5c",
  warn = "ffff8040",
}

-- Creates a frame from the first template the client has. A missing template must never stop the addon,
-- so the last resort is a plain frame.
function Skin.create(frameType, name, parent, ...)
  for i = 1, select("#", ...) do
    local template = select(i, ...)
    if template then
      local ok, frame = pcall(CreateFrame, frameType, name, parent, template)
      if ok and frame then return frame, template end
    end
  end
  return CreateFrame(frameType, name, parent), nil
end

function Skin.font(parent, layer, fontObject, justify)
  local fs = parent:CreateFontString(nil, layer or "OVERLAY", fontObject or "GameFontHighlight")
  fs:SetJustifyH(justify or "LEFT")
  if fs.SetWordWrap then fs:SetWordWrap(false) end
  return fs
end

-- A standard push button.
function Skin.button(parent, text, width, onClick)
  local b = Skin.create("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(width or 110, 24)
  b:SetText(text)
  if not b:GetFontString() then
    local fs = Skin.font(b, "OVERLAY", "GameFontNormal", "CENTER")
    fs:SetAllPoints()
    b:SetFontString(fs)
    b:SetText(text)
  end
  b:SetScript("OnClick", function(self) U.guard("click", onClick, self) end)
  return b
end

-- ---------------------------------------------------------------------------------------------------
-- Money
-- ---------------------------------------------------------------------------------------------------
local Money = {}
ns.Money = Money

local GOLD_ICON = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local SILVER_ICON = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
local COPPER_ICON = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"

local function split(copper)
  local g = math.floor(copper / C.COPPER_PER_GOLD)
  local s = math.floor((copper % C.COPPER_PER_GOLD) / C.COPPER_PER_SILVER)
  return g, s, copper % C.COPPER_PER_SILVER
end

local function thousands(n)
  local s = tostring(n)
  local out = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
  return (out:gsub("^%s+", ""))
end

-- "12g 50s" with coin icons; zero parts are left out.
function Money.icons(copper)
  if copper == 0 then return L.PRICE_FREE end
  local g, s, c = split(copper)
  local parts = {}
  if g > 0 then parts[#parts + 1] = thousands(g) .. GOLD_ICON end
  if s > 0 then parts[#parts + 1] = s .. SILVER_ICON end
  if c > 0 then parts[#parts + 1] = c .. COPPER_ICON end
  return table.concat(parts, " ")
end

-- "12g 50s" as plain text, for chat lines and whispers.
function Money.plain(copper)
  if copper == 0 then return L.PRICE_FREE end
  local g, s, c = split(copper)
  local parts = {}
  if g > 0 then parts[#parts + 1] = g .. "g" end
  if s > 0 then parts[#parts + 1] = s .. "s" end
  if c > 0 then parts[#parts + 1] = c .. "c" end
  return table.concat(parts, " ")
end

local PRICE_SUFFIX = {
  [C.PRICE.UNIT] = "PRICE_EACH", [C.PRICE.STACK] = "PRICE_STACK", [C.PRICE.TOTAL] = "PRICE_TOTAL",
  [C.PRICE.FEE] = "PRICE_FEE",
}

-- The price of a listing as shown in the list and the details. `format` is Money.icons or Money.plain.
-- Returns text, hasPrice.
function Money.listing(l, format)
  format = format or Money.icons
  if l.price_copper == nil then
    if l.tips then return L.TIPS, false end
    return L.PRICE_NOT_SPECIFIED, false
  end
  local text = format(l.price_copper)
  if l.price_max and l.price_max > l.price_copper then
    text = L.PRICE_RANGE:format(text, format(l.price_max))
  end
  local suffix = PRICE_SUFFIX[l.price_type]
  if suffix and l.price_copper > 0 then text = text .. " " .. L[suffix] end
  return text, true
end

-- ---------------------------------------------------------------------------------------------------
-- Time
-- ---------------------------------------------------------------------------------------------------
function Skin.age(seconds)
  if seconds < 10 then return L.AGE_NOW end
  if seconds < 60 then return L.AGE_SECONDS:format(seconds) end
  if seconds < 3600 then return L.AGE_MINUTES:format(math.floor(seconds / 60)) end
  if seconds < 86400 then return L.AGE_HOURS:format(math.floor(seconds / 3600)) end
  return L.AGE_DAYS:format(math.floor(seconds / 86400))
end

-- ---------------------------------------------------------------------------------------------------
-- Items and services
-- ---------------------------------------------------------------------------------------------------
local ItemInfo = {}
ns.ItemInfo = ItemInfo

local QUESTION_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local SERVICE_ICON = {
  Enchanting = "Interface\\Icons\\Trade_Engraving",
  Blacksmithing = "Interface\\Icons\\Trade_BlackSmithing",
  Tailoring = "Interface\\Icons\\Trade_Tailoring",
  Leatherworking = "Interface\\Icons\\Trade_LeatherWorking",
  Alchemy = "Interface\\Icons\\Trade_Alchemy",
  Engineering = "Interface\\Icons\\Trade_Engineering",
  Jewelcrafting = "Interface\\Icons\\INV_Misc_Gem_01",
  Inscription = "Interface\\Icons\\INV_Inscription_Tradeskill01",
  Cooking = "Interface\\Icons\\INV_Misc_Food_15",
  Mining = "Interface\\Icons\\Trade_Mining",
  Lockpicking = "Interface\\Icons\\INV_Misc_Key_03",
  Portal = "Interface\\Icons\\Spell_Arcane_PortalIronForge",
  Summon = "Interface\\Icons\\Spell_Shadow_Twilight",
  Boost = "Interface\\Icons\\Ability_Rogue_Sprint",
}
local SERVICE_FALLBACK = "Interface\\Icons\\INV_Misc_Note_01"

local QUALITY_COLOR = {
  [0] = "ff9d9d9d", [1] = "ffffffff", [2] = "ff1eff00", [3] = "ff0070dd", [4] = "ffa335ee", [5] = "ffff8000",
}

local function itemApi(name)
  local api = rawget(_G, "C_Item")
  return type(api) == "table" and api[name] or nil
end

-- Stores the item's class on a new listing, for the category filter. Runs once per listing.
function ItemInfo.fill(l)
  if not l.item_id then return end
  local _, _, _, _, _, classID = U.try(itemApi("GetItemInfoInstant"), l.item_id)
  l.item_class = U.num(classID)
end

function ItemInfo.icon(l)
  if ns.ListingModel.isService(l) and not l.item_id then
    return SERVICE_ICON[l.profession or ""] or SERVICE_FALLBACK
  end
  if l.item_id then
    local icon = U.try(itemApi("GetItemIconByID"), l.item_id)
    if U.clean(icon) then return icon end
  end
  if ns.ListingModel.isService(l) then return SERVICE_ICON[l.profession or ""] or SERVICE_FALLBACK end
  return QUESTION_ICON
end

-- The item's name in its quality colour when the client knows the item; the listing's own text otherwise.
function ItemInfo.coloredTitle(l)
  local title = ns.ListingModel.title(l)
  if l.item_id and not ns.ListingModel.isService(l) then
    local name = U.str(U.try(itemApi("GetItemNameByID"), l.item_id))
    local quality = U.num(U.try(itemApi("GetItemQualityByID"), l.item_id))
    if not name then
      U.try(itemApi("RequestLoadItemDataByID"), l.item_id)     -- shows up on the next refresh
    end
    return "|c" .. (QUALITY_COLOR[quality or 1] or QUALITY_COLOR[1]) .. (name or title) .. "|r"
  end
  return title
end

-- Shows the game's own tooltip for a listing's item.
function ItemInfo.tooltip(owner, l, anchor)
  local tip = rawget(_G, "GameTooltip")
  if not tip then return false end
  -- a linked recipe or enchant: the game's own tooltip for it
  local recipe = l.service_link or l.spell_link
  if not l.item_id and recipe then
    local data = recipe:match("|H(.-)|h")
    if not data then return false end
    tip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
    if pcall(tip.SetHyperlink, tip, data) then tip:Show() return true end
    tip:Hide()
    return false
  end
  if not l.item_id then
    -- an enchanter's listing that names exactly one certain enchant: that recipe's tooltip
    local recipes = ns.Recipes and ns.Recipes.ofListing(l) or {}
    if #recipes ~= 1 then return false end
    tip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
    if pcall(tip.SetHyperlink, tip, "enchant:" .. recipes[1].id) then tip:Show() return true end
    tip:Hide()
    return false
  end
  tip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
  local ok
  if l.item_link then ok = pcall(tip.SetHyperlink, tip, l.item_link:match("|H(.-)|h") or ("item:" .. l.item_id)) end
  if not ok then ok = pcall(tip.SetHyperlink, tip, "item:" .. l.item_id) end
  if ok then tip:Show() else tip:Hide() end
  return ok
end

function Skin.hideTooltip()
  local tip = rawget(_G, "GameTooltip")
  if tip then tip:Hide() end
end

-- Short coloured tag for the listing type, shown in front of the name on the Browse tab.
local TAG = {
  [C.TYPE.SELL] = { "WTS", Skin.COLOR.sell },
  [C.TYPE.BUY] = { "WTB", Skin.COLOR.buy },
  [C.TYPE.TRADE] = { "WTT", Skin.COLOR.trade },
  [C.TYPE.SERVICE_OFFER] = { "LFW", Skin.COLOR.offer },
  [C.TYPE.SERVICE_REQUEST] = { "LF", Skin.COLOR.request },
}
function Skin.typeTag(l)
  local t = TAG[l.listing_type]
  if not t then return "" end
  return "|c" .. t[2] .. t[1] .. "|r"
end

local TYPE_LABEL = {
  [C.TYPE.SELL] = "TYPE_SELL", [C.TYPE.BUY] = "TYPE_BUY", [C.TYPE.TRADE] = "TYPE_TRADE",
  [C.TYPE.SERVICE_OFFER] = "TYPE_SERVICE_OFFER", [C.TYPE.SERVICE_REQUEST] = "TYPE_SERVICE_REQUEST",
}
function Skin.typeLabel(l)
  return L[TYPE_LABEL[l.listing_type] or "?"]
end
