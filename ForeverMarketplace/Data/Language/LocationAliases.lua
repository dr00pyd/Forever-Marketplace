-- Forever Marketplace - trade language: places named in trade chat.
-- Data only. Sources and reasoning: docs/TRADE_LANGUAGE.md.
-- alias (lower case, matched as a whole word) -> place name shown to the player.
local _, ns = ...
ns.Lang = ns.Lang or {}

ns.Lang.Locations = {
  ["if"] = "Ironforge", ["ironforge"] = "Ironforge",
  ["sw"] = "Stormwind", ["stormwind"] = "Stormwind", ["storm"] = "Stormwind",
  ["darn"] = "Darnassus", ["darnassus"] = "Darnassus",
  ["org"] = "Orgrimmar", ["orgri"] = "Orgrimmar", ["orgrimmar"] = "Orgrimmar", ["og"] = "Orgrimmar",
  ["uc"] = "Undercity", ["undercity"] = "Undercity",
  ["tb"] = "Thunder Bluff", ["thunder bluff"] = "Thunder Bluff", ["thunderbluff"] = "Thunder Bluff",
  ["bb"] = "Booty Bay", ["booty bay"] = "Booty Bay", ["booty"] = "Booty Bay",
  ["gadget"] = "Gadgetzan", ["gadgetzan"] = "Gadgetzan",
  ["everlook"] = "Everlook", ["gads"] = "Gadgetzan", ["gz"] = "Gadgetzan",
  ["xr"] = "Crossroads", ["crossroads"] = "Crossroads", ["lagforge"] = "Ironforge",
  ["hurlevent"] = "Stormwind", ["fossoyeuse"] = "Undercity",
  ["brm"] = "Blackrock Mountain", ["blackrock mountain"] = "Blackrock Mountain",
  ["lhc"] = "Light's Hope Chapel", ["light's hope"] = "Light's Hope Chapel",
  ["ratchet"] = "Ratchet",
  ["tanaris"] = "Tanaris",
  ["southshore"] = "Southshore",
  ["menethil"] = "Menethil Harbor",
}

-- "IF" is also an ordinary word. A place alias in this set only counts in capitals or after "to"/"in"/"at".
ns.Lang.LOCATION_NEEDS_CONTEXT = { ["if"] = true, ["storm"] = true, ["org"] = true, ["og"] = true,
  ["booty"] = true, ["bb"] = true, ["tb"] = true, ["uc"] = true, ["sw"] = true, ["darn"] = true,
  ["gz"] = true, ["xr"] = true, ["gads"] = true }
