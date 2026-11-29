-- Forever Marketplace - trade language: player services that are not a crafted item.
-- Data only. Sources and reasoning: docs/TRADE_LANGUAGE.md.
local _, ns = ...
ns.Lang = ns.Lang or {}

-- Same shape as the professions; these are appended to that list by the service parser.
ns.Lang.Services = {
  -- "LF rogue for [Iron Lockbox]": a class word means the service only next to something to open
  { key = "Lockpicking", words = { "lockpicking", "lockpick", "lockpicks", "lockboxes", "lockbox", "open boxes",
    "unlock", "unlocking", "picklock", "picklocks", "lock picking", "schlossknacken", "schliesskassetten",
    "kassetten" },
    crafter = { "lockpicker", "locksmith", "picklocker", "lockpickers", "picklockers" },
    contextCrafter = { "rogue", "rogues", "voleur", "voleurs" },
    context = { "lockbox", "box", "boxes", "boxs", "open", "opening", "unlock", "coffret", "chest", "ouvrir",
      "kassette" } },
  { key = "Portal", words = { "portals", "portal", "ports", "port", "teleport", "porting", "zap" }, crafter = {} },
  { key = "Summon", words = { "summons", "summon", "summ", "sum", "summoning", "taxi", "lock port", "warlock port", "lock ports",
      "warlock ports" },
    crafter = { "summoner" } },
  { key = "Boost", words = { "boosting", "boosts", "boost", "carry", "carries", "runs", "power leveling",
    "powerleveling" }, crafter = { "booster" } },
}

-- Never an item for sale, even when an item is linked ("lockpick on [Thorium Lockbox]").
ns.Lang.PURE_SERVICE = { Lockpicking = true, Portal = true, Summon = true, Boost = true }

-- Only useful for a few minutes: these get the short lifetime.
ns.Lang.SHORT_LIVED_SERVICE = { Portal = true, Summon = true }

-- Words that are never part of a service description.
ns.Lang.SERVICE_NOISE = ns.Lang.set([[pst me whisper msg please pls plz for your my mats fee tip tips appreciated
  welcome and a an the to with have i can do all now online cheap any need anyone who that craft make free of
  in at on w ur own only just is are here available open up u or hmu lf looking recipes recipe most many got
  tipping paying pay will good well each per asap thanks bring you provide ready crafter service services
  also offer offering list full send doing warlock warlocks mage mages rogue rogues around more max no but
  etc lil little level lvl skill many others other stuff both them it this that care help anyone someone
  pm dm wisp msg hi hello hey thx ty able except charging prebis too very much such some few lot lots plus right now currently
  ll cheaper than ah cant can't place got skill optional lvl any1 anybody need needs needed]])
