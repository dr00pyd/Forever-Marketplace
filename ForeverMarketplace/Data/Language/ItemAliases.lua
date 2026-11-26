-- Forever Marketplace - trade language: nicknames for items.
-- Data only. Sources and reasoning: docs/TRADE_LANGUAGE.md.
-- alias (lower case) -> the exact English item name. An alias only belongs here when it means one item and
-- nothing else. Ambiguous nicknames ("arcanite" = bar or crystal? "devilsaur" = leather or the set?) are left
-- out on purpose: the listing then keeps the words the player wrote and gets no item id.
local _, ns = ...
ns.Lang = ns.Lang or {}

ns.Lang.ItemAliases = {
  ["edgemasters"] = "Edgemaster's Handguards", ["edgies"] = "Edgemaster's Handguards",
  ["edgemaster"] = "Edgemaster's Handguards", ["edgemaster's"] = "Edgemaster's Handguards",
  ["lionheart"] = "Lionheart Helm",
  ["krol"] = "Krol Blade",
  ["lotus"] = "Black Lotus",
  ["lbs"] = "Large Brilliant Shard",
  ["gee"] = "Greater Eternal Essence",
  ["gfpp"] = "Greater Fire Protection Potion",
  ["gnpp"] = "Greater Nature Protection Potion",
  ["gspp"] = "Greater Shadow Protection Potion",
  ["gapp"] = "Greater Arcane Protection Potion",
  ["gfrpp"] = "Greater Frost Protection Potion",
  ["mmp"] = "Major Mana Potion", ["major mana pot"] = "Major Mana Potion", ["major mana pots"] = "Major Mana Potion",
  ["mhp"] = "Major Healing Potion", ["major healing pot"] = "Major Healing Potion",
  ["titans"] = "Flask of the Titans", ["titans flask"] = "Flask of the Titans",
  ["mongoose"] = "Elixir of the Mongoose", ["mongoose elixir"] = "Elixir of the Mongoose",
  ["rc bag"] = "Runecloth Bag", ["rc bags"] = "Runecloth Bag",
  ["mooncloth bags"] = "Mooncloth Bag",
  ["righteous orbs"] = "Righteous Orb",
  ["dark iron bars"] = "Dark Iron Bar",
  ["arcane crystals"] = "Arcane Crystal",
}
