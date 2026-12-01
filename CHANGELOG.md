# Changelog

## 0.5.12 (2026-12-01): quest calls on the Groups tab

From 41 more lines of chat (2026-12-01), nearly all searches for company for a quest. The Groups tab found
22 of the 30 at first; now 30:

- A quest and a question mark is a search: "[[46] Mai'Zoth (206)] ?".
- "someone [quest] ?", "someone up for [quest] ?" and "lfp [quest]" are read as a player looking for a group.
- "2 spots for big game hunter" and "LMF [quest]" are read as a group looking for players.
- "paying 2g help for quest [quest]" is shown on the Groups tab. It was read as goods bought for 2 g.
- A guild that "is recruiting" and is "looking for adventurers" is no longer read as a request for a boost.

## 0.5.11 (2026-11-30): more of the chat read

- `/fm w <name>` opens a whisper to a player, also one whose name is two words (the game's own /w takes
  the second word as the message).

From 542 more lines of chat (2026-11-30). Of the clear listings in them, 84 % were read fully right at
first; now 89 %:

- Misspelled crafts are read: "LF Balcksmith", "lf a 300 skilled tailour", "WTB arcanite transmution", "WTB
  Portall Darnassus", "LF Crusader Enchantment".
- A rogue saying what they do is an offer: "I can open the boxes for u (225skill) Tips welcome", "Lockpick
  225 close to Auctioneer, Tip welcome".
- "WTB 200 gold 1 bronze" was read as buying bronze for 200 gold. Gold asked for is no price: the line is
  not a listing.
- Groups: a quest held up with a call for company is a search for a group ("[Bloodscalp Ears] anyone ?",
  "LF [Mai'Zoth]"). "LFM Rogue to open [Thorium Lockbox]" is work for a rogue, not a group.

From the lines of trade chat that were still read wrongly:

- A recipe held up with nothing else said, "[Enchanting: Enchant Weapon - Fiery Weapon]", is an offer of
  that craft.
- An offer put to the customer is an offer: "need port?", "Need a box pried open? Let me help (tips are
  welcome)", "Buy portal to Darnassus from SW!". "need port to IF" is still a request.
- A mage offering portals who also names water sells that too: "Opening Portals to Stormwind, Ironforge or
  Darnassus! Also have MAX water!" gives the portals and mage water. The portals' price is not taken over.

## 0.5.10 (2026-11-30): Groups

- A Groups tab: who is looking for a group, and which groups are looking for players. Read from the same
  chat as the board: "LF tank Hall of Thanes", "LFM LBRS tank heal 1 dps", "LF1M healer stockades", "DPS LFG
  HoT", "anyone for [Morbent Fel]?". The place is named when the line names it (also by its short name: HoT,
  LBRS, stocks), a quest from its link; otherwise the line itself is shown. Filter by who is looking, what
  for and role; right-click a row or use its button to whisper. A message stays for 15 minutes, one per
  player, and is kept in memory only. Guild recruitment is left out.
- Looking For Group is read by default (it was off). Settings saved by an older version get it turned on
  once; turning it off afterwards is respected.
- Choosing a language asks once and loads the interface again by itself, so the whole window changes at the
  same time. Before, the texts already on screen stayed as they were until /reload.

## 0.5.9 (2026-11-30): Swedish and Spanish

- The addon's own texts in Swedish and Spanish, besides English. Settings has a Language row: Auto (the
  game's language, where the addon has it), English, Svenska, Español. Texts already on screen change after
  /reload. Only what you read changes: chat is read the same way as before, and what the addon writes to
  chat or suggests as a whisper stays in English.

From 488 more lines of trade chat (Stormwind and Ironforge, 2026-11-29). Of the clear listings in it, 82 % were
read fully right at first; now 93 % (held-out part: 51 of 60, now 55 of 60).

