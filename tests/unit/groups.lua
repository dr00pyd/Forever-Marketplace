-- Reading a chat line as a search for a group. The lines are from trade chat as it was said (2026-11).
local T = {}

local function parse(text)
  local ns = FM.ns or FM.load()
  return ns.GroupParser.parse(text)
end

local function group(text, kind)
  local g = parse(text)
  FM.ok(g ~= nil, "a search for a group: " .. text)
  FM.eq(g.kind, kind, "who is looking in: " .. text)
  return g
end

function T.a_group_looking_for_players()
  local g = group("LF tank Hall of thanes", "LFM")
  FM.eq(g.title, "The Hall of Thanes", "the place")
  FM.eq(g.category, "dungeon", "a dungeon")
  FM.eq(g.roles.tank, true, "a tank")
  FM.eq(g.roles.healer, nil, "nobody else")
  FM.eq(group("lf Tank for HOt last spot", "LFM").title, "The Hall of Thanes", "by its short name")
  g = group("LFM LBRS tank heal 1 dps gems HR. rest ffa", "LFM")
  FM.eq(g.title, "Lower Blackrock Spire", "LBRS")
  FM.ok(g.roles.tank and g.roles.healer and g.roles.dps, "all three roles")
  g = group("need 2 more for stockade", "LFM")
  FM.eq(g.need, 2, "how many")
  FM.eq(g.title, "Stormwind Stockade", "where")
  FM.eq(group("LF1M Tank for Gnomeregan", "LFM").need, 1, "LF1M")
  FM.eq(group("Need tank and healer for Stormwind Stockades", "LFM").roles.healer, true, "need ... for")
  FM.eq(group("looking for tank, stockades", "LFM").roles.tank, true, "looking for")
  FM.eq(group("need dps stocks", "LFM").title, "Stormwind Stockade", "a nickname")
  FM.eq(group("lfm heal Gnomregan", "LFM").title, "Gnomeregan", "a misspelling")
  g = group("LF Tank DM East 4/5, paying 33g per run", "LFM")
  FM.eq(g.title, "Dire Maul", "DM East is Dire Maul")
  FM.eq(g.have, 4, "four there")
  FM.eq(g.size, 5, "of five")
  FM.eq(group("LFM UBRS NEED 2 TANKS 1 HEAL AND DPS CLASS RUN", "LFM").title, "Upper Blackrock Spire", "UBRS")
  g = group("Onyxia chain LFM", "LFM")
  FM.eq(g.category, "raid", "a raid")
  FM.eq(group("LFM tank City of Dal?", "LFM").title, "City of Dalaran", "a question mark does not undo it")
end

function T.a_player_looking_for_a_group()
  FM.eq(group("LFG Hall of Thanes", "LFG").title, "The Hall of Thanes", "LFG")
  local g = group("DPS LFG HoT", "LFG")
  FM.eq(g.roles.dps, true, "the role offered")
  g = group("LFG stormgarde quests", "LFG")
  FM.eq(g.title, nil, "no place the addon knows: no name is made up")
  FM.eq(g.category, "other", "other")
  FM.eq(g.shown, "LFG stormgarde quests", "the line itself is shown")
  FM.eq(group("LFG Stockades dms", "LFG").title, "Stormwind Stockade", "'dms' could be two places and names neither")
end

