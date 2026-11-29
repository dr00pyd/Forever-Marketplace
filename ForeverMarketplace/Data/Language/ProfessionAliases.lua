-- Forever Marketplace - trade language: professions.
-- Data only. Sources and reasoning: docs/TRADE_LANGUAGE.md.
--   words:   the craft itself ("enchanting", "ench")
--   crafter: a person who has it ("enchanter"); the plural with "s" is matched too
-- Forever has the nine classic primary professions; Jewelcrafting and Inscription do not exist there.
-- Short abbreviations are matched as whole words only, so "bs" never matches inside another word.
local _, ns = ...
ns.Lang = ns.Lang or {}

-- Enchants asked for by their own name, without the word "enchant": "LF Revelation", "LF crusader".
-- Used only right after a request word (LF, need), never to find a listing on its own.
ns.Lang.ENCHANT_NAMES = { "crusader", "fiery weapon", "fiery wep", "fiery", "lifestealing", "lifesteal",
  "revelation", "recovery", "insight", "lotus claw", "icy chill", "unholy weapon", "demonslaying",
  "spellblasting", "healing power", "spell power", "spellpower" }
-- Things players ask to have made, and the craft that makes them (seen in Forever's trade chat). Used only
-- to name the craft of a request or offer that names the thing and not the craft.
ns.Lang.CRAFTED_BY = {
  ["sageblade"] = "Blacksmithing", ["lionheart helm"] = "Blacksmithing", ["stalwart helm"] = "Blacksmithing",
  ["breastplate of salvation"] = "Blacksmithing", ["stronghold gauntlets"] = "Blacksmithing",
  ["arcanite reaper"] = "Blacksmithing", ["arcanite rod"] = "Blacksmithing",
  ["thorium shield spike"] = "Blacksmithing", ["thorium spike shield"] = "Blacksmithing",
  ["mithril shield spike"] = "Blacksmithing", ["mithril spurs"] = "Blacksmithing", ["iron shield spike"] = "Blacksmithing",
  ["shining silver breastplate"] = "Blacksmithing",
  ["devilsaur leggings"] = "Leatherworking", ["devilsaur gauntlets"] = "Leatherworking",
  ["black dragonscale helm"] = "Leatherworking", ["hide of the wild"] = "Leatherworking",
  ["living crown"] = "Leatherworking", ["dawn armor"] = "Leatherworking", ["ironfeather leggings"] = "Leatherworking",
  ["ironfeather breastplate"] = "Leatherworking", ["timbermaw tunic"] = "Leatherworking",
  ["mantle of the timbermaw"] = "Tailoring", ["felcloth gloves"] = "Tailoring", ["mooncloth gloves"] = "Tailoring",
  ["mooncloth bag"] = "Tailoring", ["robe of the archmage"] = "Tailoring", ["robe of winter night"] = "Tailoring",
  ["gloves of spell mastery"] = "Tailoring", ["mooncloth"] = "Tailoring", ["etoffe lunaire"] = "Tailoring",
  ["mondstoff"] = "Tailoring",
  ["rough dynamite"] = "Engineering", ["steam tank controller"] = "Engineering",
}

-- "+3 stats on chest", "+5 agi to neck", "8% speed on boots": a bonus and where it goes
ns.Lang.ENCHANT_SLOTS = { "chest", "cloak", "back", "boots", "feet", "gloves", "hands", "bracer", "bracers",
  "wrist", "wrists", "weapon", "wep", "2h", "2her", "1h", "sword", "staff", "shield", "neck", "necklace", "ring",
  "legs", "helm", "head", "shoulders" }

-- The game writes profession links in the client's language, so a French or German player's
-- "[Enchantement]" or "[Verzauberkunst]" link arrives as that word. Those names are listed too.
ns.Lang.Professions = {
  { key = "Enchanting", words = { "enchanting", "enchants", "enchant", "ench", "chants", "verzaubere", "vz",
      "enchantement", "enchantements", "verzauberkunst" },
    crafter = { "enchanter", "chanter", "enchantress", "verzauberer", "enchanteur" } },
  { key = "Blacksmithing", words = { "blacksmithing", "smithing", "bs", "forge", "schmiedekunst" },
    crafter = { "blacksmith", "weaponsmith", "armorsmith", "smith", "forgeron", "schmied" } },
  { key = "Tailoring", words = { "tailoring", "couture", "schneiderei", "mooncloth cd" },
    crafter = { "tailor", "couturier", "tailors" } },
  { key = "Leatherworking", words = { "leatherworking", "lw", "tribal leatherworking", "dragonscale leatherworking",
      "elemental leatherworking", "travail du cuir", "lederverarbeitung" },
    crafter = { "leatherworker", "leather worker" } },
  { key = "Alchemy", words = { "alchemy", "alch", "transmute", "transmutes", "xmute", "xmutes", "alchimie",
      "alchemie", "transmutation", "arcanite bar cd", "arcanite cd", "xmute cd", "transmute cd" },
    crafter = { "alchemist", "alchy", "alchimiste", "transmuter" } },
  { key = "Engineering", words = { "engineering", "eng", "engi", "engy", "ing\195\169nierie", "ingenieurskunst",
      "gnomish engineering", "goblin engineering" },
    crafter = { "engineer", "ing\195\169nieur" } },
  { key = "Cooking", words = { "cooking" }, crafter = { "cook", "chef" } },
  { key = "Mining", words = { "smelting", "smelt" }, crafter = { "miner" } },
}
