-- Enchants named in a listing, tied to the game's own recipe: only when the recipe's number is certain and
-- the name can mean one recipe only.
local T = {}

local function boot(spells)
  FM.now = 1800000000
  FM.tickers, FM.printed, FM.whispers = {}, {}, {}
  FM.spellNames = spells or {}
  ForeverMarketplaceFrame = nil
  local ns, frame = FM.boot(nil)
  return ns, frame
end

local function enchantLink(id, name)
  return "|cffffd000|Henchant:" .. id .. "|h[Enchanting: " .. name .. "]|h|r"
end

local function names(list)
  local out = {}
  for i, e in ipairs(list) do out[i] = e.name:match("%- (.+)$") .. ":" .. e.id end
  return table.concat(out, ", ")
end

local function details(ns, l)
  local text = {}
  for _, line in ipairs(ns.ListingDetails.lines(l, FM.now)) do text[#text + 1] = line[1] end
  return table.concat(text, "\n")
end

function T.a_number_is_used_only_when_the_game_confirms_its_name()
  -- the game says nothing about the old numbers: only what was read from real links is used
  local ns = boot({})
  local R = ns.Recipes
  FM.eq(names(R.inText("LFW Crusader, Fiery Weapon, Insight")), "Fiery Weapon:13898, Insight:1248757",
    "Crusader is not linked while the game has not confirmed its number")
  -- the game confirms Crusader's number and name
  ns = boot({ [20034] = "Enchant Weapon - Crusader" })
  FM.eq(names(ns.Recipes.inText("LFW Crusader, Fiery")), "Crusader:20034, Fiery Weapon:13898", "confirmed: linked")
  -- the number exists in this game but is something else: never linked
  ns = boot({ [20034] = "Some Other Spell" })
  FM.eq(names(ns.Recipes.inText("LFW Crusader")), "", "a number that carries another name is not used")
end

function T.only_names_that_mean_one_recipe_are_linked()
  local ns = boot({ [20034] = "Enchant Weapon - Crusader", [13947] = "Enchant Gloves - Riding Skill" })
  local R = ns.Recipes
  FM.eq(names(R.inText("25 Agi 2H, +7 Stam, 8% Speed, Greater Stats, Minor Speed, 15 Str")), "",
    "bonuses that several recipes give are never linked")
  FM.eq(names(R.inText("crusader strike trainer?")), "Crusader:20034", "the word alone is matched as written")
  FM.eq(names(R.inText("Fiery wep • Crusader • fiery weapon")), "Fiery Weapon:13898, Crusader:20034",
    "each recipe once, in the order they stand, however it is abbreviated")
  FM.eq(names(R.inText("crusaders and fierynesses")), "", "whole words only")
end

function T.recipes_linked_in_chat_are_learned()
  local ns, frame = boot({})
  local R = ns.Recipes
  FM.eq(names(R.inText("LF Revelation")), "", "not known yet")
  FM.chat(frame, "LFW " .. enchantLink(1250001, "Enchant Weapon - Revelation") .. " your mats", "Chanter One")
  FM.chat(frame, "just showing " .. enchantLink(1250002, "Enchant 2H Weapon - Lesser Agility"), "Chatty Two")
  FM.tick(1)
  FM.eq(names(R.inText("LF Revelation")), "Revelation:1250001", "learned from a real link in chat")
  FM.eq(names(R.inText("LF lesser agility 2h")), "", "a bonus is learned but still never linked by its name")
  FM.eq(ForeverMarketplaceDB.recipes[1250001], "Enchant Weapon - Revelation", "and kept in the saved file")
  -- two recipes that answer to the same name: neither is linked by it
  FM.chat(frame, "LFW " .. enchantLink(1250003, "Enchant Shield - Revelation"), "Chanter Three")
  FM.tick(1)
  FM.eq(names(R.inText("LF Revelation")), "", "a name that two recipes carry means neither")
end

function T.the_details_show_the_enchants_as_links()
  local ns, frame = boot({ [20034] = "Enchant Weapon - Crusader" })
  FM.chat(frame, "LFW Enchanting ALL Necks, +4 Stats, Crusader, Fiery, Insight, 8% Speed - your mats", "Healer One")
  FM.chat(frame, "LFW Blacksmithing crusader plate and fiery things, your mats", "Smith Two")
  FM.chat(frame, "LFW Enchanting +4 Stats, 8% Speed - your mats", "Chanter Three")
  FM.tick(1)
  local byName = {}
  for _, l in ipairs(ns.ListingStore.all()) do byName[l.seller_character_name] = l end
  local text = details(ns, byName["Healer One"])
  FM.ok(text:find("Enchants (hover for details):", 1, true), "the line is there")
  FM.ok(text:find("|Henchant:20034|h[Crusader]|h", 1, true), "Crusader links to its recipe")
  FM.ok(text:find("|Henchant:13898|h[Fiery Weapon]|h", 1, true), "Fiery links to Fiery Weapon")
  FM.ok(text:find("|Henchant:1248757|h[Insight]|h", 1, true), "Insight links to its recipe")
  FM.eq(text:find("Stats]", 1, true), nil, "a bonus is not made into a link")
  FM.eq(details(ns, byName["Smith Two"]):find("Henchant", 1, true), nil, "only enchanters' listings get enchant links")
  FM.eq(details(ns, byName["Chanter Three"]):find("Enchants (hover", 1, true), nil, "no certain enchant, no line")
end

return T