- "wts [Turtle Scale Bracers] 15s cheaper than ah" was given the price 15 silver. How far below another price
  is not the price: it now has none.
- A recipe given away is an offer: "giving out [Enchanting: Enchant Chest - Greater Intellect] tips
  appreciated", "FREE ENCHANT int sta (+4) on chest", "opening all [Steel Lockbox] for free".
- An enchant linked as a spell names its craft: "LF [Enchant Chest - Major Stamina]" is a request for an
  enchanter.
- Short requests are read: "Portal IF plz", "Can some one open 2 boxes for me please", "any warlock sumoning?".
  A warlock's "port" is a summon.
- One listing where there were two: "Any Engineer can craft Hi-Explosive Bomb?", "LFW [Blacksmithing] -
  Crafting [A] & [B]", and an enchanter's sign with "Any Enchant: ..." in it (it was also shown as a request).
- "20g + your mats" is a price.
- The count of trade chat (`/fm activity`): a line passed on by another addon is dated when it was said, not
  when it arrived; a listing that names several recipes keeps no recipe id.

## 0.5.8 (2026-11-29): what goes on in trade chat, counted

- The addon keeps a count of what goes on in trade chat: one row for each listing it reads (selling,
  buying, trade, service offered or asked for) with the item or craft, the amount and the price. Never who
  said it, and never the text. `/fm activity` shows the last 24 hours. 14 days, at most 2 000 rows.

## 0.5.7 (2026-11-29): asking prices remember faction and ruleset

- Asking prices remember the faction and the ruleset they were seen on (the saved file is shared by every
  character of the account). A price row holds the price, the time, asked or offered, faction and ruleset,
  and nothing else: anything more is dropped when the file is loaded.

## 0.5.6 (2026-11-29): tell chat about the addon; plus 25 gold

- **Fixed a wrong price:** "your mats +25g (5g for master forge)" was read as 5g. "+25g" is plus 25 gold, and
  an amount in brackets for something besides is not the price.
- "WTS Skullflame shield - better price than in AH": the name, then a remark after a dash.
- "Poral", "Transmuter", "Leather worker".
- Settings: **Tell chat about the addon**. One click posts one short message about the addon to Trade, or to
  General outside a city; once every 15 minutes at most. No web address in it.
- Posting never offers the addons' hidden network channel as a place to post (nobody would see it).

## 0.5.5 (2026-11-28): see at a glance how a listing arrived

- With `/fm dev on`, the board colours each listing by how it arrived: green heard in your own chat, blue
  passed on by another player's addon, purple shared by the poster's own addon. Off again with `/fm dev off`.

## 0.5.4 (2026-11-28): the poster's own craft link, prices talked about

From 301 more lines of trade chat (Stormwind and Ironforge, 2026-11-28). Of the clear listings in it,
83 % were read fully right at first; now 96 % (held-out part: 16 of 20, now 18 of 20).

- **Correction to 0.5.3:** its notes name "[Enchanting] @IF mailbox. Can do: Fiery, ..." and "[Enchanting]
  300! - All Neck enchants ..." as read. They were not: the game's profession link starts with the player's
  id and was dropped. A profession link in a line now counts as the poster's own craft on offer (the game
  lets a player link only their own), unless the line asks something or is a remark.
- Prices talked about are not listings: "If people buy it for 90g", "its been selling at 45g all week".
- "your mats or ~30g" and "your mats or mine, 5g" give no price: it is the price of one of two ways.
- "GOT UNOPENED LOCKBOXES? ... ROGUE IS HERE TO HELP!" is an offer; "rogue that can open a [Lockbox]?",
  "looking portal IF to Darnassus" and "any mages selling portal ...?" are requests.
- "[my Mats]" in brackets, "Sum service ... 3g per sum", "LF Enhcanter"; "LF tailor that can craft ..." is
  one request.
- Between addons: when the network channel is joined after login, the addon greets it and asks what the
  others know; a greeting that did not go out is tried again within a minute (seen in the game: the first
  hello there failed and the next came five minutes later).

