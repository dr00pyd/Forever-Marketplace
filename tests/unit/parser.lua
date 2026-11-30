-- Parser behaviour that the corpora do not pin down field by field: confidence, context, never guessing.
local T = {}
local link = FM.link

local function parse(text)
  local ns = FM.ns or FM.load()
  return ns.ChatParser.parse(text), ns
end

local function one(text)
  local r = parse(text)
  FM.eq(#r.listings, 1, "one listing from: " .. text)
  return r.listings[1]
end

function T.every_field_has_its_own_confidence()
  local l = one("WTS 20x " .. link(12359, "Thorium Bar") .. " 12g/stack")
  FM.eq(l.conf.intent, 1, "intent")
  FM.eq(l.conf.item, 1, "item from a link")
  FM.eq(l.conf.price, 1, "price with a stated type")
  FM.eq(l.conf.quantity, 1, "quantity")
  FM.eq(l.confidence, 1, "overall = the weakest field")
  local t = one("selling thorium bars 12g")
  FM.eq(t.conf.intent, 0.9, "a plain word is a little less sure than an abbreviation")
  FM.eq(t.conf.item, 0.9, "name found in the item index")
  FM.eq(t.conf.price, 0.9, "price without a stated type")
  FM.eq(t.confidence, 0.9, "overall")
  local s = one("LFW Enchanting Crusader your mats + 10g")
  FM.eq(s.conf.service, 0.9, "service")
  FM.ok(s.conf.item == nil, "no item confidence when there is no item")
end

function T.item_id_only_from_a_link_or_an_exact_unique_name()
  FM.eq(one("WTS runecloth bag 5g").item_id, 14046, "exact name")
  FM.eq(one("WTS runecloth bags 5g").item_id, 14046, "plural of an exact name")
  FM.eq(one("WTS lotus 90g").item_id, 13468, "a nickname that means one item")
  local unknown = one("WTS runcloth bagg 5g")
  FM.eq(unknown.item_id, nil, "a misspelt name gets no id")
  FM.eq(unknown.item_name, "runcloth bagg", "and keeps the words as written")
  FM.eq(one("WTS arcanite 40g").item_id, nil, "an ambiguous nickname gets no id")
  FM.eq(one("WTS " .. link(999999, "Runecloth Bag") .. " 5g").item_id, 999999, "a link always wins over the index")
end

function T.a_price_is_never_guessed()
  FM.eq(one("WTS " .. link(1, "A") .. " 5").price_copper, nil, "a bare number")
  FM.eq(one("WTS " .. link(1, "A") .. " 15 each").price_copper, nil, "a bare number with 'each'")
  local r = parse("WTS " .. link(1, "A") .. " " .. link(2, "B") .. " 10g")
  FM.eq(r.listings[1].price_copper, nil, "one price after two items")
  FM.eq(r.listings[2].price_copper, nil, "one price after two items")
  FM.ok(r.listings[1].flags.price_ambiguous, "flagged")
  FM.ok(r.listings[1].confidence <= 0.6, "and marked unsure")
  local both = parse("WTS " .. link(1, "A") .. " and " .. link(2, "B") .. " 500g for both")
  FM.eq(both.listings[1].price_copper, nil, "a bundle price is no single item's price")
  FM.eq(both.listings[1].flags.bundle_price, 5000000, "but it is kept as the bundle price")
end

function T.comparison_prices_are_not_the_asking_price()
  FM.eq(one("WTS " .. link(1, "A") .. " 38g (ah is 42g)").price_copper, 380000, "ah is")
  FM.eq(one("WTS " .. link(1, "A") .. " 5g each, cheaper than AH (6g)").price_copper, 50000, "AH in brackets")
  FM.eq(one("WTS " .. link(1, "A") .. " 250g, paid 300g for it").price_copper, 2500000, "paid")
  FM.eq(one("WTS " .. link(1, "A") .. " paid 300g for it").price_copper, nil, "only a past price: no asking price")
end

function T.context_place_payment_and_terms()
  FM.eq(one("WTS port to IF 1g").location, "Ironforge", "destination")
  FM.eq(one("WTS " .. link(1, "A") .. " 5g, in SW").location, "Stormwind", "where")
  FM.eq(one("WTS " .. link(1, "A") .. " 5g if you want it").location, nil, "'if' is not Ironforge")
  FM.eq(one("WTB " .. link(1, "A") .. " 5g each, cod ok").payment_method, "COD", "payment")
  FM.eq(one("WTS " .. link(1, "A") .. " 250g firm").firm, true, "firm")
  FM.eq(one("WTS " .. link(1, "A") .. " 250g obo").negotiable, true, "negotiable")
  local either = one("LFW enchanting, your mats or mine, 5g")
  FM.eq(either.materials, "UNKNOWN", "either side can bring the materials: not one or the other")
  FM.ok(either.flags.materials_either, "flagged")
end

function T.short_abbreviations_match_whole_words_only()
  FM.eq(parse("the mobs in WPL hit hard").isAd, false, "'bs' inside 'mobs'")
  FM.eq(parse("WTS length of rope 5g").listings[1].profession, nil, "'eng' inside 'length'")
  FM.eq(one("WTS " .. link(1, "Wtsamulet") .. " 5g").type, "SELL", "one intent, not two")
  FM.eq(parse("lfg brd").isAd, false, "'lf' inside 'lfg'")
  FM.eq(parse("newts are weird").isAd, false, "'wts' inside a word")
end

function T.typing_slips_are_corrected_before_reading()
  FM.eq(one("sellin " .. link(1, "A") .. " 5g eahc").price_type, "UNIT", "sellin / eahc")
  FM.eq(one("LF enchnater for crusader, have matts").profession, "Enchanting", "enchnater")
  FM.eq(one("WTS sumon to BRM 2g").profession, "Summon", "sumon")
end

function T.other_languages_open_a_listing()
  FM.eq(one("VK " .. link(1, "A") .. " 5g").type, "SELL", "German: VK")
  FM.eq(one("Verkaufe " .. link(1, "A") .. " 5g").type, "SELL", "German: Verkaufe")
  FM.eq(one("Kaufe " .. link(1, "A") .. " 5g").type, "BUY", "German: Kaufe")
  FM.eq(one("vends " .. link(1, "A") .. " 5g").type, "SELL", "French: vends")
  FM.eq(one("suche " .. link(1, "A")).type, "BUY", "German: suche + item")
end

function T.stk_does_not_decide_the_price_type()
  FM.eq(one("WTS " .. link(1, "A") .. " 5g/stk").price_type, "UNSPECIFIED", "stack or Stueck: not decided")
  FM.eq(one("WTS " .. link(1, "A") .. " 5g/stack").price_type, "STACK", "stack")
end

function T.review_flag_marks_what_a_developer_should_look_at()
  local r, ns = parse("wts 5g 6g 7g what is this")
  FM.eq(ns.ChatParser.needsReview(r), true, "trade word but nothing readable")
  FM.eq(ns.ChatParser.needsReview(parse("hello everyone")), false, "ordinary chat")
  FM.eq(ns.ChatParser.needsReview(parse("WTS " .. link(1, "A") .. " 5g each")), false, "a clear listing")
  FM.eq(ns.ChatParser.needsReview(parse("WTS " .. link(1, "A") .. " " .. link(2, "B") .. " 10g")), true, "unclear price")
end

-- every byte sequence the parser returns must be whole UTF-8 characters
local function wholeUtf8(s)
  local i = 1
  while i <= #s do
    local b = s:byte(i)
    local n = (b < 128 and 1) or (b >= 240 and 4) or (b >= 224 and 3) or (b >= 192 and 2) or 0
    if n == 0 then return false end
    for k = 1, n - 1 do
      local c = s:byte(i + k)
      if not c or c < 128 or c >= 192 then return false end
    end
    i = i + n
  end
  return true
end

function T.bullets_and_accented_letters_stay_whole()
  -- seen in the game 2026-11-26: bullets between enchants left half a character in the service text
  local l = one("LFW - Enchanting. Fiery wep \226\128\162 Revelation, etc \226\128\162 8% Speed \226\128\162 Lotus Claw \226\128\162 9 Agi Wrist \226\128\162 16SP Wrist \226\128\162 15 Str Gloves \226\128\162 Your mats, tips appreciated.")
  FM.eq(l.profession, "Enchanting", "profession")
  FM.eq(wholeUtf8(l.service or ""), true, "service text is whole characters")
  FM.eq((l.service or ""):find("[\128-\255]"), nil, "no bullet bytes left in the service text")
  FM.eq(one("s\195\164ljer j\195\164rnmalm 2g").item_name, "j\195\164rnmalm", "Swedish letters kept")
  FM.eq(one("WTS [\208\167\208\181\209\128\208\189\209\139\208\185 \208\187\208\190\209\130\208\190\209\129] 50g").price_copper,
    500000, "a name without any ASCII letter is still a name")
  local long = one("LFW Enchanting " .. string.rep("\195\164\195\182", 60))
  FM.eq(wholeUtf8(long.service or ""), true, "a long accented text is cut between characters")
end

function T.a_named_service_and_a_wanted_transmute()
  local l = one("Summon Service to (Desolace-Tanaris-Moonglade) 2G per")
  FM.eq(l.type, "SERVICE_OFFER", "service named first")
  FM.eq(l.profession, "Summon", "summon")
  FM.eq(l.price_copper, 20000, "2g")
  FM.eq(parse("summon service is down again").isAd, false, "a remark is not an offer")
  FM.eq(parse("portal to SW pls 2g").isAd, false, "no service word: not read as an offer")
  FM.eq(one("WTB arcanite bar transmute").type, "SERVICE_REQUEST", "the transmute is wanted, not the bar")
  FM.eq(one("WTB arcanite bar transmute").profession, "Alchemy", "alchemy")
  FM.eq(one("WTB recipe: transmute arcanite").type, "BUY", "the recipe is an item")
end

-- from the real lines of 2026-11-26 (batch 4), with the counter-examples that must stay unread
function T.questions_to_anyone_and_enchants_by_name()
  FM.eq(one("any gadgetzan summoner").profession, "Summon", "any ... summoner")
  FM.eq(one("anyone unlock " .. link(1, "Iron Lockbox") .. " please").profession, "Lockpicking", "anyone unlock")
  FM.eq(parse("anyone seen the new patch notes").isAd, false, "a question to anyone, nothing to trade")
  FM.eq(parse("can someone tell me what level 30 cooking skill gives").isAd, false, "asks for an answer")
  FM.eq(parse("anyone know where the enchanting trainer is").isAd, false, "asks for an answer")
  FM.eq(one("LF Revelation").profession, "Enchanting", "an enchant by its name")
  FM.eq(one("LF +3 Stats on chest").profession, "Enchanting", "a bonus and its slot")
  FM.eq(parse("LF crusader strike trainer").isAd, false, "not the enchant")
  FM.eq(parse("need recovery time").isAd, false, "not the enchant")
  FM.eq(parse("LF 2 more for strat +5 on chest lol").isAd, false, "a group search")
end

function T.service_signs_crafting_wishes_and_free_crafters()
  local l = one("Testchar Testson's Enchanting Service! All necklace enchants available. Bring your mats, tips appreciated. Whisper me!")
  FM.eq(l.type, "SERVICE_OFFER", "a sign: the craft, then Service")
  FM.eq(l.materials, "CUSTOMER", "bring your mats")
  FM.eq(one("Blacksmithing services: Arcanite Rod, Iron Counterweight! Tips welcome.").profession, "Blacksmithing", "services:")
  FM.eq(parse("the enchanting service here is terrible").isAd, false, "a remark without a term of the deal")
  FM.eq(one("LF " .. link(1, "Dawn Armor") .. " i have mats").type, "SERVICE_REQUEST", "wants it made")
  FM.eq(one("LF " .. link(1, "Dawn Armor")).type, "BUY", "without the materials it is a buy request")
  FM.eq(one("Any free Enchanter plz ?").price_copper, nil, "free describes the person")
  FM.eq(one("LFW enchanting, free with your mats").price_copper, 0, "free as the price")
end

function T.a_typed_recipe_name_finds_its_item()
  FM.eq(one("WTS Recipe: Transmute Arcanite 50g").item_id, 12958, "colon typed")
  FM.eq(one("WTS plan arcanite reaper").item_id, 12838, "no colon, singular")
  FM.eq(one("WTS recipe for something unknown 5g").item_id, nil, "an unknown name gets no id")
end

-- from the real lines of 2026-11-26 (batch 5), with the counter-examples that must stay unread
function T.class_signs_free_enchants_and_lf_work()
  local sign = parse("MAGE SERVICE - Portals, 55 LVL water, [Enchanting] /[Tailoring] for tips")
  FM.eq(#sign.listings, 4, "a class sign: portal, enchanting, tailoring, and the water as goods")
  FM.eq(sign.listings[4].item_name, "mage water", "the water")
  FM.eq(sign.listings[4].price_copper, nil, "with no price taken over")
  FM.eq(sign.listings[1].type, "SERVICE_OFFER", "a sign is an offer")
  FM.eq(parse("customer service here sucks, enchanting for tips my ass").isAd, false, "not a sign")
  local free = one("FREE FIERY WEAPON ENCHANT in Stormwind! Bring your own mats (2x Small Radiant Shard"
    .. " + 1x Essence of Fire). NO TIPS NEEDED! PST!")
  FM.eq(free.profession, "Enchanting", "free, words before the craft")
  FM.eq(free.price_copper, 0, "free")
  FM.eq(free.service, "FIERY WEAPON", "the list of materials is not the service")
  FM.eq(parse("free fiery weapon enchant drops from the event, pst if you know more").isAd, false,
    "no word about materials")
  FM.eq(parse("wts my body for 200g").isAd, false, "a joke: my ...")
  FM.eq(parse("Selling my own grandmother for 200g").isAd, false, "a joke: my own ...")
  FM.eq(parse("wtb my grandmother back").isAd, false, "a joke: my ... back")
  FM.eq(parse("you sell the items, 1g i buy it from you").isAd, false, "talk about a deal")
  FM.eq(one("selling " .. link(2589, "Linen Cloth") .. " 1g, you buy 20 you get a discount").item_id, 2589,
    "a real offer with talk after it")
  FM.eq(one("wts my " .. link(12640, "Lionheart Helm") .. " 400g").item_id, 12640, "a linked item of mine is goods")
  FM.eq(one("wts my arcanite bar 30g").price_copper, 300000, "a known item of mine is goods")
  local work = one("Armorsmith able to make [Blacksmithing: Lionheart Helm] lf work")
  FM.eq(work.type, "SERVICE_OFFER", "lf work written out")
  FM.eq(work.profession, "Blacksmithing", "lf work written out")
end

-- from the real lines of 2026-11-26 (batch 7), with the counter-examples that must stay unread
function T.put_on_bonuses_being_there_and_real_money()
  local spurs = one("WTB Mithril sputs application")
  FM.eq(spurs.type, "SERVICE_REQUEST", "to have them put on")
  FM.eq(spurs.profession, "Blacksmithing", "by a blacksmith")
  FM.eq(one("WTB mithril spurs 5g").type, "BUY", "the spurs themselves are goods")
  FM.eq(one("wtb agi on gloves").profession, "Enchanting", "a bonus on a slot")
  FM.eq(one("wtb gloves of agility 5g").type, "BUY", "an item with a bonus in its name is goods")
  FM.eq(one("can any mage zap me to IF ?").profession, "Portal", "zap")
  FM.eq(one("any mage here for porting me to Darnassus for 1g?").price_copper, 10000, "porting, with its price")
  FM.eq(one("Searchin for a tailor 300 to put a loom outside SW i can provide the loom").profession, "Tailoring",
    "searchin for")
  local ENCH = "|cffffd000|Htrade:Player-0-00000000:13920:333|h[Enchanting]|h|r"
  local there = one(ENCH .. " in SW at the moment, neck enchants, Revelation and Recovery for weapon and many more.")
  FM.eq(there.type, "SERVICE_OFFER", "a profession link and being there")
  local asking = parse("any enchanter in SW at the moment?")
  FM.ok(not asking.isAd or asking.listings[1].type == "SERVICE_REQUEST", "asking is never an offer")
  local rogue = one("Locked chests? No problem! Rogue available for lockpicking! Bring me your boxes and chests, "
    .. "and I'll unlock them for you. Whisper me! I'm in SW and tips are welcome :)")
  FM.eq(rogue.type, "SERVICE_OFFER", "an offer that opens with a question")
  FM.eq(rogue.profession, "Lockpicking", "lockpicking")
  FM.eq(parse("no enchanter available at the moment, whisper me if you find one, will tip").isAd, false, "nobody is there")
  local premium = one("Premium enchanting for all your needs! Crusader, Insight, Revelation, Recovery and more. "
    .. "Just bring your mats, tips are greatly appreciated. Take a look " .. ENCH)
  FM.eq(premium.type, "SERVICE_OFFER", "a slogan is not a need")
  FM.eq(premium.materials, "CUSTOMER", "the customer's materials")
  local smith = parse("Blacksmith LFW - can craft [Blacksmithing: Lionheart Helm] & [Blacksmithing: Stalwart Helm] - /w me!")
  FM.eq(#smith.listings, 1, "the same craft twice is one listing")
  FM.eq(#parse("LFW [Enchanting] crusader 5g / Ports 50s").listings, 2, "two crafts are two listings")
  FM.eq(parse("WTB Ferrari 10 euro").isAd, false, "real money")
  local cd = one("WTB Transmute " .. link(12360, "Arcanite Bar") .. " 15g")
  FM.eq(cd.type, "SERVICE_REQUEST", "the transmute is wanted, not the bar")
  FM.eq(cd.price_copper, 150000, "and the price is for the transmute")
  FM.eq(one("WTB " .. link(12360, "Arcanite Bar") .. " 15g").type, "BUY", "the bar alone is goods")
  FM.eq(one("WTB " .. link(12360, "Arcanite Bar") .. " 15g").price_copper, 150000, "gold is gold")
end

-- from the chat lines pasted on 2026-11-26 (evening), with the counter-examples that must stay as they were
function T.boxes_to_open_shop_signs_and_more_jokes()
  local box = one("LF " .. link(5758, "Mithril Lockbox") .. " open")
  FM.eq(box.type, "SERVICE_REQUEST", "to have the box opened")
  FM.eq(box.profession, "Lockpicking", "by a rogue")
  FM.eq(one("WTB " .. link(5758, "Mithril Lockbox") .. " 2g").type, "BUY", "buying a box is buying a box")
  local thief = one("professional thief opening all boxes with 300 lockpicking")
  FM.eq(thief.type, "SERVICE_OFFER", "a skill number and what is done with it")
  FM.eq(parse("is 300 lockpicking enough for the boxes in BRD").isAd, false, "a question about the skill")
  local shop = parse("Testchar's Emporium, 300 Ench+Tailor: Crusader, +4 Stats, Fiery, all Merchant enchants. "
    .. "Loom for fee. Mats+tip. [Enchanting] /w inv")
  FM.eq(shop.isAd, true, "a shop sign with mats+tip")
  FM.eq(shop.listings[1].type, "SERVICE_OFFER", "an offer")
  FM.eq(shop.listings[1].service, "Crusader, Fiery", "the enchants named are shown for Enchanting")
  FM.eq(shop.listings[2].profession, "Tailoring", "the second craft")
  FM.eq(shop.listings[2].service, nil, "and nothing is pinned on the other craft")
  FM.eq(parse("selling feet pics for 150g").isAd, false, "not goods of this game")
  FM.eq(one("selling " .. link(2589, "Linen Cloth") .. " 1g").type, "SELL", "goods are goods")
end

-- from the chat lines pasted on 2026-11-26 (late evening). The first three guard a mistake of 0.4.1-0.4.3:
-- every request that began with "I need" had stopped being read.
function T.i_need_is_a_request_and_talk_is_talk()
  FM.eq(one("i need a portal to SW").profession, "Portal", "I need a portal")
  FM.eq(one("I need an enchanter for crusader").profession, "Enchanting", "I need an enchanter")
  FM.eq(parse("you sell the items, 1g i buy it from you").isAd, false, "talk about a deal stays talk")
  FM.eq(parse("wish i could help, we need lockpickers!").isAd, false, "we need ...: talk")
  FM.eq(parse("i need 100g for mount").isAd, false, "a wish for gold is not a listing")
  local bag = one("WTB sleeping bag summon service")
  FM.eq(bag.type, "SERVICE_REQUEST", "called a service")
  FM.eq(bag.profession, "Summon", "a summon")
  local cd = one("WTB " .. link(12360, "Arcanite Bar") .. " cooldown, /w me price")
  FM.eq(cd.type, "SERVICE_REQUEST", "the cooldown, not the bar")
  FM.eq(cd.profession, "Alchemy", "alchemy")
  local free = one("Lock picking level 144, opening for free, just want to level up lock picking skill")
  FM.eq(free.type, "SERVICE_OFFER", "opening for free")
  FM.eq(free.price_copper, 0, "free")
  FM.eq(one("LF 55 mage wata").type, "BUY", "water asked for by name")
  FM.eq(parse("looking for water elementals in the barrens").isAd, false, "not that water")
end

-- from the chat logs pasted in the night of 2026-11-26, with counter-examples
function T.prices_in_passing_crafting_offers_and_things_put_on()
  local ENCH = "|cffffd000|Htrade:Player-0-00000000:13920:333|h[Enchanting]|h|r"
  local CRUS = "|cffffd000|Henchant:20034|h[Enchanting: Enchant Weapon - Crusader]|h|r"
  local ex = one("LFW " .. ENCH .. " - Have all the prebis enchants, your mats, tips are welcome. Except for "
    .. CRUS .. " - charging 5G")
  FM.eq(ex.price_copper, nil, "the price of one enchant is not the price of the listing")
  FM.eq(ex.flags.price_ambiguous, true, "and the listing says the price is unclear")
  FM.eq(one("LFW " .. ENCH .. " crusader 5g").price_copper, 50000, "a plain fee is a fee")
  local cost = one("SW - Fiery Weapon enchant (40 Fire dmg proc)! Mats: 2x Small Radiant Shard + 1x Essence of Fire "
    .. "(about 2.3g total on AH). NO TIPS needed! Help me level my enchanting skill! /w me!")
  FM.eq(cost.type, "SERVICE_OFFER", "no tips needed, with the craft and a way to get in touch")
  FM.eq(cost.price_copper, nil, "what the materials cost is not the price")
  FM.eq(parse("no tips needed in this guild, we share enchanting mats, pst").isAd, false, "guild talk")
  local make = one("WTS " .. link(12777, "Sageblade") .. " Your mats!")
  FM.eq(make.type, "SERVICE_OFFER", "selling with your mats is offering to make it")
  FM.eq(make.materials, "CUSTOMER", "the customer's materials")
  FM.eq(one("WTS " .. link(12777, "Sageblade") .. " 300g").type, "SELL", "selling it is selling it")
  FM.eq(one("WTB" .. link(12777, "Sageblade") .. " CRAFT").type, "SERVICE_REQUEST", "wants it made")
  local spurs = one("attaching " .. link(7969, "Mithril Spurs") .. " for free in IF (tips appreciated ofc <3)")
  FM.eq(spurs.type, "SERVICE_OFFER", "attaching is offering")
  FM.eq(spurs.profession, "Blacksmithing", "a blacksmith puts spurs on")
  FM.eq(spurs.price_copper, nil, "free with tips is not a stated price")
  FM.eq(one("Fiery Weapon enchant! NO TIPS needed! FLW /w me!").type, "SERVICE_OFFER", "FLW is a mistyped LFW")
end

-- from the third chat log of the night of 2026-11-26
function T.more_talk_more_jokes_and_boxes()
  FM.eq(parse("Testchar, what are you gonna do if i dont buy your LW? explode on me?").isAd, false, "not buying")
  FM.eq(parse("Buying WoW GF, must have " .. link(7974, "Zesty Clam Meat")).isAd, false, "a joke, whatever it links")
  FM.eq(parse("Selling WoW BF, Have " .. link(11288, "Greater Magic Wand")).isAd, false, "the answer to the joke")
  FM.eq(one("WTS " .. link(11288, "Greater Magic Wand") .. " 2g").type, "SELL", "the wand alone is goods")
  local spurs = parse("LF Blacksmith needs to put my " .. link(7969, "Mithril Spurs") .. " in my boots")
  FM.eq(#spurs.listings, 1, "one request, not a request and a purchase")
  FM.eq(spurs.listings[1].profession, "Blacksmithing", "for a blacksmith")
  FM.eq(one(link(4638, "Reinforced Steel Lockbox") .. "any rog can open it?").profession, "Lockpicking", "rog")
  FM.eq(one("can any1 open " .. link(4634, "Strong Iron Lockbox")).profession, "Lockpicking", "any1")
  FM.eq(one("i need a portal to SW").profession, "Portal", "I need a portal is still a request")
  FM.eq(one("need to buy " .. link(2589, "Linen Cloth") .. " 1g").type, "BUY", "need to buy is buying")
end

-- from the fourth chat log of the night of 2026-11-26
function T.prices_with_extras_cooldowns_for_sale_and_asking_for_money()
  local staff = one("WTS " .. link(873, "Staff of Jordan") .. " 3 gold + kiss + unimaginable debauchery")
  FM.eq(staff.item_id, 873, "the staff is for sale")
  FM.eq(staff.price_copper, nil, "3 gold plus something else is not the price")
  FM.eq(one("WTS " .. link(873, "Staff of Jordan") .. " 300g").price_copper, 3000000, "a plain price is a price")
  FM.eq(one("LFW enchanting crusader 5g + tip").price_copper, 50000, "a fee plus tip is a fee")
  local cd = one("WTS " .. link(12360, "Arcanite Bar") .. " CD")
  FM.eq(cd.type, "SERVICE_OFFER", "the cooldown is offered, not the bar")
  FM.eq(cd.profession, "Alchemy", "alchemy")
  local beg = parse("hey guys dare to ask, but anybody got 3 silver for me (new cooking recipe)")
  FM.eq(beg.isAd, false, "asking for money is not a request for a cook")
  local any = parse("Selling portals from any city to any other city - no pay no portal")
  FM.eq(#any.listings, 1, "one offer, and no request made out of the word any")
  FM.eq(any.listings[1].type, "SERVICE_OFFER", "an offer")
  FM.eq(one("any enchanter in IF?").type, "SERVICE_REQUEST", "any at the start still asks")
  FM.eq(one("can i get a portal please? i'm next to the deeprun tram").profession, "Portal", "can I get")
  local two = parse("PORTAL services! From SW to IF 50s; From IF to SW 70s")
  FM.eq(#two.listings, 2, "two portals, two prices")
  FM.eq(two.listings[1].price_copper, 5000, "the first with its own price")
  FM.eq(two.listings[2].price_copper, 7000, "the second with its own")
end

-- from the first chat log after 0.5.0 (2026-11-27)
function T.measures_mockery_and_quoted_words()
  local mage = parse("Selling Mage-Services: I'll teleport you to Stormwind, Darnassus, Ironforge for 1g - "
    .. "Selling lvl 55[4k] Water(6 Stacks 1g) /w me :)")
  for _, l in ipairs(mage.listings) do
    FM.ok((l.price_copper or 0) <= 10000, "4k is the size of the water, never a price of 4000 gold")
    FM.ok(l.item_name ~= "lvl", "and lvl is not something for sale")
  end
  FM.eq(mage.listings[1].profession, "Portal", "the portals are offered")
  FM.eq(one("WTS " .. link(873, "Staff of Jordan") .. " 4k").price_copper, 40000000, "4k after an item is still 4000 gold")
  FM.eq(parse("WtB aRcAnItE cD 15g").isAd, false, "mocking capitals")
  FM.eq(one("WTB ARCANITE CD 15g").price_copper, 150000, "the real one is read")
  FM.eq(one("Wtb Arcanite Cd 15g").price_copper, 150000, "ordinary capitals are ordinary")
  FM.eq(parse('We get it, you "WTB ARCANITE CD 15g"').isAd, false, "quoting somebody is not trading")
  FM.eq(one('"WTB ARCANITE CD 15g"').price_copper, 150000, "a whole message in quotes is still a message")
  FM.eq(one('LFW enchanting crusader 5g "/w inv" for auto invite').price_copper, 50000, "quotes after the offer")
  local rp = one("The arcane whispers to those who listen... A wandering enchanter, I weave magic into your "
    .. "weapons and armor. Your materials, my craft. Whisper me before I move on!")
  FM.eq(rp.type, "SERVICE_OFFER", "an offer told as a story")
  FM.eq(rp.materials, "CUSTOMER", "the customer's materials")
end

-- from the second chat log after 0.5.0 (2026-11-27)
function T.price_lists_named_services_and_my_mats()
  local list = parse("LFW (Your mats) Crusader(12g), OH Wisdom(5g), 9Int Bracers (5g), All Neck enchants(3g), "
    .. "FieryWeapon(2g)")
  FM.ok(#list.listings >= 4, "a price list gives one listing per entry")
  local byPrice = {}
  for _, l in ipairs(list.listings) do
    FM.eq(l.profession, "Enchanting", "every entry is the enchanter's, also those before the craft is named")
    FM.eq(l.materials, "CUSTOMER", "the customer's materials")
    byPrice[l.service or "?"] = l.price_copper
  end
  FM.eq(byPrice["Crusader"], 120000, "each entry keeps its own price")
  FM.eq(byPrice["FieryWeapon"], 20000, "the last one too")
  local known = parse("LFW Crusader 12g, Fiery 2g")
  FM.eq(known.listings[1] and known.listings[1].profession, "Enchanting", "a list of known enchants is an enchanter's list")
  local unlock = one("Unlocking all lockboxes - tips appreciated :) - IRONFORGE ONLY! - Pm for invite.")
  FM.eq(unlock.type, "SERVICE_OFFER", "a service named first, with tips and a way to get in touch")
  FM.eq(unlock.profession, "Lockpicking", "lockpicking")
  FM.eq(parse("unlocking the gate needs a key, pm me if you know where it drops, will tip").isAd, false, "not an offer")
  FM.eq(one("LF 25 AGI on 2h my mats + tip").materials, "CUSTOMER", "my mats are mine, whatever follows")
  FM.eq(one("LFW enchanting, mats + tip").materials, "CUSTOMER", "an offer: mats + tip are the customer's")
  FM.eq(one("can a mage help me with a darna port please?").profession, "Portal", "can a mage ...")
  FM.eq(parse("can a warrior tank this dungeon?").isAd, false, "a question about the game")
end

-- from the chat log after 0.5.1 (2026-11-27)
function T.paying_first_gifts_and_free_lockpicking()
  local pay = one("Paying 1g for a portal to IF, anyone?")
  FM.eq(pay.type, "SERVICE_REQUEST", "paying, at the start, asks")
  FM.eq(pay.profession, "Portal", "for a portal")
  FM.eq(pay.price_copper, 10000, "at 1g")
  local later = parse("LF enchanter for crusader, paying 5g")
  FM.eq(#later.listings, 1, "paying later in the line is the price of the same request")
  FM.eq(later.listings[1].price_copper, 50000, "and the price stays with it")
  local gift = one("1 x Free " .. link(5571, "Small Silk Pack") .. " available :)")
  FM.eq(gift.type, "SELL", "a linked item given away is on offer")
  FM.eq(gift.price_copper, 0, "for nothing")
  FM.eq(parse("is " .. link(5571, "Small Silk Pack") .. " available for free anywhere?").isAd, false, "a question")
  local pick = one("LVL145 lockpick, doing it for free, just want to level up the skill")
  FM.eq(pick.type, "SERVICE_OFFER", "doing it for free")
  FM.eq(pick.price_copper, 0, "free")
end

-- from 1156 collected lines (batch 8, 2026-11-28)
function T.amounts_doing_offers_and_crafted_things()
  local crystal = one("wts " .. link(12363, "Arcane Crystal") .. " x 5 - 65g")
  FM.eq(crystal.price_copper, 650000, "x 5 is the amount; 65g is the price, not a range from 5g")
  FM.eq(one("WTS " .. link(12363, "Arcane Crystal") .. " 5-6g").price_max, 60000, "a real range is still a range")
  for _, line in ipairs({ "Opening all lockboxes!", "OPENING LOCKBOXES IN IF", "rogue opening lockboxes up to lvl 150",
      "Opening lockboxes in SW free of charge" }) do
    local l = one(line)
    FM.eq(l.type, "SERVICE_OFFER", line)
    FM.eq(l.profession, "Lockpicking", line)
  end
  FM.eq(parse("unlocking the gate needs a key, pm me if you know where it drops, will tip").isAd, false, "nothing named")
  FM.eq(parse("anyone opening boxes?").listings[1] == nil or parse("anyone opening boxes?").listings[1].type ~= "SERVICE_OFFER",
    true, "a question is never an offer")
  local open = one("Lockbox Opening Service - Max skill - Opening ANY lockbox in Stormwind, tips appreciated")
  FM.eq(open.type, "SERVICE_OFFER", "any after opening is what is offered")
  FM.eq(one("Opening Portals to Stormwind, Ironforge or Darnassus! Tips welcome").profession, "Portal", "portals")
  local shield = one("Enchant shield +9 stamina for 50 silver dm me!")
  FM.eq(shield.type, "SERVICE_OFFER", "an enchant named first, with a way to get in touch")
  FM.eq(shield.price_copper, 5000, "and its price")
  FM.eq(one("FIERY WEAPON on your weapon 5 gold dm me!").profession, "Enchanting", "an enchant by name first")
  FM.eq(one("FREE [Enchanting: Enchant Cloak - Superior Defense] got 5.").price_copper, 0, "free, with the recipe")
  FM.eq(one("anyone can craft thorium shield spike ? i will pay 1 gold").type, "SERVICE_REQUEST", "anyone can craft asks")
  FM.eq(one("anyone can craft thorium shield spike ? i will pay 1 gold").profession, "Blacksmithing", "the thing names the craft")
  FM.eq(one("WTB" .. link(22383, "Sageblade") .. " CRAFT").profession, "Blacksmithing", "Sageblade is smithed")
  FM.eq(one("LOCKPICKER LF!!!!!!").profession, "Lockpicking", "LF at the end")
  FM.eq(one("LF CRUSADER ENC").profession, "Enchanting", "enc for enchant")
  FM.eq(one("LF greater agility gloves").profession, "Enchanting", "a bonus right before the slot")
  FM.eq(one("anyone with 25 agility on wep?").profession, "Enchanting", "anyone with a bonus on a slot")
  FM.eq(one("WTB sleeping bag summons").profession, "Summon", "a summon is never goods")
  FM.eq(one("lfw weap: fiery, insight, recovery, revelation. you mats and tips.").profession, "Enchanting",
    "a list of known enchants is an enchanter's")
end

-- from 301 collected lines (batch 9, 2026-11-28)
local ENCHANTING = "|cffffd000|Htrade:Player-0-00000000:13920:333|h[Enchanting]|h|r"
function T.own_craft_links_rogues_here_and_prices_talked_about()
  -- the game lets a player link only their own craft: that link is an offer
  local can = one(ENCHANTING .. " @SW. Can do: Fiery, Revelation, Recovery, Insight and more.")
  FM.eq(can.type, "SERVICE_OFFER", "own craft link with what is on offer")
  FM.eq(can.profession, "Enchanting", "its craft")
  FM.eq(one(ENCHANTING .. " Chest: +8 Int || Gloves: +7 Str/Agi || 2H: +25 Agi -- tips welcome!").type, "SERVICE_OFFER",
    "own craft link with a list of bonuses")
  local free = one("COME GET YOUR FIERY WEAPON HERE, YOUR MATS = FREE " .. ENCHANTING)
  FM.eq(free.price_copper, 0, "free")
  FM.eq(free.materials, "CUSTOMER", "your mats")
  FM.eq(parse(ENCHANTING .. " is so expensive to level lol").isAd, false, "a remark about one's own craft")
  FM.eq(parse(ENCHANTING .. " where is the trainer?").isAd, false, "a question about one's own craft")
  FM.eq(parse("[Enchanting] is so expensive to level lol").isAd, false, "typed brackets are no link")
  -- a rogue who is here, with the boxes and a term of the deal
  local rogue = one("GOT UNOPENED LOCKBOXES? YOUR FRIENDLY NEIGHBOURHOOD ROGUE IS HERE TO HELP! TIPS APPRECIATED <3")
  FM.eq(rogue.type, "SERVICE_OFFER", "the question is put to the customer")
  FM.eq(rogue.profession, "Lockpicking", "rogue and boxes")
  local anyRogue = parse("any rogue here to open lockboxes? tips")
  FM.ok(not anyRogue.listings[1] or anyRogue.listings[1].type ~= "SERVICE_OFFER", "asking for a rogue is no offer")
  local box = one("rogue that can open a " .. link(4636, "Strong Iron Lockbox") .. "?")
  FM.eq(box.type, "SERVICE_REQUEST", "who is wanted and what they should do")
  FM.eq(box.profession, "Lockpicking", "opening a box")
  -- a price talked about is no listing; with a link it still is
  FM.eq(parse("If people buy it for 90g, it's worth 90g").isAd, false, "buy it for")
  FM.eq(parse("just sus of someone trying to buy it for 75g lmaow").isAd, false, "trying to buy it")
  FM.eq(parse("someone has bought out the market ... its been selling at 45g all week").isAd, false, "been selling at")
  FM.eq(one("selling " .. link(12360, "Arcanite Bar") .. " at 45g").price_copper, 450000, "a linked item at a price")
  -- the rest
  local tailor = parse("LF tailor that can craft red mageweave bags 14 slot ones")
  FM.eq(#tailor.listings, 1, "'that can craft' describes who is asked for")
  FM.eq(tailor.listings[1].type, "SERVICE_REQUEST", "a request")
  FM.eq(one("LF enchanter [my Mats]  bracer+7 agi").materials, "CUSTOMER", "[my Mats] in brackets")
  FM.eq(one("enchanting |cffffd000|Henchant:20034|h[Enchanting: Enchant Weapon - Crusader]|h|r your mats or ~30g + tips welcome")
    .price_copper, nil, "the price of the other way is not the price")
  FM.eq(one("LFW enchanting, your mats or mine, 5g").price_copper, nil, "either way and one price: not known which")
  FM.eq(one("LFW enchanting, your mats, 5g").price_copper, 50000, "one way and one price")
  local sum = one("Sum service to (Eastern Plag-Tanaris-Winterspring-Bootybay) 3g per sum")
  FM.eq(sum.profession, "Summon", "sum")
  FM.eq(sum.price_copper, 30000, "per sum")
  FM.eq(one("LF Enhcanter in Ironforge").profession, "Enchanting", "a misspelling")
  FM.eq(one("looking portal IF to Darnassus, can come to SW if needed").type, "SERVICE_REQUEST", "looking without for")
  FM.eq(parse("Guild <Express Help> Looking  players for Leveling 1-60, Professions and Dungeon & Raid runs!").isAd,
    false, "recruiting")
  FM.eq(one("any mages selling portal to darnassus from IF?").type, "SERVICE_REQUEST", "any mages selling ...?")
end

-- from 92 collected lines (batch 10, 2026-11-29)
function T.plus_gold_extras_in_brackets_and_a_remark_after_a_dash()
  local helm = one("crafting " .. link(12429, "Stalwart Helm") .. " your mats +25g (5g for master forge)")
  FM.eq(helm.price_copper, 250000, "+25g is the price; the bracketed 5g is for something besides")
  FM.eq(helm.materials, "CUSTOMER", "your mats")
  FM.eq(one("LFW enchanting +15 agi on 2h, your mats").price_copper, nil, "+15 agi is a bonus, not money")
  FM.eq(one("LFW enchanting, your mats + 5g tip").price_copper, 50000, "an amount after a plus with spaces")
  local shield = one("WTS Skullflame shield - better price than in AH")
  FM.eq(shield.type, "SELL", "the name, then a remark after a dash")
  FM.eq(shield.item_name:lower(), "skullflame shield", "the remark is not part of the name")
  FM.eq(shield.price_copper, nil, "and no price")
  FM.eq(one("WTS Enchant Cloak - Lesser Agility formula 5g").item_name:lower():find("lesser agility", 1, true) ~= nil,
    true, "a short name with a dash in it stays whole")
  FM.eq(one("WTS Poral to SW, IF 1g").profession, "Portal", "a misspelling")
  FM.eq(one("LF Transmuter").profession, "Alchemy", "a transmuter is an alchemist")
  FM.eq(one("LF leather worker for devilsaur set").profession, "Leatherworking", "leather worker in two words")
end

function T.offers_put_to_the_customer_water_beside_portals_and_a_recipe_alone()
  local FIERY = "|cffffd000|Henchant:13898|h[Enchanting: Enchant Weapon - Fiery Weapon]|h|r"
  -- a recipe held up and nothing else said
  local alone = one(FIERY)
  FM.eq(alone.type, "SERVICE_OFFER", "a recipe alone is what its owner does")
  FM.eq(alone.profession, "Enchanting", "of its craft")
  FM.eq(parse(FIERY .. " lol").isAd, false, "with a remark it is talk")
  FM.eq(parse("thx for " .. FIERY).isAd, false, "and so is thanks for one")
  FM.eq(parse(link(14046, "Runecloth Bag")).isAd, false, "an item alone is not an offer: it may be shown, not sold")
  -- the question is put to the customer
  FM.eq(one("need port?").type, "SERVICE_OFFER", "'need port?' is asked by the one who makes them")
  FM.eq(one("need port to IF").type, "SERVICE_REQUEST", "without the question it is a need")
  FM.eq(one("need a port to Darnassus? anyone").type, "SERVICE_REQUEST", "a longer question is still a need")
  local boxes = one("Need a box pried open? Let me help (tips are welcome). Up to [Steel Lockbox]")
  FM.eq(boxes.type, "SERVICE_OFFER", "'let me help' says who is offering")
  FM.eq(boxes.profession, "Lockpicking", "boxes")
  FM.eq(one("Buy portal to Darnassus from SW!").type, "SERVICE_OFFER", "'Buy ...!' is said by the seller")
  FM.eq(one("buying portal to Darnassus").type, "SERVICE_REQUEST", "'buying' by the buyer")
  -- water beside portals
  local both = parse("Opening Portals to Stormwind, Ironforge or Darnassus! Also have MAX water! Tips welcome")
  FM.eq(#both.listings, 2, "portals and water")
  FM.eq(both.listings[1].profession, "Portal", "the portals")
  FM.eq(both.listings[2].type, "SELL", "the water is goods")
  FM.eq(both.listings[2].item_name, "mage water", "by its name")
  local priced = parse("WTS portals 1g and level 55 water, i can come to your city too!")
  FM.eq(priced.listings[#priced.listings].price_copper, nil, "the portal's price is not the water's")
  FM.eq(#parse("WTS portals, no water sorry").listings, 1, "no water is no water")
  FM.eq(#parse("WTS portal to IF 1g").listings, 1, "portals alone")
end

function T.misspelled_crafts_and_rogues_stating_what_they_do()
  FM.eq(one("LF Balcksmith").profession, "Blacksmithing", "balcksmith")
  FM.eq(one("lf a 300 skilled tailour").profession, "Tailoring", "tailour")
  FM.eq(one("WTB arcanite transmution").profession, "Alchemy", "transmution")
  FM.eq(one("WTB Portall Darnassus").profession, "Portal", "portall")
  FM.eq(one("LF Crusader Enchantment").profession, "Enchanting", "enchantment")
  local can = one("Hello adventurers I can open the boxes for u (225skill) Tips welcome")
  FM.eq(can.type, "SERVICE_OFFER", "what the poster can do, and tips")
  FM.eq(can.profession, "Lockpicking", "boxes")
  for _, l in ipairs(parse("who can open the boxes? tips welcome").listings) do
    FM.ok(l.type ~= "SERVICE_OFFER", "asked, it is no offer")
  end
  FM.eq(parse("WTB 200 gold 1 bronze").isAd, false, "gold asked for is not a price")
  FM.eq(one("WTB 200 gold bars").item_name ~= nil, true, "gold bars are goods")
  local skill = one("Lockpick 225 close to Actioneer , Tip welcome")
  FM.eq(skill.type, "SERVICE_OFFER", "the craft, the skill and tips")
  FM.eq(skill.price_copper, nil, "a skill is not a price")
  FM.eq(parse("i can open the gates myself").isAd, false, "nothing on offer")
end

function T.differences_recipes_given_away_and_short_requests()
  local function listings(text) return (parse(text)).listings end
  local GREATER_INT = "|cffffd000|Henchant:13663|h[Enchanting: Enchant Chest - Greater Intellect]|h|r"
  local bracers = one("wts " .. link(8198, "Turtle Scale Bracers") .. " 15s cheaper than ah")
  FM.eq(bracers.type, "SELL", "still for sale")
  FM.eq(bracers.price_copper, nil, "how far below another price is not the price")
  FM.eq(one("LFW Alchemy CD available. 20g + your mats.").price_copper, 200000, "an amount plus whose materials")
  local giving = one("giving out " .. GREATER_INT .. " tips appriciated /w me!")
  FM.eq(giving.type, "SERVICE_OFFER", "a recipe given away is an offer")
  FM.eq(giving.profession, "Enchanting", "of its craft")
  FM.eq(giving.price_copper, nil, "tips are no price")
  FM.eq(#listings("thx for the free " .. GREATER_INT), 0, "thanks for one is not an offer")
  local spell = one("LF |cff71d5ff|Hspell:20026:0|h[Enchant Chest - Major Stamina]|h|r")
  FM.eq(spell.type, "SERVICE_REQUEST", "an enchant linked as a spell")
  FM.eq(spell.profession, "Enchanting", "names its craft")
  FM.eq(one("FREE ENCHANT int sta (+4) on chest, brace").price_copper, 0, "free and the craft, said plainly")
  local boxes = one("opening all [Steel Lockbox] for free")
  FM.eq(boxes.type, "SERVICE_OFFER", "opening a box named in brackets")
  FM.eq(boxes.profession, "Lockpicking", "is lockpicking")
  local port = one("Portal IF plz")
  FM.eq(port.type, "SERVICE_REQUEST", "a service and a please")
  FM.eq(port.profession, "Portal", "the portal")
  FM.eq(#listings("portal plz lol no"), 0, "a remark is not a request")
  FM.eq(one("Can some one open 2 boxes for me please").profession, "Lockpicking", "boxes to open")
  FM.eq(one("any warlock sumoning?").profession, "Summon", "a misspelling")
  FM.eq(one("WTB Lock port to mount hyjal! paying well!!!").profession, "Summon", "a warlock's port is a summon")
  local bomb = listings("Any Engineer can craft Hi-Explosive Bomb?")
  FM.eq(#bomb, 1, "one question, one request")
  FM.eq(bomb[1].type, "SERVICE_REQUEST", "a request")
  local sign = listings("[Enchanting] 300 SKILL MAX! LFW: FIERY || 8% MOVE SPEED & more! Any Enchant: Leveling, Professions & Endgame! /w me")
  FM.eq(#sign, 1, "'Any Enchant:' is a heading in the offer")
  FM.eq(sign[1].type, "SERVICE_OFFER", "an offer")
  FM.eq(one("LF Thorium Shield Spike-> I PAY 11G FOR YOU TO ENCHANT MY SHIELD").profession, "Blacksmithing",
    "the thing named says who makes it")
end

return T
