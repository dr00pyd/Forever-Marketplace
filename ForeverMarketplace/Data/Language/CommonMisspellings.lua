-- Forever Marketplace - trade language: common slips of the keyboard.
-- Data only. Sources and reasoning: docs/TRADE_LANGUAGE.md.
-- wrong (lower case, whole word) -> right. Applied before a message is read, so the rest of the parser only
-- ever sees the corrected word. Only unmistakable slips belong here: a word that is correct in some other
-- sense must never be "corrected".
local _, ns = ...
ns.Lang = ns.Lang or {}

ns.Lang.Misspellings = {
  -- getting in touch
  ["wisper"] = "whisper", ["whipser"] = "whisper", ["whsiper"] = "whisper", ["wishper"] = "whisper",
  ["whisp"] = "whisper", ["wisp"] = "whisper", ["wispr"] = "whisper",
  -- intents
  ["sellin"] = "selling", ["seling"] = "selling", ["sellng"] = "selling", ["buyin"] = "buying",
  ["buing"] = "buying", ["byuing"] = "buying", ["tradin"] = "trading",
  -- price words
  ["eahc"] = "each", ["eac"] = "each", ["ech"] = "each", ["stak"] = "stack", ["stax"] = "stacks",
  ["staks"] = "stacks", ["negociable"] = "negotiable", ["negotiatable"] = "negotiable", ["negotable"] = "negotiable",
  ["cheep"] = "cheap", ["gld"] = "gold", ["glod"] = "gold", ["sliver"] = "silver",
  -- professions and services
  ["enchante"] = "enchanter", ["enchnater"] = "enchanter", ["encahnter"] = "enchanter", ["enchatner"] = "enchanter",
  ["enchanetr"] = "enchanter", ["enchnter"] = "enchanter", ["enchantor"] = "enchanter", ["enchater"] = "enchanter", ["enhcanter"] = "enchanter",
  ["enchnting"] = "enchanting", ["enchating"] = "enchanting", ["enchanthing"] = "enchanting",
  ["blacksmtih"] = "blacksmith", ["blaksmith"] = "blacksmith", ["balcksmith"] = "blacksmith",
  ["tailour"] = "tailor", ["transmution"] = "transmute", ["portall"] = "portal", ["enchantment"] = "enchant",
  ["enchantments"] = "enchants", ["alchemsit"] = "alchemist",
  ["alchimist"] = "alchemist", ["engeneer"] = "engineer", ["enginer"] = "engineer",
  ["engeneering"] = "engineering", ["enginering"] = "engineering", ["rogu"] = "rogue", ["tailer"] = "tailor", ["taylor"] = "tailor", ["leatherwoker"] = "leatherworker",
  ["sumon"] = "summon", ["sumoning"] = "summoning", ["sumonning"] = "summoning", ["summmon"] = "summon", ["sumons"] = "summons", ["portel"] = "portal", ["poral"] = "portal", ["porals"] = "portals",
  ["protal"] = "portal", ["portle"] = "portal", ["lockpiking"] = "lockpicking",
  ["rouge"] = "rogue", ["wata"] = "water", ["rog"] = "rogue", ["any1"] = "anyone", ["flw"] = "lfw", ["sputs"] = "spurs", ["searchin"] = "searching", ["lfenchant"] = "lf enchant", ["lfench"] = "lf ench", ["lfenchanter"] = "lf enchanter",
  ["lftailor"] = "lf tailor", ["lfalch"] = "lf alch", ["lfport"] = "lf port", ["lfsummon"] = "lf summon",
  ["ogrimmar"] = "orgrimmar", ["darnasus"] = "darnassus", ["menthil"] = "menethil",
  -- materials
  ["reagenzien"] = "mats", ["composants"] = "mats",
  ["matts"] = "mats", ["materails"] = "materials",
}