## 0.5.3 (2026-11-28): from 1156 lines of trade chat

The biggest collection so far: 1156 new lines from Stormwind and Ironforge. Of the clear listings in it,
79 % were read fully right at first; now 91 %.

- **Fixed a wrong price:** "[Arcane Crystal] x 5 - 65g" was read as a range from 5g. A number after "x" is
  the amount.
- Offers said without a trade word: "Opening all lockboxes!", "rogue opening lockboxes up to lvl 150",
  "Opening Portals to Stormwind, Ironforge or Darnassus! Tips welcome", "Enchant shield +9 stamina dm me!",
  "FIERY WEAPON on your weapon 5 gold dm me!", "FREE [Enchant Cloak - Superior Defense] got 5",
  "[Enchanting] 300! - All Neck enchants ...", "[Enchanting] @IF mailbox. Can do: Fiery, Revelation".
- "Opening ANY lockbox in Stormwind" is an offer; it was read as a question.
- Requests: "anyone can craft thorium shield spike ?" (it was read as an offer), "LOCKPICKER LF!!!",
  "[Mithril Lockbox] anyone to open?", "anyone with 25 agility on wep?", "LF greater agility gloves",
  "LF CRUSADER ENC", "WTB sleeping bag summons".
- A thing to be made names its craft: [Sageblade] and the shield spikes are Blacksmithing, [Devilsaur
  Leggings] Leatherworking, mooncloth Tailoring, rough dynamite Engineering. A list of known enchants is an
  enchanter's, also when the craft is not named.
- Between addons: a trade line goes out once for each player. It went out both in the network channel and
  in the guild to a player who was in both.

## 0.5.2 (2026-11-28): enchants you can hover

- **Enchants as links.** When an enchanter's listing names an enchant that can only be one recipe
  ("Crusader", "Fiery Weapon", "Insight"), the details show it as a link. Hover it for the game's own
  tooltip: what the enchant does and which materials it takes. Shift-click puts it in the chat box.
  Bonuses that several recipes give ("+4 Stats", "25 Agi 2H", "8% Speed") are never linked.
- A recipe is linked only when its number is certain: read from a real recipe link in chat, or confirmed
  by the game itself. Recipes linked in chat are remembered, so more enchants become links over time.
- "Paying 1g for a portal to IF" is a request with its price. "Paying" later in a line stays the price of
  the same request.
- "1 x Free [Small Silk Pack] available" is an item given away.
- "LVL145 lockpick, doing it for free" is an offer, free of charge.
- `/fm net` reads right with one other player.

Not yet tried in the game: hovering the enchant links in the details.

## 0.5.1 (2026-11-27): 4k of water is not 4000 gold

- **Fixed a wrong price:** "Selling lvl 55[4k] Water (6 stacks 1g)" was shown as something for sale at
  4000 gold. A number with "k" that measures something (water, mana, health) is not a price. "WTS [item] 4k"
  is still 4000 gold.
- Written in mocking capitals ("WtB aRcAnItE cD 15g") is not a listing, and neither are trade words that
  somebody quotes ('We get it, you "WTB ARCANITE CD 15g"').
- A price list ("Crusader(12g), OH Wisdom(5g), ... All Neck enchants(3g)") gives one listing per entry,
  each with its own price, and all of them under Enchanting.
