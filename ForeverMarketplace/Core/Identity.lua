-- Forever Marketplace - who the player is and which market they are in.
-- Forever has no realm per character: names are unique per region, and trade is shared per ruleset
-- (PvE, PvP, RP, RP-PvP, Hardcore) and faction. A listing's market is therefore ruleset + faction.
local _, ns = ...
local U = ns.U

local Id = {}
ns.Identity = Id

local cache = {}

-- The market the player is in: "HC", or "PvE" / "PvP" / "RP" / "RPPvP" when the client can tell, or the
-- realm name on clients that have realms, otherwise "unknown". Never a guess: a ruleset is only named when
-- the game answered the question.
function Id.ruleset()
  if cache.ruleset then return cache.ruleset end
  local result
  local rules = rawget(_G, "C_GameRules")
  local enum = rawget(_G, "Enum")
  if type(rules) == "table" and type(rules.IsHardcoreActive) == "function"
      and U.try(rules.IsHardcoreActive) == true then
    result = "HC"
  end
  local gameRule = type(enum) == "table" and enum.GameRule or nil
  if not result and type(rules) == "table" and type(rules.IsGameRuleActive) == "function"
      and type(gameRule) == "table" and gameRule.PvPRuleset ~= nil and gameRule.RPRuleset ~= nil then
    -- only on clients that actually have these rules; otherwise nothing is concluded from their absence
    local pvp = U.try(rules.IsGameRuleActive, gameRule.PvPRuleset) == true
    local rp = U.try(rules.IsGameRuleActive, gameRule.RPRuleset) == true
    if pvp and rp then result = "RPPvP"
    elseif pvp then result = "PvP"
    elseif rp then result = "RP"
    elseif gameRule.HardcoreRuleset ~= nil and U.try(rules.IsGameRuleActive, gameRule.HardcoreRuleset) == true then
      result = "HC"
    else result = "PvE" end
  end
  if not result then
    local realm = U.str(U.try(rawget(_G, "GetNormalizedRealmName"))) or U.str(U.try(rawget(_G, "GetRealmName")))
    if realm then
      realm = realm:gsub("[%s%-']", "")
      if #realm >= 1 and #realm <= 48 and not realm:find("[|%c]") then result = realm end
    end
  end
  result = result or "unknown"
  if result ~= "unknown" then cache.ruleset = result end
  return result
end

-- "US" | "KR" | "EU" | "TW" | "CN", or nil when the game does not say.
local REGIONS = { "US", "KR", "EU", "TW", "CN" }
function Id.region()
  if cache.region then return cache.region end
  -- the game's own name for the region when it gives one; the number otherwise
  local name = U.str(U.try(rawget(_G, "GetCurrentRegionName")))
  if name and #name <= 8 and name:find("^%a+$") then
    cache.region = name:upper()
    return cache.region
  end
  local n = U.num(U.try(rawget(_G, "GetCurrentRegion")))
  if n and REGIONS[n] then cache.region = REGIONS[n] end
  return cache.region
end

-- "Alliance" | "Horde" | nil
function Id.faction()
  if cache.faction then return cache.faction end
  local f = U.str(U.try(rawget(_G, "UnitFactionGroup"), "player"))
  if f == "Alliance" or f == "Horde" then cache.faction = f end
  return cache.faction
end

function Id.guid()
  if cache.guid then return cache.guid end
  local g = U.str(U.try(rawget(_G, "UnitGUID"), "player"))
  if g and g:find("^Player%-") then cache.guid = g end
  return cache.guid
end

-- The names chat may use for the player: "First", "First Last", "First-Last" (Forever) or "Name-Realm".
function Id.names()
  if cache.names then return cache.names end
  local names = {}
  local fullName = rawget(_G, "UnitFullName")
  local first, second = U.try(fullName, "player")
  first, second = U.str(first), U.str(second)
  local short = U.str(U.try(rawget(_G, "UnitName"), "player")) or first
  if short then names[short:lower()] = true end
  if first then names[first:lower()] = true end
  if first and second then
    names[(first .. " " .. second):lower()] = true
    names[(first .. "-" .. second):lower()] = true
  end
  if next(names) then cache.names = names end
  return names
end

-- True when a chat message with this sender came from the player's own character.
function Id.isSelf(senderName, senderGuid)
  local mine = Id.guid()
  if mine and senderGuid then return mine == senderGuid end
  if senderName then return Id.names()[senderName:lower()] == true end
  return false
end

-- Removes a "-Realm" suffix for display when it equals the player's own realm. Forever names carry none.
function Id.displayName(name)
  return name
end

function Id.reset()
  cache = {}
end
