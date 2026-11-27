-- Forever Marketplace - trade language: general words around an item name.
-- Data only. Sources and reasoning: docs/TRADE_LANGUAGE.md.
local _, ns = ...
ns.Lang = ns.Lang or {}

local Terms = {}
ns.Lang.Terms = Terms

local function set(words)
  local t = {}
  for w in words:gmatch("%S+") do t[w] = true end
  return t
end
ns.Lang.set = set

-- Words that never start or end an item name. Inside a name they are kept ("Bag of Tricks").
Terms.EDGE_NOISE = set([[lvl level pst me whisper msg message please pls plz cheap cheapest cheaper for at only just each ea
  my your some any a an asap now fast quick quickly thanks thx ty good great nice offer offers info more details
  mail can will also or best online here in if on with w hmu paying pay sale price prices per all got have i im
  is are it them these those this that and to tell need want wanted lots lot of bunch few several many stock
  stocks left still up obo neg negotiable deal deals discount bulk today tonight anyone someone who you u
  very super really too much well fair reasonable below above under than undercut under-cut interested
  selling buying trading sell buy trade new fresh crafted made by get yours come grab takes take link
  x stack stacks stk tell pm dm firm serious available min minimum max amount amounts total]])

-- Words that show a line is conversation, not a listing.
Terms.CHATTER = set([[lol lmao rofl haha hahaha xd kek lul jk omg wtf noob noobs scam scammer scammers ninja guys
  everyone people why because again never always really dont don't cant can't wont won't stop please]])

-- Words that name nothing in particular: never an item on their own ("selling stuff cheap").
Terms.GENERIC = set([[stuff things thing items item gear loot junk everything anything something goods wares
  lots misc various shit crap list inventory bank]])

-- Things players trade that are not one item: recognised as goods, never given an item id.
Terms.KNOWN_GOODS = set([[water food]])

-- Bracketed text that is a tag, never an item name: "[BoE]", "[OBO]", "[H]".
Terms.BRACKET_TAGS = set([[boe bop bou obo ono pst each stack stacks cheap neg negotiable firm sold reserved
  new price prices offer offers alliance horde recruiting lfg lfm trade general services wts wtb wtt lfw]])

-- Words that mark a tradeable thing even next to a profession word ("WTS enchanting mats").
Terms.ITEM_WORDS = { "mats", "materials", "recipe", "recipes", "pattern", "patterns", "plans", "schematic",
  "schematics", "formula", "formulas", "rod", "kit", "kits", "bag", "bags", "potion", "potions", "flask",
  "flasks", "elixir", "elixirs", "ore", "bar", "bars", "cloth", "leather", "herbs", "gems", "boe", "boes",
  "epic", "epics" }

-- Phrases after which the poster names what they want in return ("WTS [A] 180g or trade for [B]").
Terms.WANTS_IN_RETURN = { "or trade for", "or wtt for", "trade for", "in exchange for", "or swap for", "or trade" }