function T.quests_from_links()
  local g = group("LFM |cffff2020|Hquest:652:0|h[Breaking the Keystone]|h|r 2/5", "LFM")
  FM.eq(g.title, "Breaking the Keystone", "the quest")
  FM.eq(g.category, "quest", "a quest")
  FM.eq(g.quests[1].id, 652, "its number")
  FM.eq(g.have, 2, "two there")
  FM.eq(g.shown, "LFM [Breaking the Keystone] 2/5", "shown without colour codes")
  g = group("lfg [[40] WANTED: Otto and Falconcrest (685)][[39] Ground to Keep (92867)][[39] WANTED: Marez Cowl (684)][[37] Stromgarde Badges (682)]", "LFG")
  FM.eq(#g.quests, 4, "four quests, as another addon writes them")
  FM.eq(g.quests[1].level, 40, "with their level")
  FM.eq(g.title, "WANTED: Otto and Falconcrest, Ground to Keep, WANTED: Marez Cowl +1", "three named, one counted")
  FM.eq(group("anyone for [[32] Morbent Fel (55)]?", "LFG").title, "Morbent Fel", "anyone for a quest")
  FM.eq(group("anyone up for |cffffff00|Hquest:228:0|h[Mor'Ladim]|h|r?", "LFG").title, "Mor'Ladim", "anyone up for")
  g = group("LFG |cffffff00|Hquest:228:0|h[Mor'Ladim]|h|r and |cff40c040|Hquest:253:0|h[Bride of the Embalmer]|h|r", "LFG")
  FM.eq(g.title, "Mor'Ladim, Bride of the Embalmer", "two quests")
  FM.eq(group("|cffffff00|Hquest:189:0|h[Bloodscalp Ears]|h|r anyone ?", "LFG").title, "Bloodscalp Ears", "a quest and 'anyone'")
  FM.eq(group("anyone [[43] Big Game Hunter (208)]", "LFG").title, "Big Game Hunter", "'anyone' and a quest")
  FM.eq(group("LF [[46] Mai'Zoth (206)]", "LFG").title, "Mai'Zoth", "LF and a quest")
  FM.eq(parse("|cffff8040|Hquest:205:0|h[Troll Witchery]|h|r"), nil, "a quest alone may just be shown")
  -- a word inside a quest's name is not what the poster says
  FM.eq(group("LFG |cffff2020|Hquest:1:0|h[Need a Tank]|h|r", "LFG").roles.tank, nil, "a name is a name")
end

function T.what_is_not_a_search_for_a_group()
  for _, text in ipairs({
    "anyone for morbent",
    "dont run in again XD",
    "how does lfg work?",
    "LF 300 Leatherworker",
    "anyone seen my cat",
    "<ROOMSERVICE> is recruiting! We're a chill, laid-back guild looking for more players to delve into dungeons and raids with.",
    "Crusaders of the Phoenix are looking for more players to build our raid team. Looking to raid Wed and Sunday 8ST - 11ST. Social/casual players also welcome.",
    "[I like Big BUFFS] is recruiting! We are a social & chill guild with room for both new and veteran players. Come hang out, level up, and run dungeons together! Whisper me",
    "EFN hleda nove cleny! Pratelska casual guilda s aktivnim Discordem (LFG, profese).",
    "WTS [Runecloth Bag] lfm",
    "LFG Hyjal Teleport (just go into inn)",
    "LFM Rogue to open [Thorium Lockbox] (225)",
    "LFM Rogue to open lockbox",
    "",
  }) do
    FM.eq(parse(text), nil, "not a group: " .. text)
  end
end

function T.quest_calls_in_a_questing_zone()
  FM.eq(group("[[46] Mai'Zoth (206)] ?", "LFG").category, "quest", "a quest and a question mark")
  FM.eq(parse("[[45] Stranglethorn Fever (348)]"), nil, "a quest alone is only shown")
  group("2 spots for big game hunter", "LFM")
  group("someone |cffff2020|Hquest:206:0|h[Mai'Zoth]|h|r ?", "LFG")
  group("someone up for [[40] Colonel Kurzen (202)] ?", "LFG")
  group("LMF [The Bloodsail Buccaneers] quest is to kill the 3 captain", "LFM")
  group("lfp |cffff2020|Hquest:8551:0|h[The Captain's Chest]|h|r", "LFG")
  group("paying 2g help for quest [[40] Cyclonian (1712)]", "LFG")
  local ns = FM.ns or FM.load()
  FM.eq(ns.ChatParser.parse("paying 2g help for quest [[40] Cyclonian (1712)]").isAd, false, "help is no goods")
  FM.eq(ns.ChatParser.parse("<Testguild> is recruiting! Looking for adventurers who like dungeon runs.").isAd,
    false, "a guild recruiting asks for no service")
end

return T