- "LF 25 AGI on 2h my mats + tip": the materials are the customer's. They were shown as the crafter's.
- Offers: "Unlocking all lockboxes - tips appreciated - Pm for invite"; an offer told as a story ("A
  wandering enchanter ... Your materials, my craft. Whisper me").
- Requests: "can a mage help me with a darna port please?".
- The tests now keep every line taken from real chat logs (252 so far) read the way it was corrected to: a
  rule added for a new line cannot undo an old one unnoticed.

## 0.5.0 (2026-11-26): the network

The parts between addons are tested offline only, with simulated players. They have not yet been run
between players in the game.

**One network for everyone on your side**
- Addons now reach each other across guilds. While "Pass on trade chat" or "Share my own listings" is on,
  the addon joins a hidden channel shared by everyone on your side (Alliance or Horde) who runs it. Nothing
  from it is shown in your chat windows, and it is left when both settings are off.
- The window shows how many are on the network: "NETWORK 12" at the top right. Hover it to see how many
  are reached by the network channel, your guild and your group, and how many are in a city with trade
  chat right now. `/fm net` prints the same.
- A player who logs in is told the newest listings by whichever addon has them, however that addon came to
  know them, so listings stay in the network as long as anyone who has them is logged in. Addons standing
  in a city with trade chat answer first; the others only add what no city told.
- The network channel is paced at one message a second at most, slower when the game asks for it, and
  with more addons listening each waits a little longer before passing a line on, so one of them is
  clearly first.

**Reading trade chat**: from four chat logs of one evening, about 150 different lines.
- A price that belongs to one thing only is not put on the whole listing ("... tips are welcome. Except
  for [Crusader] - charging 5G"), and what the materials cost is never the price ("about 2.3g total on AH").
- "3 gold + kiss + ..." is not a price. "5g + tip" still is.
- Asking for money is not a request ("anybody got 3 silver for me (new cooking recipe)").
- Offers: "NO TIPS needed ... /w me" with the craft; "WTS [Sageblade] Your mats!" (offers to make it);
  "attaching [Mithril Spurs] for free"; "WTS [Arcanite Bar] CD"; "FLW" for LFW.
- Requests: "WTB [Sageblade] CRAFT"; "can anyone open [Strong Iron Lockbox]"; "any rog can open it?";
  "can I get a portal please?".
- Not listings: "Buying WoW GF, must have [Zesty Clam Meat]" and its answer; "what are you gonna do if I
  dont buy your LW?".
- "LF Blacksmith needs to put my [Mithril Spurs] in my boots" is one request, not a request and a purchase;
  "Selling portals from any city to any other city" is one offer.

## 0.4.5 (2026-11-26): heard directly, or passed on

- The details of a listing read from chat now say how it reached you: "Heard: directly, in your own chat",
  or "Heard: passed on by <player>'s addon" (in blue) when another player's addon read it and passed it on.
  The source line keeps the channel the message stood in.

## 0.4.4 (2026-11-26): "I need ..." is read again

- **Fixed a mistake made in 0.4.1:** a request that began with "I need" ("I need a portal to SW", "I need
  an enchanter") was not read at all. The rule that was meant to keep talk about a deal off the board
  ("you sell the items, 1g I buy it from you") was written too wide. It now covers only such talk.
- "we need lockpickers!" said in passing is not a request.
- "WTB sleeping bag summon service" asks for a summon; it was read as wanting to buy an item.
- "WTB [Arcanite Bar] cooldown" asks for the transmute, not the bar.
- "Lock picking level 144, opening for free" is an offer, free of charge.
- "LF 55 mage water" (also spelt "wata") asks to buy water.

From 53 different lines of an evening's trade chat: 48 were read as they should before these fixes.

## 0.4.3 (2026-11-26): the enchants in a shop sign

- A message that names several crafts ("300 Ench+Tailor: Crusader, +4 Stats, Spellblasting, Fiery, Lotus
  Claw ... Mats+tip") now shows the enchants it names by their own names on the Enchanting listing:
  "Crusader, Spellblasting, Fiery, Lotus Claw". Nothing is pinned on the other craft, and only names from
  the list of known enchants are used.

## 0.4.2 (2026-11-26): from an evening of trade chat

49 different lines from the chat window: 45 were read as they should at first, 3 were missed or read wrong
and 1 joke was read as a listing. All four are fixed.

- "LF [Mithril Lockbox] open" asks for the box to be opened; it was read as wanting to buy one.
- "professional thief opening all boxes with 300 lockpicking" is an offer.
- A shop sign with "Mats+tip" ("<name>'s Emporium, 300 Ench+Tailor: ... Mats+tip. [Enchanting] /w inv") is
  an offer.
- "selling feet pics for 150g" is not a listing.

## 0.4.1 (2026-11-26): checking that addons reach each other

Tested offline only.

- **/fm net** shows where the addon can be heard now (guild, group, channel), every other addon it has
  heard (player, version, by which way, how long ago) and the counts: messages sent, refused by the game,
  received, rejected; chat lines passed on, left to another addon, received and new, already known.
- **/fm net ping** asks every addon within reach to answer. Each answer is printed with the player's name,
  the way it came and the time it took. An answer is proof that messages go both ways on that way; no
  answer is never dressed up as one.
- The latest 300 messages between addons are kept in the saved file (time, direction, way, kind, the other
  player; not the content), so what was sent and what arrived can be checked afterwards.

From 63 more real lines (fifth file of the day): 38 listings, 25 read fully right at first (66 %), 1 false,
no wrong price. Numbers before the fixes: `tests/results/real-batch7-first-run-2026-11-26.txt`.

- Something to be put on is a service: "WTB mithril spurs application".
- A bonus on a slot is an enchant: "wtb agi on gloves".
- "can any mage zap me to IF", "porting me to Darnassus for 1g", "searchin for a tailor".
- A profession link and being there is an offer: "[Enchanting] in SW at the moment, neck enchants, ...".
  So is the craft with whose materials and tips: "Premium enchanting for all your needs! ... bring your
  mats, tips appreciated" ("your needs" was read as a need).
- An offer that opens with a question: "Locked chests? No problem! Rogue available for lockpicking! ...".
- "Blacksmith LFW - can craft [A] & [B]" is one listing, not two.
- "WTB Transmute [Arcanite Bar] 15g" asks for the transmute; the price was put on the bar. Two such lines
  were in the held-out set; they have been moved to the development set, marked.
- A price in real money ("WTB Ferrari 10 euro") is never a listing.
- Not read yet: "LF Lionheart crafter".

## 0.4.0 (2026-11-26): trade chat reaches you when you are not in a city

Tested offline only, with three simulated players. It has not yet run between players in the game.

- **Pass on trade chat** (Settings, on by default). Trade chat only exists in the cities. An addon that
  reads a trade message there now passes it on to the other addons in its guild, its group and the market
  channel, so a player far away sees the listing, with the seller, the item link and the price. The details
  say who passed it on.
- No circles: a line is passed on only by an addon that heard it in chat itself, never by one that got it
  from another addon.
- No duplicates: every addon waits a random moment and stays silent if another addon passed the same line
  on meanwhile; a receiver drops a line it already knows, whichever way it came. A line somebody repeats
  in chat is passed on again only after ten minutes.
- A player who logs in or turns the setting on is sent the newest lines once.
- Text from another addon is treated as untrusted: only item, recipe and profession links are kept, nothing
  else can be drawn on the screen, and nobody can be told what they themselves wrote.
- Addon messages are also sent in the market channel when you are in it, which reaches addon users outside
  your guild. Whether the game allows that here is not yet known.
- "Share my own listings" is unchanged and still off by default.
- From an independent review of the new code before release: a listing heard in chat and the same listing
  passed on by an addon are one listing whichever came first; the age of a line is stated when it is sent,
  not when it is queued; a line waiting in a full queue is withdrawn when another addon was first; hellos
  and own listings are sent before lines being passed on; a part of a line proves nothing until the whole
  line is there; one player's repeated requests are answered once in five minutes; a dismissed listing
  does not come back with an old line.

From 82 more real lines (fourth file of the day, after the collection was emptied): 34 clear listings, 29
read fully right at first (85 %), 1 false. Numbers before the fixes:
`tests/results/real-batch6-first-run-2026-11-26.txt`.

- Jokes in the form of a trade message are no longer listings: "wts my body for 200g", "Selling my own
  grandmother for 200g", "wtb my grandmother back". Something called "my ..." that is no known or linked
  item is not goods; "wts my [Lionheart Helm]" is read as before.
- Talk about a deal is not a listing: "you sell the items, 1g i buy it from you". This line was in the
  held-out set and gave a false listing with a price; it has been moved to the development set, marked.
- Not read yet: "Anone doin 4% for boots as levelling? can pay".

## 0.3.6 (2026-11-26): from 50 more real lines

Third file of the day, from Ironforge and Stormwind: 50 new lines, 28 clear listings. At first 22 were read
fully right (79 %), 6 were missed, none false, no wrong price. The numbers before the fixes are kept in
`tests/results/real-batch5-first-run-2026-11-26.txt`.

- A sign that names the class: "MAGE SERVICE - Portals, water, [Enchanting] / [Tailoring] for tips" gives
  a listing for portals, enchanting and tailoring.
- "FREE FIERY WEAPON ENCHANT in Stormwind! Bring your own mats (...)": free, also with words between
  "free" and the craft. The list of materials in brackets is no longer shown as the service.
- "... lf work" written out is the same as LFW.
- Not read yet: the water in a mage's sign; "[Enchanting] Available with ..." without any trade word.
- Test data: the player id inside profession links is removed from the collected lines when they are
  imported, and from the lines already stored.

## 0.3.5 (2026-11-26): two lines from the chat window

- "FREE ENCHANTS IN STORMWIND! ... Bring your own mats! NO TIPS NEEDED! PST!" is an offer, free of charge.
  "No tips needed" is no longer read as asking for tips.
- "LF Encahnter": more misspellings of enchanter.

## 0.3.4 (2026-11-26): from 68 more real lines

Second file from Ironforge: 68 new lines from Trade, General and Yell, 41 clear listings. At first 29 were
read fully right (71 %), 9 were missed, none false, and one price was wrong. All of that is fixed below; the
numbers before the fixes are kept in `tests/results/real-batch4-first-run-2026-11-26.txt`.

- A question to anyone is a request when a craft follows: "any gadgetzan summoner", "anyone unlock [box]
  please", "can someone open ...". Questions that ask for an answer ("can someone tell me ...") are not.
- An enchant asked for by name or by its bonus: "LF Revelation", "LF +3 Stats on chest".
- A sign: "<name>'s Enchanting Service! ... bring your mats, tips appreciated", "Blacksmithing services: ...".
- "LF [Dawn Armor] i have mats" asks for it to be made, not to buy it.
- "Any free Enchanter?" no longer reads "free" as the price. This was the first wrong price in real data.
- Not read, on purpose: a message that is only a profession link, and "could do with some low cost
  enchants".

## 0.3.3 (2026-11-26): from the first evening in Ironforge

What the saved data from the game showed about 0.3.2: a listing was created in the form with a linked
recipe, posted to General with the addon's own text, and read back as the same listing (one listing, not
two). 42 new chat lines, 16 of them listings: 13 read fully right at first, none false, no wrong price.

- A bullet character between enchants ("Fiery • Crusader • ...") left half a character in the service
  text. Bullets, long dashes and curly quotes are now read as ordinary separators, and no text is ever cut
  in the middle of a character.
- Accented and non-Latin letters (ä, é, ü, Cyrillic) are kept whole in item and service names. The tests
  now run with the game's own character rules; before, they ran with this computer's language settings and
  did not see the difference.
- "Summon Service to ... 2G per": a service named first and called a service is an offer.
- "WTB arcanite bar transmute" asks for the transmute, not the bar.
- "taxi" is understood as a summon.
- A recipe typed by hand ("Recipe: Transmute Arcanite", "plan arcanite reaper") finds its item.
- Settings: the lifetime buttons say "120 min"; "120 minutes" ran over the button. The build now checks
  every button label against the width of its button.

## 0.3.2 (2026-11-26): shift-click to link, in the listing form

Tested offline only.

- With the cursor in a field of the listing form, shift-clicking works as it does everywhere in the game:
  an item links into the item field; a recipe in the profession window links into "What is offered or
  wanted" and sets the profession; into the message field the link goes as it is.
- A linked recipe is kept on the listing: the chat message carries the clickable link, the list shows the
  recipe's tooltip, and the message reads back as the same recipe.
- Typing over a linked name drops the link, so a listing never links something it no longer says.

## 0.3.1 (2026-11-26): the rest of the project plan

Tested offline only. `docs/SPEC_COVERAGE.md` lists every section of the plan and its state.

- Filter **Show**: favorite players, players rated 4 stars or more, shared by the owner, read from chat,
  clear price. Sort by your rating (Player column) and by best match (Item column).
- Details: price for all of it and per item, when the listing was changed, when the owner's addon last
  confirmed it, and the market.
- **Cancel listing**: withdraws a listing to the Archive.
- Whisper: the game is asked whether the player can be whispered; "offline" and "other faction" are reported.
- Asking prices: average, latest, and the last seven days with rising, falling or steady.
- Listings carry `region` and `sync_status`. The hello message carries capabilities.
- Reputation: how many listings a player has now and how many trades with you.
- User guide, support text, packaging file for the addon sites.
- From the third code review: bracketed tags such as "[WTS]", "[BoE]" and "[10g ea]" are no longer taken
  for item names; remarks about a profession or a skill level are no longer read as offers; "is any
  enchanter around?" and "does anyone need an enchant?" are read again; "paying good $", "gold ore" and
  "no rmt" no longer trip the advert filter; "great for rogues" no longer makes a listing a lockpicking
  service; the cautions in the details come first so they are never cut off; sharing re-announces own
  listings on a slow timer instead of everybody asking everybody.

## 0.3.0 (2026-11-26): both directions, and what players expect from a board

Tested offline only.

- **Both directions.** A listing becomes a chat message (Post to chat), and a chat message becomes a
  listing: type or paste a trade message into the form and it is filled in. A test checks that every
  message the addon writes is read back as the same listing, so a post reaches other players' boards intact.
- **Save and post to chat** in the form: one step from writing a listing to seeing its message.
- A name in square brackets is read word for word, with or without a link.
- **Hide player**: hides everything a player lists (undo on the Reputation tab). Hidden players raise no notices.
- **Right-click** a listing to open a whisper; **shift-click** to put its item link in chat.
- Gold selling and adverts for sites are never shown as listings.
- The list says when reading is paused because the game hides chat from addons (instances, encounters).
- Swedish and Spanish openers; more verified terms from the language research.
- Developer mode: a **Wrong reading** button saves a listing's message (without the name) for review.
- The window remembers the tab and the sort order.
- Fixed: lower-casing no longer depends on the system's language settings.

## 0.2.3 (2026-11-25)

- "22g/piece" and "per piece" are prices per item.
- A player stating a skill level ("LVL135 lock picking skill, tip optional") is read as offering that service.
- A line that opens as a question ("what level skill do I need for ...?") no longer becomes a request.

## 0.2.2 (2026-11-25): from 57 real lines the parser had never seen

First run on those lines found no false listings and no wrong prices, but missed too many real ones
(recall 70 % on the development part, 86 % on the held-out part). Fixed in general:

- Profession links in the client's language ("[Enchantement]", "[Alchimie: ...]") and French openers
  ("qq'un pour ...", "y a un ... pour ouvrir [..]").
- "LF locksmith", and class words next to a lockbox ("voleur", "rogue").
- A crafter who shows a profession link with material terms or a price, without any WTS/LFW word.
- "Anyone wants portals?" and "anyone need an enchant?" are offers.
- "paying for mats" is a term of the deal, not an item called "mats".
- A cooldown ("arcanite bar CD") is a service.
- A mention of tips without an amount is never turned into a price, also next to "free".

## 0.2.1 (2026-11-25)

- The General channel is read by default, because players post trade messages there in every large city.
  It can be turned off in Settings. Existing installations get the new default once.

## 0.2.0 (2026-11-25): own listings, posting, sharing, watches, reputation, price history

Everything in this version is tested offline only. It has not yet run in the game.

- **My Listings**: your own chat posts are found and wait under Pending; create listings in the addon (drag
  an item or type its name); edit, confirm, renew, duplicate, reserve, pause, mark as sold, delete.
- **Post to chat**: a generated message you can change, a channel you choose, one click for one message,
  and a pause between posts.
- **Market channel**: the optional ForeverMarket chat channel can be joined from Settings and is read.
- **Sharing** (off by default): listings you create or confirm are announced to addon users in your guild
  and group. Only the owner can change a listing; deleted listings cannot come back from old messages.
  The badge shows COMMUNITY only after another addon has been heard.
- **Watchlist**: watch items, professions and players, with a price limit; a notice on screen with a
  cooldown; the tab counts new matches.
- **Reputation**: personal stars, notes and favorites; your own completed trades recorded locally.
- **Asking prices**: middle value, range, count and age of the prices seen for an item, with a note when a
  listing is clearly lower or higher than usual.
- Details panel: text can no longer run over the buttons; all actions for own and other listings.
- Window: nine tabs, minimum size 980 x 580.

## 0.1.2 (2026-11-25): from the first 39 real trade messages

- "LF rogue for [Iron Lockbox]" and "LF picklock [..]" are lockpicking requests, not requests to buy a box.
- A side service named next to a profession ("LFW [Enchanting] ... / Ports 50S") is its own listing and
  takes only the price that stands directly after it.
- Recipe links such as [Blacksmithing: Lionheart Helm] give the profession and the recipe, once.
- Portals and summons are titled by their destination. "WTB water" is recognised as goods.
- Dashes used as bullets and more filler words are kept out of service descriptions.

## 0.1.1 (2026-11-25): after the first look in the game

- Details: the price no longer draws over the first fact line when the title takes two lines.
- Profession links such as [Enchanting] name the profession and are no longer repeated in the description.
- A message that names several professions no longer pins its price or its details on each of them: each
  profession gets a listing, and the original message says the rest.
- Place names ("in SW") are shown as the place, not as part of the service.
- The close button works in combat. The ruleset is no longer assumed to be PvE. A whisper is addressed
  by setting the target directly, so two-word names are not cut.

## 0.1.0 (2026-11-25): first test version

Not yet verified in the game.

- Reads the Trade channel (optionally General, Looking For Group, Say, Yell) and turns trade messages into
  listings: selling, buying, trading, services offered, services wanted.
- Trade language in separate dictionary files: intents (English, with German, French and Russian openers),
  professions, services, payment and material terms, price formats, places, nicknames, common misspellings.
- Item names typed as plain text are matched against a built-in index of 9 122 tradeable item names.
- Each field of a listing has its own confidence; unsure listings are hidden unless asked for.
- Main window: Browse, Selling, Buying, Services, Trading, Settings. Search, filters (type, category,
  price, age), sortable columns, details with the original message, Whisper, Dismiss.
- Duplicate handling: duplicate, repost, price change, quantity change and new listing are told apart.
- Lifetimes: 60 minutes, 15 minutes for portals and summons, adjustable.
- Minimap button and addon list entry. `/fm`, `/fm test`, `/fm status`.
- Developer tools, off by default: `/fm collect`, `/fm dev`.
