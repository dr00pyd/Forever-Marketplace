# Trade language reference for Forever Marketplace

Fetch date: 2026-11-25. Scope: public trade-chat vocabulary of Classic-era WoW (Era, Season of Discovery, Hardcore, Anniversary) as a reference for World of Warcraft: Forever, plus what could be found about Forever itself.

Machine-readable companion: `tools/language_candidates.json` (same rows, same verification flags).

## How to read this document

- **Evidence** is a link to a page that was actually fetched on the fetch date and in which the term appears. `common knowledge – unverified` means no fetched page contained it; that includes terms that only appeared in a search-result summary.
- Addon source files were read for vocabulary facts only. No code was copied. Licences are noted in the source list.
- "Verified" means *the term exists with this meaning in a source*. It does not mean the term is frequent in Forever's trade chat. No raw trade-chat log could be obtained (see "What could not be fetched"), so frequency must come from the addon's own captured corpus.
- Non-English coverage is uneven: German, Russian and French have verified trade words from one multilingual addon dictionary; Spanish and Swedish have none.

## Sources

| key | source | URL |
|---|---|---|
| LFGBB | LFG Bulletin Board Tags.lua (MIT, vocabulary only) | https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua |
| TERM_AM | Warcraft Wiki terminology A-M | https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M |
| TERM_NZ | Warcraft Wiki terminology N-Z | https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z |
| ABBR | Warcraft Wiki abbreviation guide | https://warcraft.wiki.gg/wiki/Abbreviation_guide |
| ENG07 | Engadget 2007, The compleat WoW abbreviations | https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html |
| ENG09 | Engadget 2009, The art of conducting business in /2 Trade | https://www.engadget.com/2009/04/29/wow-rookie-the-art-of-conducting-business-in-2-trade/ |
| ENGTIP | Engadget 2007, WoW tipping etiquette | https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/ |
| TTH | TenTonHammer game terms | https://www.tentonhammer.com/guides/game-terms |
| WT | Warcraft Tavern Classic glossary (incl. comments) | https://www.warcrafttavern.com/wow-classic/guides/glossary-abbreviations-acronyms/ |
| JH | JudgeHype lexique (FR) | https://worldofwarcraft.judgehype.com/lexique/ |
| ASS | ASSinTrade addon page (pattern list) | https://wowinterface.com/downloads/info10116-ASSinTrade.html |
| TB | Trade Board addon page | https://www.curseforge.com/wow/addons/trade-board |
| GIS | GuildItemScanner addon page (MIT) | https://www.curseforge.com/wow/addons/guilditemscanner |
| ENCH_CF | Enchanter (Classic Era) addon page (MIT) | https://www.curseforge.com/wow/addons/enchanter-classic |
| KAZ | Enchanter addon Tags.lua (Kazimazi fork; vocabulary only) | https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua |
| PE_V | ProEnchanters Enchants_Vanilla.lua (GPLv3; vocabulary only) | https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua |
| PE_F | ProEnchanters Enchants_Forever.lua (GPLv3; vocabulary only) | https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Forever.lua |
| PE_L | ProEnchanters PELocalization_classic.lua | https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/PELocalization_classic.lua |
| BARK | TradeBarker addon page (MIT) | https://www.curseforge.com/wow/addons/tradebarker |
| CALG | Calg's Enchanter addon page | https://www.curseforge.com/wow/addons/calgs-enchanter |
| TIPPSA | Blizzard US forum, Gold Tipping PSA - Enchanting | https://us.forums.blizzard.com/en/wow/t/gold-tipping-psa-enchanting/1365221 |
| SPAM | Warcraft Wiki, Spamming | https://warcraft.wiki.gg/wiki/Spamming |
| GOLD | Warcraft Wiki, Gold selling | https://warcraft.wiki.gg/wiki/Gold_selling |
| DSM | DeSpamMaster addon page | https://www.curseforge.com/wow/addons/despammaster |
| WTSW | Warcraft Wiki, WTS | https://warcraft.wiki.gg/wiki/WTS |
| CHAT | Warcraft Wiki, Chat | https://warcraft.wiki.gg/wiki/Chat |
| FOREVER | Warcraft Wiki, WoW Forever | https://warcraft.wiki.gg/wiki/WoW_Forever |
| WT_PROF | Warcraft Tavern, Forever professions overview | https://www.warcrafttavern.com/forever/guides/professions/ |
| MMO | mein-mmo.de, WoW-Sprache verwirrend | https://mein-mmo.de/wow-sprache-verwirrend-beispiel/ |
| TRADING | Warcraft Wiki, Trading | https://warcraft.wiki.gg/wiki/Trading |
| MGW | MagicGameWorld Classic abbreviations | https://www.magicgameworld.com/?p=40984 |
| MISSP | Warcraft Wiki, Category:Misspellings | https://warcraft.wiki.gg/wiki/Category:Misspellings |
| HOJ | Warcraft Wiki, HoJ redirect | https://warcraft.wiki.gg/wiki/HoJ |
| EUTRADE | Blizzard EU forum, Trade channel, is it WorldWide? | https://eu.forums.blizzard.com/en/wow/t/2-trade-channel-is-it-worldwide/379137 |

## What could not be fetched

| target | result |
|---|---|
| warcraft.wiki.gg `Abbreviations`, `Trade_channel`, `List_of_abbreviations` | HTTP 404 (pages do not exist under those names; the terminology and abbreviation-guide pages were used instead) |
| wowpedia.fandom.com, wowwiki-archive.fandom.com, vanilla-wow-archive.fandom.com | HTTP 402 |
| web.archive.org | blocked for the fetch tool |
| reddit.com / old.reddit.com (r/classicwow threads quoting trade chat) | blocked for the fetch tool |
| icy-veins.com (Forever professions, Forever realms) | HTTP 403 |
| overgear.com Forever professions | HTTP 403 |
| Wowhead Classic glossary and Wowhead boosting-policy news | page shell only, article body not delivered |
| wow.allakhazam.com trade channel wiki | redirects to wowhead.com front page |
| Blizzard DE forum "Das WoW-Wörterbuch (Abkürzungen, Fachbegriffe und Slang)" | thread URL not found; listing page returned no thread list |
| Blizzard US forum "Megaserver - yet tiny trade chat?" (Forever, mid-November 2026) | only the title appeared in a search listing; thread not located |
| Warcraft Tavern community glossary threads | redirect to another domain |
| ProEnchanters `ProEnchantersDE.lua` / `ProEnchantersFR.lua` | fetched, but contain placeholder strings only |

Consequence: every row about `obo`, `b/o`, `c/o`, `s/b`, arrow openers (`S>`, `B>`), consumable acronyms (`GFPP` ...), most item nicknames, and all Spanish and Swedish words is unverified.

## 1. Trade intents

Openers are matched anywhere in the message, not only at the start (Trade Board states this explicitly). One message may hold several intents.

### 1a. Sell

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `wts` | sell | en | [WTSW](https://warcraft.wiki.gg/wiki/WTS) | want to sell; wiki example 'WTS [Wool Cloth]'. Also read as 'willing to sell' (WT comments). Matched anywhere in the message by Trade Board, not only at the start |
| `selling` | sell | en | [ASS](https://wowinterface.com/downloads/info10116-ASSinTrade.html) | kept as trade by ASSinTrade; LFGBB trade tag |
| `sell` | sell | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. LFGBB trade tag; also occurs in questions ('where do i sell x') |
| `want to sell` | sell | en | [WTSW](https://warcraft.wiki.gg/wiki/WTS) | spelled-out form |
| `wts {profession} services` | service_offer | en | [BARK](https://www.curseforge.com/wow/addons/tradebarker) | AMBIGUOUS. WTS followed by a profession/service word is a service offer, not an item sale |
| `s>` | sell | en | common knowledge – unverified | arrow-style opener from other MMOs; rare in WoW; no evidence found |
| `for sale` | sell | en | common knowledge – unverified |  |
| `fs` | sell | en | common knowledge – unverified | AMBIGUOUS. rare; collides with other uses |
| `selling cheap` | sell | en | common knowledge – unverified |  |
| `vk` | sell | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | Verkauf/Verkaufe; German trade tag |
| `verkaufe` | sell | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `verkauf` | sell | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `biete` | sell | de | common knowledge – unverified | AMBIGUOUS. 'offer': item sale or service offer depending on object |
| `zu verkaufen` | sell | de | common knowledge – unverified |  |
| `vends` | sell | fr | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `vend` | sell | fr | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | spelling variant of vends |
| `a vendre` | sell | fr | common knowledge – unverified | also 'à vendre' |
| `v>` | sell | fr | common knowledge – unverified | AMBIGUOUS. no evidence found |
| `vendo` | sell | es | common knowledge – unverified | LFGBB has no Spanish trade tags |
| `se vende` | sell | es | common knowledge – unverified |  |
| `втс` | sell | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | cyrillic transliteration of WTS |
| `продам` | sell | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `продаю` | sell | ru | common knowledge – unverified |  |
| `säljer` | sell | sv | common knowledge – unverified | no Swedish source found |
| `säljes` | sell | sv | common knowledge – unverified | no Swedish source found |

### 1b. Buy

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `wtb` | buy | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) | want to buy; 'willing to buy' in WT comments |
| `buying` | buy | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | LFGBB trade tag |
| `buy` | buy | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. LFGBB trade tag; also in questions |
| `lf` | buy | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) | AMBIGUOUS. looking for: group member, crafter or item; decide by the object that follows |
| `looking for` | buy | en | [GIS](https://www.curseforge.com/wow/addons/guilditemscanner) | AMBIGUOUS. GuildItemScanner treats 'looking for' + item name as a WTB; with a role/dungeon it is LFG |
| `paying` | buy | en | [GIS](https://www.curseforge.com/wow/addons/guilditemscanner) | used with a price in WTB examples; marks the poster as the payer |
| `i need some` | buy | en | [GIS](https://www.curseforge.com/wow/addons/guilditemscanner) | AMBIGUOUS. guild-chat request phrase; weaker in public trade |
| `send me` | buy | en | [GIS](https://www.curseforge.com/wow/addons/guilditemscanner) | AMBIGUOUS. guild-chat request phrase |
| `mail all` | buy | en | [GIS](https://www.curseforge.com/wow/addons/guilditemscanner) | AMBIGUOUS. guild-chat request phrase |
| `need` | buy | en | [ENG09](https://www.engadget.com/2009/04/29/wow-rookie-the-art-of-conducting-business-in-2-trade/) | AMBIGUOUS. 'Need port to Exo; tipping 5g'; also 'NEED DPS' in raid ads (mein-mmo) |
| `ltb` | buy | en | common knowledge – unverified | looking to buy; no evidence found |
| `iso` | buy | en | common knowledge – unverified | in search of; no evidence found |
| `b>` | buy | en | common knowledge – unverified | no evidence found |
| `anyone selling` | buy | en | common knowledge – unverified | question form of a buy request |
| `who has` | buy | en | common knowledge – unverified | AMBIGUOUS. may also be a crafter search |
| `kaufe` | buy | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `kauf` | buy | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. also substring of 'verkauf' - match on word boundary |
| `suche` | buy | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. LFGBB lists it as a group-search prefix; in trade it opens buy and crafter requests as well |
| `ankauf` | buy | de | common knowledge – unverified |  |
| `achete` | buy | fr | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | written without accent in the tag list; 'achète' is the correct spelling |
| `achète` | buy | fr | common knowledge – unverified | accented form of the verified 'achete' |
| `a>` | buy | fr | common knowledge – unverified | AMBIGUOUS. no evidence found |
| `cherche` | buy | fr | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. LFGBB group-search prefix; also used for items/crafters |
| `recherche` | buy | fr | common knowledge – unverified | AMBIGUOUS. |
| `compro` | buy | es | common knowledge – unverified |  |
| `busco` | buy | es | common knowledge – unverified | AMBIGUOUS. LFGBB Spanish prefixes are only 'buscando grupo' |
| `втб` | buy | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | cyrillic transliteration of WTB |
| `куплю` | buy | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `ищу` | buy | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. LFGBB group-search prefix; also 'looking for' an item/crafter |
| `köper` | buy | sv | common knowledge – unverified | no Swedish source found |
| `köpes` | buy | sv | common knowledge – unverified | no Swedish source found |
| `söker` | buy | sv | common knowledge – unverified | AMBIGUOUS. no Swedish source found |

### 1c. Trade (swap)

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `wtt` | trade | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) | want to trade; 'willing to trade' in WT comments |
| `want to trade` | trade | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) |  |
| `trade for` | trade | en | common knowledge – unverified | 'WTS X or trade for Y' |
| `t>` | trade | en | common knowledge – unverified | no evidence found |
| `tausche` | trade | de | common knowledge – unverified |  |
| `échange` | trade | fr | common knowledge – unverified | also 'echange' |
| `cambio` | trade | es | common knowledge – unverified |  |
| `меняю` | trade | ru | common knowledge – unverified |  |
| `обмен` | trade | ru | common knowledge – unverified |  |
| `byter` | trade | sv | common knowledge – unverified | no Swedish source found |

### 1d. Offer a service

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `lfw` | service_offer | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | looking for work, usually posted in Trade with a profession and skill level |
| `looking for work` | service_offer | en | [ASS](https://wowinterface.com/downloads/info10116-ASSinTrade.html) |  |
| `lfw {profession}! \| {items} \| pst!` | service_offer | en | [BARK](https://www.curseforge.com/wow/addons/tradebarker) | TradeBarker default template; '\|' and '--' used as separators; 255-character limit |
| `enchanter` | service_offer | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. LFGBB trade tag; offer when it precedes LFW, request when it follows LF/WTB/need |
| `mats provided` | service_offer | en | [CALG](https://www.curseforge.com/wow/addons/calgs-enchanter) | AMBIGUOUS. Calg's Enchanter filters 'mats provided' adverts out as seller ads, i.e. the crafter supplies the mats |
| `can craft` | service_offer | en | common knowledge – unverified |  |
| `crafting` | service_offer | en | common knowledge – unverified | AMBIGUOUS. |
| `verzaubere` | service_offer | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | 'I enchant' |
| `vz` | service_offer | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. Verzauberung/Verzauberer; offer or request by context |
| `biete` | service_offer | de | common knowledge – unverified | AMBIGUOUS. |
| `скрафчу` | service_offer | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | 'I will craft' |
| `сделаю` | service_offer | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | 'I will make' |
| `чарю` | service_offer | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | 'I enchant' |
| `propose` | service_offer | fr | common knowledge – unverified | AMBIGUOUS. |
| `ofrezco` | service_offer | es | common knowledge – unverified | AMBIGUOUS. |

### 1e. Request a service

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `lf enchanter` | service_request | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | the Enchanter addon ignores a bare 'LF Enchanter' with no enchant named (README) |
| `looking for enchanter` | service_request | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `any enchanters online` | service_request | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `need enchanter` | service_request | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `wtb enchanter` | service_request | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | quoted as a phrase that annoys crafters; still a request |
| `lf tailor to craft` | service_request | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | recommended template 'LF tailor to craft [item]' |
| `wtb port` | service_request | en | [ENG09](https://www.engadget.com/2009/04/29/wow-rookie-the-art-of-conducting-business-in-2-trade/) | 'WTB port to Exodar, please' |
| `need port` | service_request | en | [ENG09](https://www.engadget.com/2009/04/29/wow-rookie-the-art-of-conducting-business-in-2-trade/) | 'Need port to Exo; tipping 5g' |
| `can anyone do` | service_request | en | [ENG09](https://www.engadget.com/2009/04/29/wow-rookie-the-art-of-conducting-business-in-2-trade/) | 'Can anyone do Enchant X for me?' |
| `ench pls` | service_request | en | [CALG](https://www.curseforge.com/wow/addons/calgs-enchanter) | short spoken request recognised by Calg's Enchanter |
| `need a rogue to open` | service_request | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | 'I am in Undercity, and need a rogue to open my [Eternium Lockbox]' |
| `lfe` | service_request | en | [ASS](https://wowinterface.com/downloads/info10116-ASSinTrade.html) | AMBIGUOUS. kept as trade by ASSinTrade together with LFW; expansion not stated on the page (most likely 'looking for enchanter') |
| `lfenchant` | service_request | en | [ASS](https://wowinterface.com/downloads/info10116-ASSinTrade.html) |  |
| `чантера` | service_request | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. genitive 'of an enchanter', as in 'ищу чантера' |
| `энчантера` | service_request | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. |
| `verzauberer` | service_request | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. 'suche verzauberer' is a request; 'verzauberer lfw' an offer |
| `enchanteur` | service_request | fr | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. 'cherche enchanteur' is a request |
| `busco encantador` | service_request | es | common knowledge – unverified |  |
| `söker enchanter` | service_request | sv | common knowledge – unverified | no Swedish source found |

Example messages found in sources:

- `WTS [Wool Cloth]` (Warcraft Wiki, WTS)
- `WTB port to Exodar, please` and `Need port to Exo; tipping 5g` (Engadget 2009; TBC-era city, same grammar)
- `LF tailor to craft [item]` and `I am in Undercity, and need a rogue to open my [Eternium Lockbox]` (Engadget 2007 tipping article)
- `LFW Enchanting! | Weapon: Mongoose, Executioner | Boots: Cat's Swiftness | PST!` (TradeBarker template, TBC enchants)
- `LF Enchanter` / `LF Enchanter Fiery` (Enchanter addon page)

## 2. Payment terms

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `cod` | cash on delivery (mail) | en | [TTH](https://www.tentonhammer.com/guides/game-terms) | mail with a price the recipient pays |
| `c.o.d` | cash on delivery (mail) | en | [WT](https://www.warcrafttavern.com/wow-classic/guides/glossary-abbreviations-acronyms/) | also 'c.o.d.' |
| `pst` | whisper the poster | en | [ABBR](https://warcraft.wiki.gg/wiki/Abbreviation_guide) | please send tell |
| `pm` | whisper the poster | en | [WT](https://www.warcrafttavern.com/wow-classic/guides/glossary-abbreviations-acronyms/) | personal message |
| `/w` | whisper the poster | en | [MMO](https://mein-mmo.de/wow-sprache-verwirrend-beispiel/) | '/w me for inv' |
| `whisper me` | whisper the poster | en | [BARK](https://www.curseforge.com/wow/addons/tradebarker) |  |
| `tip` | voluntary payment | en | [TIPPSA](https://us.forums.blizzard.com/en/wow/t/gold-tipping-psa-enchanting/1365221) | AMBIGUOUS. forum thread shows crafters who treat it as owed |
| `tips` | voluntary payment | en | [TIPPSA](https://us.forums.blizzard.com/en/wow/t/gold-tipping-psa-enchanting/1365221) |  |
| `tipping` | voluntary payment | en | [ENG09](https://www.engadget.com/2009/04/29/wow-rookie-the-art-of-conducting-business-in-2-trade/) | 'tipping 5g' = the amount offered by the requester |
| `tips are welcome` | voluntary payment | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | 'for free, but tips are welcome' |
| `free` | price zero | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | AMBIGUOUS. price 0; tip may still be expected |
| `no charge` | price zero | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) |  |
| `fee` | fixed service price | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | 'a fee of Xg plus materials' |
| `service fee` | fixed service price | en | [TIPPSA](https://us.forums.blizzard.com/en/wow/t/gold-tipping-psa-enchanting/1365221) |  |
| `minimum` | price floor | en | [TIPPSA](https://us.forums.blizzard.com/en/wow/t/gold-tipping-psa-enchanting/1365221) | '20g tip should be the MINIMUM' |
| `tell me your price` | price requested from the other party | en | [TIPPSA](https://us.forums.blizzard.com/en/wow/t/gold-tipping-psa-enchanting/1365221) |  |
| `paying` | poster pays | en | [GIS](https://www.curseforge.com/wow/addons/guilditemscanner) |  |
| `obo` | or best offer (negotiable) | en | common knowledge – unverified | not present in any fetched glossary |
| `ono` | or nearest offer (negotiable) | en | common knowledge – unverified | British usage |
| `firm` | price not negotiable | en | common knowledge – unverified |  |
| `neg` | negotiable | en | common knowledge – unverified |  |
| `negotiable` | negotiable | en | common knowledge – unverified |  |
| `name your price` | price requested from the other party | en | common knowledge – unverified |  |
| `paying well` | poster pays, no amount | en | common knowledge – unverified |  |
| `tips appreciated` | voluntary payment | en | common knowledge – unverified | exact phrase not found; 'tips are welcome' was |
| `gold first` | payment order | en | common knowledge – unverified |  |
| `trade window` | delivery by direct trade | en | common knowledge – unverified |  |
| `mail` | delivery by mail | en | common knowledge – unverified | AMBIGUOUS. also armour type |
| `min` | price floor | en | common knowledge – unverified | AMBIGUOUS. also 'minutes' |
| `tg` | voluntary payment | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | Trinkgeld (tip) - not 'Tauschgeschäft' |
| `trinkgeld` | voluntary payment | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `trinkgold` | voluntary payment | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | pun/variant of Trinkgeld listed by LFGBB |
| `vhb` | negotiable | de | common knowledge – unverified | Verhandlungsbasis; search summary only |
| `fp` | price not negotiable | de | common knowledge – unverified | AMBIGUOUS. Festpreis; collides with 'flight path' (verified EN meaning) |
| `nachnahme` | cash on delivery (mail) | de | common knowledge – unverified | official German term for COD mail |
| `pourboire` | voluntary payment | fr | common knowledge – unverified |  |
| `mp` | whisper the poster | fr | common knowledge – unverified | message privé |
| `propina` | voluntary payment | es | common knowledge – unverified |  |
| `чай` | voluntary payment | ru | common knowledge – unverified | 'tea' = tip; not found in sources |
| `пм` | whisper the poster | ru | common knowledge – unverified |  |
| `dricks` | voluntary payment | sv | common knowledge – unverified | no Swedish source found |

## 3. Price formats

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `g` | gold | en | [TTH](https://www.tentonhammer.com/guides/game-terms) | 'c, s, g' used after a number to show a price; '20g', '5g' in forum posts |
| `s` | silver | en | [TTH](https://www.tentonhammer.com/guides/game-terms) | '50s' on the Enchanter addon page |
| `c` | copper | en | [TTH](https://www.tentonhammer.com/guides/game-terms) |  |
| `{n}g` | n gold | en | [TIPPSA](https://us.forums.blizzard.com/en/wow/t/gold-tipping-psa-enchanting/1365221) | no space: '20g', '5g', '1g', '50g' |
| `{n}-{m}g` | price range n to m gold | en | [TIPPSA](https://us.forums.blizzard.com/en/wow/t/gold-tipping-psa-enchanting/1365221) | '5-10g', '16-20g', '50-60g' |
| `{n}g+` | at least n gold | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | '200g+' |
| `a piece` | per unit | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | '50-60g a piece' |
| `xg` | placeholder price | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | 'a fee of Xg plus materials' |
| `{n} g` | n gold | en | common knowledge – unverified | space before unit |
| `gp` | gold | en | common knowledge – unverified |  |
| `gold` | gold | en | common knowledge – unverified | AMBIGUOUS. also the commodity in RMT spam |
| `silver` | silver | en | common knowledge – unverified | AMBIGUOUS. also silver ore/bar |
| `{n}g{m}s` | n gold m silver | en | common knowledge – unverified | '5g50s' |
| `{n}.{m}g` | decimal gold | en | common knowledge – unverified | '5.5g' |
| `{n},{m}g` | decimal gold | de | common knowledge – unverified | AMBIGUOUS. EU decimal comma '5,5g'; collides with list separators |
| `k` | thousand gold | en | common knowledge – unverified | '1k', '1.5k'; rare at Classic price levels |
| `ea` | per unit | en | common knowledge – unverified |  |
| `each` | per unit | en | common knowledge – unverified |  |
| `/ea` | per unit | en | common knowledge – unverified |  |
| `per` | per unit | en | common knowledge – unverified | AMBIGUOUS. '5g per' vs 'per stack' |
| `/stack` | per stack | en | common knowledge – unverified |  |
| `per stack` | per stack | en | common knowledge – unverified |  |
| `/stk` | per stack | en | common knowledge – unverified | AMBIGUOUS. in German 'Stk' = Stück (piece) |
| `for all` | total price for the lot | en | common knowledge – unverified |  |
| `b/o` | buyout price | en | common knowledge – unverified | auction-style post; no evidence found in fetched pages |
| `bo` | buyout price | en | common knowledge – unverified | AMBIGUOUS. also 'best offer' |
| `c/o` | current offer | en | common knowledge – unverified | no evidence found |
| `s/b` | starting bid | en | common knowledge – unverified | no evidence found |
| `offers` | price open | en | common knowledge – unverified | 'taking offers' |
| `pro stück` | per unit | de | common knowledge – unverified |  |
| `pro stack` | per stack | de | common knowledge – unverified |  |
| `je` | per unit | de | common knowledge – unverified | AMBIGUOUS. |
| `po` | gold | fr | common knowledge – unverified | pièces d'or; not in the fetched French lexicon |
| `pa` | silver | fr | common knowledge – unverified | pièces d'argent |
| `l'unité` | per unit | fr | common knowledge – unverified |  |
| `oro` | gold | es | common knowledge – unverified |  |
| `c/u` | per unit | es | common knowledge – unverified | cada uno |
| `г` | gold | ru | common knowledge – unverified |  |
| `голд` | gold | ru | common knowledge – unverified |  |
| `з` | gold | ru | common knowledge – unverified | AMBIGUOUS. золото |
| `шт` | per unit | ru | common knowledge – unverified | штука |
| `st` | per unit | sv | common knowledge – unverified | AMBIGUOUS. styck; collides with Sunken Temple; no Swedish source found |

Notes:

- Verified written forms are limited to number + `g`/`s`/`c` with no space, hyphen ranges, a trailing `+`, and "a piece". Everything else in the table is unverified and should be confirmed against captured chat.
- A hyphen range in a sell post is a negotiable band; in a buy or tip context it is what the poster will pay.
- `k` and decimal forms need a guard: at Classic price levels `1.5k` is rare, and `5,5g` collides with comma-separated item lists.

## 4. Quantity formats

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `stack` | one inventory stack | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | AMBIGUOUS. stack size depends on the item (5, 10, 20 ...) |
| `{n}x` | quantity n | en | common knowledge – unverified | '20x [item]' |
| `x{n}` | quantity n | en | common knowledge – unverified | '[item] x20' |
| `({n})` | quantity n | en | common knowledge – unverified | AMBIGUOUS. also bag slot counts and skill levels |
| `{n} stacks` | n stacks | en | common knowledge – unverified |  |
| `stacks` | several stacks | en | common knowledge – unverified |  |
| `a stack of` | one stack | en | common knowledge – unverified |  |
| `full stack` | one stack | en | common knowledge – unverified |  |
| `stax` | stacks | en | common knowledge – unverified |  |
| `stk` | stack | en | common knowledge – unverified | AMBIGUOUS. LFGBB lists 'stk' as a Stockade tag; German 'Stk' = piece |
| `{n}+` | n or more | en | common knowledge – unverified | '200+' |
| `lots of` | unspecified large quantity | en | common knowledge – unverified |  |
| `all your` | buying any quantity | en | common knowledge – unverified | 'WTB all your [item]' |
| `bulk` | large quantity | en | common knowledge – unverified |  |
| `stapel` | stack | de | common knowledge – unverified |  |
| `stück` | units | de | common knowledge – unverified |  |
| `pile` | stack | fr | common knowledge – unverified |  |
| `стак` | stack | ru | common knowledge – unverified |  |
| `стаки` | stacks | ru | common knowledge – unverified |  |
| `шт` | units | ru | common knowledge – unverified |  |
| `stackar` | stacks | sv | common knowledge – unverified | no Swedish source found |

## 5. Materials terms

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `mats` | crafting materials | en | [ABBR](https://warcraft.wiki.gg/wiki/Abbreviation_guide) |  |
| `the mats` | crafting materials | en | [TIPPSA](https://us.forums.blizzard.com/en/wow/t/gold-tipping-psa-enchanting/1365221) | 'bring you the mats' = customer supplies |
| `providing the mats` | crafter supplies materials | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | AMBIGUOUS. who provides is read from the subject of the sentence |
| `mats provided` | crafter supplies materials | en | [CALG](https://www.curseforge.com/wow/addons/calgs-enchanter) | AMBIGUOUS. treated as a seller advert by Calg's Enchanter; in a request it would mean the customer has them |
| `plus materials` | price excludes materials | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | 'a fee of Xg plus materials' |
| `reagents` | crafting materials | en | [TTH](https://www.tentonhammer.com/guides/game-terms) | AMBIGUOUS. strictly spell reagents; the client labels recipe inputs 'Reagents:' |
| `your mats` | customer supplies materials | en | common knowledge – unverified | AMBIGUOUS. 'your' is relative to the poster's role: in an offer the customer, in a request the crafter |
| `ur mats` | customer supplies materials | en | common knowledge – unverified | AMBIGUOUS. |
| `my mats` | poster supplies materials | en | common knowledge – unverified | AMBIGUOUS. |
| `have mats` | poster supplies materials | en | common knowledge – unverified | typical in requests |
| `got mats` | poster supplies materials | en | common knowledge – unverified |  |
| `all mats` | poster supplies all materials | en | common knowledge – unverified |  |
| `own mats` | poster supplies materials | en | common knowledge – unverified |  |
| `om` | own mats | en | common knowledge – unverified | AMBIGUOUS. no evidence found for this abbreviation; do not parse |
| `mats + tip` | customer supplies materials and tips | en | common knowledge – unverified |  |
| `free with mats` | price zero if customer supplies materials | en | common knowledge – unverified | exact phrase not found |
| `your mats or mine` | either party may supply materials | en | common knowledge – unverified | AMBIGUOUS. two prices usually follow |
| `eure mats` | customer supplies materials | de | common knowledge – unverified |  |
| `mats vorhanden` | poster supplies materials | de | common knowledge – unverified |  |
| `eigene mats` | poster supplies materials | de | common knowledge – unverified | AMBIGUOUS. |
| `reagenzien` | crafting materials | de | [PE_L](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/PELocalization_classic.lua) | client label 'Reagenzien:' |
| `composants` | crafting materials | fr | [PE_L](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/PELocalization_classic.lua) | client label 'composants :' |
| `compos` | crafting materials | fr | common knowledge – unverified | short for composants |
| `vos compos` | customer supplies materials | fr | common knowledge – unverified |  |
| `tus mats` | customer supplies materials | es | common knowledge – unverified |  |
| `реги` | crafting materials | ru | common knowledge – unverified | short for реагенты |
| `ваши реги` | customer supplies materials | ru | common knowledge – unverified |  |
| `dina mats` | customer supplies materials | sv | common knowledge – unverified | no Swedish source found |

What is real: `mats` itself, "providing the mats", "bring you the mats", "plus materials" and "mats provided" were all found. The possessive forms (`your mats`, `ur mats`, `my mats`, `have mats`) were not found verbatim in any fetched page; they are unmistakable but unverified. `OM` as "own mats" was not found anywhere and should not be parsed.

## 6. Professions

Professions confirmed for WoW Forever ([FOREVER](https://warcraft.wiki.gg/wiki/WoW_Forever), [WT_PROF](https://www.warcrafttavern.com/forever/guides/professions/)): primary Alchemy, Blacksmithing, Enchanting, Engineering, Herbalism, Leatherworking, Mining, Skinning, Tailoring (two per character); secondary Cooking, First Aid, Fishing (all three). No new profession is named. Jewelcrafting and Inscription are not in either list; the only explicit statement that Jewelcrafting is absent is a reader comment, so treat it as "not listed" rather than "confirmed removed". Blacksmithing, Engineering and Leatherworking have specialisations in Forever, but the specialisation names were not given in the fetched pages.

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `alch` | Alchemy | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | also 'an alchemist' |
| `bs` | Blacksmithing | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | AMBIGUOUS. also Beaststalker Armor (same wiki page) |
| `chant` | Enchanting | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | also 'chanting' |
| `enchanter` | Enchanting | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `lw` | Leatherworking | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) |  |
| `eng` | Engineering | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) |  |
| `engi` | Engineering | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) |  |
| `engy` | Engineering | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) |  |
| `fa` | First Aid | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) |  |
| `xmute` | Alchemy | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) | transmute; a cooldown service |
| `de` | Enchanting | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | AMBIGUOUS. disenchant; also German locale code and the German word list |
| `tailor` | Tailoring | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) |  |
| `patt` | Tailoring | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | AMBIGUOUS. pattern (recipe); patterns are also Leatherworking recipes |
| `lockpick` | Lockpicking | en | [ASS](https://wowinterface.com/downloads/info10116-ASSinTrade.html) | rogue skill, not a profession |
| `ench` | Enchanting | en | [CALG](https://www.curseforge.com/wow/addons/calgs-enchanter) | 'ench pls' |
| `chanter` | Enchanting | en | common knowledge – unverified |  |
| `smith` | Blacksmithing | en | common knowledge – unverified |  |
| `armorsmith` | Blacksmithing | en | common knowledge – unverified | specialisation; Forever names not confirmed |
| `weaponsmith` | Blacksmithing | en | common knowledge – unverified | specialisation; Forever names not confirmed |
| `dragonscale` | Leatherworking | en | common knowledge – unverified | AMBIGUOUS. specialisation and item-name prefix |
| `elemental lw` | Leatherworking | en | common knowledge – unverified | specialisation |
| `tribal` | Leatherworking | en | common knowledge – unverified | specialisation |
| `alchemist` | Alchemy | en | common knowledge – unverified |  |
| `transmute` | Alchemy | en | common knowledge – unverified |  |
| `arcanite cd` | Alchemy | en | common knowledge – unverified | arcanite transmute cooldown |
| `engineer` | Engineering | en | common knowledge – unverified |  |
| `gnomish` | Engineering | en | common knowledge – unverified | AMBIGUOUS. specialisation and item-name prefix |
| `goblin` | Engineering | en | common knowledge – unverified | AMBIGUOUS. specialisation and item-name prefix |
| `jc` | Jewelcrafting | en | common knowledge – unverified | not in Forever's profession list; treat as unknown token |
| `inscription` | Inscription | en | common knowledge – unverified | not in Forever's profession list |
| `miner` | Mining | en | common knowledge – unverified |  |
| `smelting` | Mining | en | common knowledge – unverified |  |
| `herb` | Herbalism | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | AMBIGUOUS. appears in enchant tags ('herb to glove'); also the items |
| `skinner` | Skinning | en | common knowledge – unverified |  |
| `cook` | Cooking | en | common knowledge – unverified |  |
| `lp` | Lockpicking | en | common knowledge – unverified |  |
| `verzauberer` | Enchanting | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `vz` | Enchanting | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `schneider` | Tailoring | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `alchimie` | Alchemy | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `schlossknacken` | Lockpicking | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | also 'schloßknacken' |
| `schmied` | Blacksmithing | de | common knowledge – unverified |  |
| `lederer` | Leatherworking | de | common knowledge – unverified |  |
| `ingi` | Engineering | de | common knowledge – unverified |  |
| `enchanteur` | Enchanting | fr | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `forgeron` | Blacksmithing | fr | common knowledge – unverified |  |
| `couturier` | Tailoring | fr | common knowledge – unverified |  |
| `encantador` | Enchanting | es | common knowledge – unverified |  |
| `herrero` | Blacksmithing | es | common knowledge – unverified |  |
| `чант` | Enchanting | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `чары` | Enchanting | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `кузнец` | Blacksmithing | ru | common knowledge – unverified |  |
| `алхимик` | Alchemy | ru | common knowledge – unverified |  |

## 7. Services

### 7a. Services and dungeon tokens used in boost ads

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `port` | mage portal | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | LFGBB travel tag |
| `portal` | mage portal | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `tele` | mage teleport | en | [ABBR](https://warcraft.wiki.gg/wiki/Abbreviation_guide) |  |
| `tp` | mage teleport | en | [ABBR](https://warcraft.wiki.gg/wiki/Abbreviation_guide) | AMBIGUOUS. also Tower Point / Town Portal |
| `port to {city}` | mage portal | en | [ENG09](https://www.engadget.com/2009/04/29/wow-rookie-the-art-of-conducting-business-in-2-trade/) | 'WTB port to Exodar' |
| `sum` | warlock summon | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. LFGBB travel tag; also English word |
| `summ` | warlock summon | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `summon` | warlock summon | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `summons` | warlock summon | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `summoning` | warlock summon | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `lockpick` | lockpicking | en | [ASS](https://wowinterface.com/downloads/info10116-ASSinTrade.html) |  |
| `lockpicking` | lockpicking | en | [TB](https://www.curseforge.com/wow/addons/trade-board) | service type covered by Trade Board |
| `lockbox` | lockpicking | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | 'need a rogue to open my [Eternium Lockbox]' |
| `water` | mage food/water | en | [TB](https://www.curseforge.com/wow/addons/trade-board) | AMBIGUOUS. service type covered by Trade Board; also many item names |
| `food` | mage food/water | en | [TB](https://www.curseforge.com/wow/addons/trade-board) | AMBIGUOUS. |
| `table` | mage food/water | en | [ABBR](https://warcraft.wiki.gg/wiki/Abbreviation_guide) | AMBIGUOUS. Ritual of Refreshment (retail origin) |
| `pl` | power leveling | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | AMBIGUOUS. also party leader |
| `boosting` | boost | en | [JH](https://worldofwarcraft.judgehype.com/lexique/) | paid service to finish content |
| `run` | boost | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. LFGBB group suffix tag ('run', 'runs'); a boost only with a price or 'boost/carry' |
| `xmute` | cooldown sale | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) |  |
| `orb run` | group ad (not a listing) | en | [WT](https://www.warcrafttavern.com/wow-classic/guides/glossary-abbreviations-acronyms/) | AMBIGUOUS. Strat Live gold-farm group splitting Righteous Orbs |
| `sellables reserved` | group ad (not a listing) | en | [WT](https://www.warcrafttavern.com/wow-classic/guides/glossary-abbreviations-acronyms/) | carry group keeping tradeable drops |
| `boost` | boost | en | common knowledge – unverified |  |
| `carry` | boost | en | common knowledge – unverified |  |
| `powerlevel` | power leveling | en | common knowledge – unverified |  |
| `lp` | lockpicking | en | common knowledge – unverified |  |
| `open boxes` | lockpicking | en | common knowledge – unverified |  |
| `lock summon` | warlock summon | en | common knowledge – unverified |  |
| `mage water` | mage food/water | en | common knowledge – unverified |  |
| `mooncloth cd` | cooldown sale | en | common knowledge – unverified |  |
| `arcanite xmute` | cooldown sale | en | common knowledge – unverified |  |
| `salt shaker cd` | cooldown sale | en | common knowledge – unverified |  |
| `schliesskassetten` | lockpicking | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | also 'schließkassetten' |
| `kassetten` | lockpicking | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | lockboxes |
| `schlossknacken` | lockpicking | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `portal nach` | mage portal | de | common knowledge – unverified |  |
| `beschwörung` | warlock summon | de | common knowledge – unverified |  |
| `tp` | mage portal | fr | [JH](https://worldofwarcraft.judgehype.com/lexique/) | AMBIGUOUS. Town Portal |
| `invoc` | warlock summon | fr | common knowledge – unverified |  |
| `порт` | mage portal | ru | common knowledge – unverified |  |
| `сумон` | warlock summon | ru | common knowledge – unverified |  |
| `rfc` | Ragefire Chasm | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `wc` | Wailing Caverns | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. dungeon token; also 'wrong chat' |
| `vc` | The Deadmines | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `dm` | The Deadmines | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. also Dire Maul |
| `sfk` | Shadowfang Keep | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `stocks` | The Stockade | en | [WT](https://www.warcrafttavern.com/wow-classic/guides/glossary-abbreviations-acronyms/) | dungeon token; LFGBB also has 'stk', 'stock' |
| `bfd` | Blackfathom Deeps | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `gnomer` | Gnomeregan | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `rfk` | Razorfen Kraul | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `sm` | Scarlet Monastery | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | wings: gy, lib, arm, cath |
| `rfd` | Razorfen Downs | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `uld` | Uldaman | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | also 'ulda' |
| `zf` | Zul'Farrak | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `mara` | Maraudon | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `st` | Sunken Temple | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. short token; collides with other uses |
| `brd` | Blackrock Depths | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `lbrs` | Lower Blackrock Spire | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `ubrs` | Upper Blackrock Spire | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `strat` | Stratholme | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | 'live', 'ud' |
| `scholo` | Scholomance | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | dungeon token |
| `dme` | Dire Maul East | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | 'jumprun' |
| `dmt` | Dire Maul North (tribute) | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | also 'trib', 'tribute' |
| `zg` | Zul'Gurub | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | raid token |
| `mc` | Molten Core | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. also Mind Control |
| `ony` | Onyxia's Lair | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | raid token |
| `bwl` | Blackwing Lair | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | raid token |

### 7b. Enchant names and shorthand

`maps_to` uses the client spell name. Values come from two addon dictionaries; the Enchanter tag list is TBC-era and includes enchants that do not exist at level 60.

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `crusader` | Enchant Weapon - Crusader | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `fiery` | Enchant Weapon - Fiery Weapon | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | also KAZ and PE_V |
| `lifesteal` | Enchant Weapon - Lifestealing | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `life steal` | Enchant Weapon - Lifestealing | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `icy chill` | Enchant Weapon - Icy Chill | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `unholy` | Enchant Weapon - Unholy Weapon | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `demonslaying` | Enchant Weapon - Demonslaying | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `beastslayer` | Enchant Weapon - Lesser Beastslayer | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) | AMBIGUOUS. lesser vs minor |
| `winter's might` | Enchant Weapon - Winter's Might | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `+15 agi` | Enchant Weapon - Agility | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | AMBIGUOUS. with the plus sign the Enchanter tags map it to the weapon enchant |
| `15 agi` | Enchant Gloves - Superior Agility | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | AMBIGUOUS. without the plus sign the Enchanter tags map it to gloves; needs a slot word to be sure |
| `superior agility` | Enchant Gloves - Superior Agility | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `+15 str` | Enchant Weapon - Strength | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) | AMBIGUOUS. '15 str' is tagged as a glove enchant in the Enchanter (TBC) tags |
| `55 heal` | Enchant Weapon - Healing Power | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | PE_V display '+55 Heal Power' |
| `+55 healing` | Enchant Weapon - Healing Power | en | [PE_F](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Forever.lua) | Forever table display '+55 Healing, +19 Spell Dmg' |
| `30 sp` | Enchant Weapon - Spell Power | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | PE_V display '+30 Spell Dmg' |
| `+30 spell dmg` | Enchant Weapon - Spell Power | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `+22 int` | Enchant Weapon - Mighty Intellect | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `20 spirit` | Enchant Weapon - Mighty Spirit | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | PE_F shows +22 Spirit in Forever |
| `+5 dmg` | Enchant Weapon - Superior Striking | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) | AMBIGUOUS. also 2H Impact (+5) in the vanilla table |
| `2h agi` | Enchant 2H Weapon - Agility | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) | '+25 Agi' |
| `+25 agi` | Enchant 2H Weapon - Agility | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `+9 dmg` | Enchant 2H Weapon - Superior Impact | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `minor speed` | Enchant Boots - Minor Speed | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | 8% in the vanilla table, 4% in the Forever table |
| `speed to boot` | Enchant Boots - Minor Speed | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | AMBIGUOUS. Forever adds a separate 'Enchant Boots - Speed' (PE_F) |
| `minor movespeed` | Enchant Boots - Minor Speed | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `+7 agi` | Enchant Boots - Greater Agility | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) | AMBIGUOUS. same value on gloves (Greater Agility) in vanilla |
| `+7 stam` | Enchant Boots - Greater Stamina | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) | AMBIGUOUS. same value on bracer and shield |
| `+9 str` | Enchant Bracer - Superior Strength | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) | '+9 str bracers' |
| `+9 stam` | Enchant Bracer - Superior Stamina | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `+7 int` | Enchant Bracer - Greater Intellect | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `24 healing` | Enchant Bracer - Healing Power | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `+4 mp5` | Enchant Bracer - Mana Regeneration | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) | also 'mana regen' |
| `+4 stat` | Enchant Chest - Greater Stats | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | also '4 stat', '4 to chest' |
| `greater stat` | Enchant Chest - Greater Stats | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `+4 all stats` | Enchant Chest - Greater Stats | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `+3 stats` | Enchant Chest - Stats | en | [ENCH_CF](https://www.curseforge.com/wow/addons/enchanter-classic) | also '3 stats' |
| `+100 health` | Enchant Chest - Major Health | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) | not present in the Forever table portion read |
| `+100 mana` | Enchant Chest - Major Mana | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) | not present in the Forever table portion read |
| `+5 all res` | Enchant Cloak - Greater Resistance | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `fire res` | Enchant Cloak - Greater Fire Resistance | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | AMBIGUOUS. lesser/normal/greater variants |
| `nature res` | Enchant Cloak - Greater Nature Resistance | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `+70 armor` | Enchant Cloak - Superior Defense | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) |  |
| `dodge` | Enchant Cloak - Dodge | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `stealth` | Enchant Cloak - Stealth | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `subtlety` | Enchant Cloak - Subtlety | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `threat` | Enchant Gloves - Threat | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `riding skill` | Enchant Gloves - Riding Skill | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `riding speed` | Enchant Gloves - Riding Skill | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `+riding` | Enchant Gloves - Riding Skill | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `minor haste` | Enchant Gloves - Minor Haste | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) | short name 'haste' |
| `20 fire` | Enchant Gloves - Fire Power | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `20 frost` | Enchant Gloves - Frost Power | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `20 shadow` | Enchant Gloves - Shadow Power | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `+30 healing` | Enchant Gloves - Healing Power | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | +35 in the Forever table |
| `advanced herb` | Enchant Gloves - Advanced Herbalism | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `advanced mining` | Enchant Gloves - Advanced Mining | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `mongoose` | Enchant Weapon - Mongoose | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | TBC enchant; not in vanilla; not seen in the Forever table portion read |
| `agi` | agility | en | [ENCH_CF](https://www.curseforge.com/wow/addons/enchanter-classic) | stat shorthand |
| `stam` | stamina | en | [ENCH_CF](https://www.curseforge.com/wow/addons/enchanter-classic) | stat shorthand |
| `str` | strength | en | [ENCH_CF](https://www.curseforge.com/wow/addons/enchanter-classic) | stat shorthand |
| `hp` | health | en | [ENCH_CF](https://www.curseforge.com/wow/addons/enchanter-classic) | stat shorthand |
| `int` | intellect | en | [PE_V](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Vanilla.lua) | stat shorthand |
| `sp` | spell power | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | AMBIGUOUS. '30 sp', 'sp to bracer' |
| `mp5` | mana per 5 seconds | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |  |
| `wep` | weapon slot | en | [ENCH_CF](https://www.curseforge.com/wow/addons/enchanter-classic) | slot shorthand |
| `2h` | two-handed weapon slot | en | [ENCH_CF](https://www.curseforge.com/wow/addons/enchanter-classic) | also 'two hand' |
| `wrist` | bracer slot | en | [ENCH_CF](https://www.curseforge.com/wow/addons/enchanter-classic) |  |
| `boot` | boots slot | en | [ENCH_CF](https://www.curseforge.com/wow/addons/enchanter-classic) |  |
| `back` | cloak slot | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | 'agility to back' |
| `hand` | gloves slot | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | 'herb to hand' |
| `feet` | boots slot | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | 'speed to feet' |
| `crus` | Enchant Weapon - Crusader | en | common knowledge – unverified | not present in either addon tag list |
| `crusade` | Enchant Weapon - Crusader | en | common knowledge – unverified |  |
| `greater stats` | Enchant Chest - Greater Stats | en | common knowledge – unverified | prefix 'greater stat' is verified |
| `spell power` | Enchant Weapon - Spell Power | en | common knowledge – unverified | AMBIGUOUS. several slots carry spell power |
| `healing power` | Enchant Weapon - Healing Power | en | common knowledge – unverified | AMBIGUOUS. weapon, bracer and gloves variants |
| `necklace` | Enchant Necklace - (Agility / Deflection / Healing Power / Spell Power / Strength) | en | [PE_F](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Forever.lua) | AMBIGUOUS. slot not enchantable in vanilla; listed in ProEnchanters' Forever table |
| `off-hand` | Enchant Off-Hand - (Superior Intellect / Wisdom / Excellent Spirit) | en | [PE_F](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Forever.lua) | AMBIGUOUS. listed in ProEnchanters' Forever table |
| `boots speed` | Enchant Boots - Speed | en | [PE_F](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Forever.lua) | AMBIGUOUS. 8% in the Forever table, alongside Minor Speed 4% |
| `lotus claw` | Enchant Gloves - Lotus Claw | en | [PE_F](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Forever.lua) | Forever table |
| `insight` | Enchant Weapon - Insight | en | [PE_F](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Forever.lua) | Forever table |
| `recovery` | Enchant Weapon - Recovery | en | [PE_F](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Forever.lua) | Forever table |
| `revelation` | Enchant Weapon - Revelation | en | [PE_F](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Forever.lua) | Forever table |
| `spellblasting` | Enchant 2H Weapon - Spellblasting | en | [PE_F](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Forever.lua) | +65 spell power |

## 8. Item nicknames and aliases

Only quality classes, bind types and a handful of nicknames could be verified. Full item names are the original Classic names; Forever may have renamed or re-statted items, which was not checked. `ETB` was not found with any meaning and is omitted from the JSON.

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `blues` | rare-quality items | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | quality class, not one item |
| `greens` | uncommon-quality items | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | quality class |
| `epics` | epic-quality items | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | also 'purples' |
| `purples` | epic-quality items | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) |  |
| `grays` | poor-quality items | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) |  |
| `boe` | Bind on Equip | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) | tradeable until equipped |
| `bop` | Bind on Pickup | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) | AMBIGUOUS. not tradeable; also Blessing of Protection |
| `bou` | Bind on Use | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) |  |
| `pot` | potion | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) |  |
| `hs` | Hearthstone | en | [ABBR](https://warcraft.wiki.gg/wiki/Abbreviation_guide) | AMBIGUOUS. also Healthstone |
| `patt` | Pattern | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | recipe item; also 'patts' |
| `twink` | low-level character with top gear | en | [ABBR](https://warcraft.wiki.gg/wiki/Abbreviation_guide) | 'twink gear' = BoE gear for level brackets |
| `vendor trash` | items only worth vendoring | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | also 'vt' |
| `xl` | Goblin Jumper Cables XL | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) |  |
| `shard` | disenchant roll / enchanting shard | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | AMBIGUOUS. wiki meaning is the loot rule; in trade it is the material |
| `sc` | Shadowcraft Armor | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | AMBIGUOUS. also Scarlet side of Stratholme |
| `bf` | Bloodfang Armor | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | AMBIGUOUS. also Blood Furnace in later eras |
| `ds` | Dragonstalker Armor | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | AMBIGUOUS. also Darkshire |
| `gs` | Giantstalker Armor | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | AMBIGUOUS. also Goldshire |
| `t1` | tier 1 raid set | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) | t0/t0.5 for dungeon sets |
| `fr gear` | fire resistance gear | en | [TTH](https://www.tentonhammer.com/guides/game-terms) |  |
| `orbs` | Righteous Orb | en | [WT](https://www.warcrafttavern.com/wow-classic/guides/glossary-abbreviations-acronyms/) | AMBIGUOUS. from 'orb run' (Strat Live); 'orb' alone is ambiguous |
| `lockbox` | lockbox item (e.g. Eternium Lockbox) | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | AMBIGUOUS. family of items |
| `hoj` | Hand of Justice | en | common knowledge – unverified | AMBIGUOUS. the wiki redirects 'HoJ' to the paladin spell Hammer of Justice; the trinket reading is common knowledge. The trinket is BoP and cannot be sold |
| `edgies` | Edgemaster's Handguards | en | common knowledge – unverified |  |
| `edgemasters` | Edgemaster's Handguards | en | common knowledge – unverified |  |
| `lionheart` | Lionheart Helm | en | common knowledge – unverified | crafted; sold as a craft service |
| `dft` | Drake Fang Talisman | en | common knowledge – unverified | BoP raid drop: appears in raid/GDKP ads, not item listings |
| `sgc` | Savage Gladiator Chain | en | common knowledge – unverified | BoP dungeon drop: appears in group ads |
| `freezing band` | Freezing Band | en | common knowledge – unverified |  |
| `krol` | Krol Blade | en | common knowledge – unverified |  |
| `soj` | Seal of Justice | en | common knowledge – unverified | AMBIGUOUS. no trade-item reading found for vanilla; do not map to an item |
| `devilsaur set` | Devilsaur Armor (Devilsaur Gauntlets + Devilsaur Leggings) | en | common knowledge – unverified |  |
| `devilsaur gloves` | Devilsaur Gauntlets | en | common knowledge – unverified |  |
| `devilsaur legs` | Devilsaur Leggings | en | common knowledge – unverified |  |
| `devilsaur` | Devilsaur Leather | en | common knowledge – unverified | AMBIGUOUS. leather or the crafted set |
| `lotus` | Black Lotus | en | common knowledge – unverified | AMBIGUOUS. Forever also has a 'Death Lotus' reference in an enchant (PE_F) |
| `black lotus` | Black Lotus | en | common knowledge – unverified |  |
| `arcanite` | Arcanite Bar | en | common knowledge – unverified | AMBIGUOUS. also Arcanite Reaper etc. |
| `thorium` | Thorium Bar | en | common knowledge – unverified | AMBIGUOUS. bar or ore |
| `lbs` | Large Brilliant Shard | en | common knowledge – unverified | AMBIGUOUS. near 'lbrs'/'lrbs' dungeon tokens |
| `gee` | Greater Eternal Essence | en | common knowledge – unverified |  |
| `illusion dust` | Illusion Dust | en | common knowledge – unverified |  |
| `dream dust` | Dream Dust | en | common knowledge – unverified |  |
| `righteous orb` | Righteous Orb | en | common knowledge – unverified |  |
| `gfpp` | Greater Fire Protection Potion | en | common knowledge – unverified | search summary only |
| `gspp` | Greater Shadow Protection Potion | en | common knowledge – unverified |  |
| `gnpp` | Greater Nature Protection Potion | en | common knowledge – unverified |  |
| `gapp` | Greater Arcane Protection Potion | en | common knowledge – unverified |  |
| `gfrpp` | Greater Frost Protection Potion | en | common knowledge – unverified |  |
| `fap` | Free Action Potion | en | common knowledge – unverified | search summary only |
| `lip` | Limited Invulnerability Potion | en | common knowledge – unverified | search summary only |
| `mmp` | Major Mana Potion | en | common knowledge – unverified |  |
| `mhp` | Major Healing Potion | en | common knowledge – unverified |  |
| `major mana` | Major Mana Potion | en | common knowledge – unverified | AMBIGUOUS. also 'Enchant Chest - Major Mana' (PE_V) |
| `titans` | Flask of the Titans | en | common knowledge – unverified |  |
| `flask of titans` | Flask of the Titans | en | common knowledge – unverified |  |
| `sup power` | Flask of Supreme Power | en | common knowledge – unverified |  |
| `dist wisdom` | Flask of Distilled Wisdom | en | common knowledge – unverified |  |
| `zg coins` | Zul'Gurub coins (nine coin items) | en | common knowledge – unverified | AMBIGUOUS. family of items |
| `bijous` | Hakkari Bijou (five colours) | en | common knowledge – unverified | AMBIGUOUS. family of items |
| `pristine black diamond` | Pristine Black Diamond | en | common knowledge – unverified |  |
| `dark iron ore` | Dark Iron Ore | en | common knowledge – unverified |  |
| `dark iron bars` | Dark Iron Bar | en | common knowledge – unverified |  |
| `fiery core` | Fiery Core | en | common knowledge – unverified |  |
| `lava core` | Lava Core | en | common knowledge – unverified |  |
| `core leather` | Core Leather | en | common knowledge – unverified |  |
| `runecloth` | Runecloth | en | common knowledge – unverified | AMBIGUOUS. prefix of Runecloth Bag and gear |
| `mageweave` | Mageweave Cloth | en | common knowledge – unverified | AMBIGUOUS. |
| `felcloth` | Felcloth | en | common knowledge – unverified | AMBIGUOUS. |
| `mooncloth` | Mooncloth | en | common knowledge – unverified | AMBIGUOUS. prefix of Mooncloth Bag and gear |
| `runecloth bag` | Runecloth Bag | en | common knowledge – unverified |  |
| `mooncloth bag` | Mooncloth Bag | en | common knowledge – unverified |  |
| `bottomless bag` | Bottomless Bag | en | common knowledge – unverified |  |
| `traveler's backpack` | Traveler's Backpack | en | common knowledge – unverified |  |
| `16 slot` | 16-slot bag | en | common knowledge – unverified | AMBIGUOUS. size descriptor; several bags qualify |
| `14 slotters` | 14-slot bags | en | common knowledge – unverified | AMBIGUOUS. size descriptor |
| `pattern` | Pattern (Tailoring/Leatherworking recipe) | en | common knowledge – unverified |  |
| `plans` | Plans (Blacksmithing recipe) | en | common knowledge – unverified |  |
| `schematic` | Schematic (Engineering recipe) | en | common knowledge – unverified |  |
| `formula` | Formula (Enchanting recipe) | en | common knowledge – unverified |  |
| `recipe` | Recipe (Alchemy/Cooking recipe) | en | common knowledge – unverified | AMBIGUOUS. also generic for any recipe |
| `twink gear` | BoE gear for low-level PvP brackets | en | common knowledge – unverified | AMBIGUOUS. class of items |

## 9. Locations

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `if` | Ironforge | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | AMBIGUOUS. also the English word 'if' - only as a standalone upper-case token or after 'in/at/to' |
| `sw` | Stormwind | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) |  |
| `darn` | Darnassus | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) |  |
| `org` | Orgrimmar | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) |  |
| `og` | Orgrimmar | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) |  |
| `uc` | Undercity | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) |  |
| `tb` | Thunder Bluff | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | AMBIGUOUS. also Thorium Brotherhood |
| `bb` | Booty Bay | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | neutral auction house |
| `gads` | Gadgetzan | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) |  |
| `gz` | Gadgetzan | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) |  |
| `gadget` | Gadgetzan | en | [ABBR](https://warcraft.wiki.gg/wiki/Abbreviation_guide) |  |
| `xr` | Crossroads | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | also 'cr' |
| `ss` | Southshore | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | AMBIGUOUS. also Soulstone, Sinister Strike |
| `tm` | Tarren Mill | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | AMBIGUOUS. German LFGBB uses 'tm' for Todesminen (Deadmines) |
| `stv` | Stranglethorn Vale | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) |  |
| `epl` | Eastern Plaguelands | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) |  |
| `wpl` | Western Plaguelands | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) |  |
| `mh` | Menethil Harbor | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | AMBIGUOUS. also main hand |
| `gs` | Goldshire | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | AMBIGUOUS. |
| `ah` | Auction House | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | LFGBB lists 'ah' as a German trade tag |
| `nah` | neutral Auction House | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | AMBIGUOUS. also the word 'nah' |
| `gah` | goblin (neutral) Auction House | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) |  |
| `lagforge` | Ironforge | en | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) | nickname; also 'ironlag' |
| `orgri` | Orgrimmar | en | common knowledge – unverified |  |
| `everlook` | Everlook | en | common knowledge – unverified |  |
| `brm` | Blackrock Mountain | en | common knowledge – unverified | not in the fetched glossaries |
| `lhc` | Light's Hope Chapel | en | common knowledge – unverified |  |
| `bank` | bank | en | common knowledge – unverified |  |
| `mailbox` | mailbox | en | common knowledge – unverified |  |
| `mb` | mailbox | en | common knowledge – unverified | AMBIGUOUS. |
| `hurlevent` | Stormwind | fr | [JH](https://worldofwarcraft.judgehype.com/lexique/) |  |
| `fossoyeuse` | Undercity | fr | [JH](https://worldofwarcraft.judgehype.com/lexique/) |  |
| `hv` | Auction House | fr | common knowledge – unverified | hôtel des ventes; not in the fetched lexicon |
| `sturmwind` | Stormwind | de | common knowledge – unverified | official German name |
| `eisenschmiede` | Ironforge | de | common knowledge – unverified | official German name |
| `unterstadt` | Undercity | de | common knowledge – unverified | official German name |
| `donnerfels` | Thunder Bluff | de | common knowledge – unverified | official German name |
| `beutebucht` | Booty Bay | de | common knowledge – unverified | official German name |
| `ог` | Orgrimmar | ru | common knowledge – unverified |  |
| `шторм` | Stormwind | ru | common knowledge – unverified |  |
| `three corners` | Azeroth Commerce Authority camp, Redridge Mountains | en | [FOREVER](https://warcraft.wiki.gg/wiki/WoW_Forever) | Forever-specific hub named on the wiki |
| `aca` | Azeroth Commerce Authority | en | common knowledge – unverified | abbreviation not evidenced; faction is verified on the wiki |
| `dsl` | Durotar Supply and Logistics | en | common knowledge – unverified | abbreviation not evidenced; faction is verified on the wiki |
| `dalaran` | Dalaran (Alterac Mountains) | en | [FOREVER](https://warcraft.wiki.gg/wiki/WoW_Forever) | location stated on the Forever wiki page |

## 10. Misspellings and alternative spellings

The note column says `found` when the spelling occurs in a source, otherwise `near-certain slip`.

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `rouge` | rogue | en | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) | found; also an LFGBB class tag |
| `lrbs` | lbrs | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found |
| `urbs` | ubrs | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found |
| `sholo` | scholo | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found |
| `mauradon` | maraudon | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found; also wiki misspelling category |
| `gnomeragan` | gnomeregan | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found; wiki category adds gnomeregon, gnomergan |
| `uldman` | uldaman | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found |
| `zulfarak` | zul'farrak | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found |
| `stath` | strat | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found; also 'starth', 'strah' |
| `ogrimmar` | orgrimmar | en | [MISSP](https://warcraft.wiki.gg/wiki/Category:Misspellings) | found; also 'orgrimar', 'ogrimar', 'origrammer' |
| `darnasus` | darnassus | en | [MISSP](https://warcraft.wiki.gg/wiki/Category:Misspellings) | found |
| `menthil` | menethil | en | [MISSP](https://warcraft.wiki.gg/wiki/Category:Misspellings) | found |
| `preist` | priest | en | [MISSP](https://warcraft.wiki.gg/wiki/Category:Misspellings) | found |
| `hord` | horde | en | [MISSP](https://warcraft.wiki.gg/wiki/Category:Misspellings) | found |
| `agro` | aggro | en | [MISSP](https://warcraft.wiki.gg/wiki/Category:Misspellings) | found |
| `hearth stone` | hearthstone | en | [MISSP](https://warcraft.wiki.gg/wiki/Category:Misspellings) | found |
| `armour` | armor | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | found; British spelling |
| `armoury` | armory | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found |
| `life steal` | lifesteal | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | found |
| `spelldamage` | spell damage | en | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) | found |
| `verliess` | verlies | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found; also 'verließ' |
| `kahte` | kathe | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found |
| `freidhof` | friedhof | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found |
| `trinkgold` | trinkgeld | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found |
| `schliesskassetten` | schließkassetten | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found; ss/ß variants |
| `schloßknacken` | schlossknacken | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found |
| `achete` | achète | fr | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found; accent dropped |
| `pretre` | prêtre | fr | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | found; accent dropped |
| `wisper` | whisper | en | common knowledge – unverified | near-certain slip |
| `whipser` | whisper | en | common knowledge – unverified | near-certain slip |
| `wisp` | whisper | en | common knowledge – unverified | AMBIGUOUS. common shortening; 'wisp' is also a verified game term |
| `enchnater` | enchanter | en | common knowledge – unverified | near-certain slip |
| `enchantor` | enchanter | en | common knowledge – unverified | near-certain slip |
| `enchater` | enchanter | en | common knowledge – unverified | near-certain slip |
| `runcloth` | runecloth | en | common knowledge – unverified | near-certain slip |
| `arcanit` | arcanite | en | common knowledge – unverified | also the German spelling |
| `thorum` | thorium | en | common knowledge – unverified | near-certain slip |
| `sumon` | summon | en | common knowledge – unverified | near-certain slip |
| `portel` | portal | en | common knowledge – unverified | near-certain slip |
| `leahter` | leather | en | common knowledge – unverified | near-certain slip |
| `sellin` | selling | en | common knowledge – unverified | dropped g |
| `buyin` | buying | en | common knowledge – unverified | dropped g |
| `cheep` | cheap | en | common knowledge – unverified | near-certain slip |
| `negociable` | negotiable | en | common knowledge – unverified | also correct in fr/es |
| `eahc` | each | en | common knowledge – unverified | transposition |
| `wst` | wts | en | common knowledge – unverified | transposition |
| `wbt` | wtb | en | common knowledge – unverified | transposition |
| `stak` | stack | en | common knowledge – unverified | near-certain slip |
| `recipie` | recipe | en | common knowledge – unverified | near-certain slip |
| `verkaufen` | verkaufe | de | common knowledge – unverified | infinitive used as opener |
| `achette` | achète | fr | common knowledge – unverified | near-certain slip |

## 11. Looks like trade but is not a listing

| term | meaning | lang | evidence | notes |
|---|---|---|---|---|
| `lfg` | group search | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) | ASSinTrade keeps LFG in the trade window, so it does occur in /2 |
| `lfm` | group search | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) |  |
| `lf1m` | group search | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) | pattern lf{n}m |
| `lf2m` | group search | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) |  |
| `lf tank` | group search | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) | also lftank, lfheal, lfhealer, lfdps, lfdd (LFGBB) |
| `tank` | group role | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | role words: tank, heal, healer, dps, dd |
| `dps` | group role | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `need dps` | group search | en | [MMO](https://mein-mmo.de/wow-sprache-verwirrend-beispiel/) | 'NEED DPS, HEALS, MT' |
| `{n}/{m}` | raid fill count | en | [MMO](https://mein-mmo.de/wow-sprache-verwirrend-beispiel/) | AMBIGUOUS. '11/25'; could be misread as a price or quantity |
| `sr` | loot rule (soft reserve) | en | [MMO](https://mein-mmo.de/wow-sprache-verwirrend-beispiel/) | also 'ms>os', 'hr', 'soft res', 'hard res' |
| `ms>os` | loot rule | en | [MMO](https://mein-mmo.de/wow-sprache-verwirrend-beispiel/) | contains '>' - do not read as an arrow opener |
| `gdkp` | raid with gold bidding | en | [WT](https://www.warcrafttavern.com/wow-classic/guides/glossary-abbreviations-acronyms/) | gold amounts in such ads are not item prices |
| `inv` | invite request | en | [MMO](https://mein-mmo.de/wow-sprache-verwirrend-beispiel/) |  |
| `layer` | layer request | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | LFGBB 'bad tag' |
| `quest` | quest group | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | also 'elite', 'elitequest' |
| `group` | group search | en | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | suffix tags: group, run, runs |
| `orb run` | gold-farm group | en | [WT](https://www.warcrafttavern.com/wow-classic/guides/glossary-abbreviations-acronyms/) |  |
| `pc` | price check question | en | [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z) | 'PC [item]' = asks the value; also French lexicon |
| `thunderfury` | link meme | en | [SPAM](https://warcraft.wiki.gg/wiki/Spamming) | [Thunderfury, Blessed Blade of the Windseeker]; also [Dirge] |
| `anal` | link meme | en | [SPAM](https://warcraft.wiki.gg/wiki/Spamming) | 'anal' + any link |
| `power leveling` | RMT advert | en | [SPAM](https://warcraft.wiki.gg/wiki/Spamming) | AMBIGUOUS. real-money sellers advertise it; gold-for-gold boosts use 'boost' |
| `rmt` | real money trading | en | [JH](https://worldofwarcraft.judgehype.com/lexique/) |  |
| `wc` | wrong channel | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) | AMBIGUOUS. also Wailing Caverns |
| `mt` | mistell | en | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html) | AMBIGUOUS. also main tank |
| `recruiting` | guild recruitment | en | common knowledge – unverified |  |
| `lf guild` | guild search | en | common knowledge – unverified |  |
| `guild` | guild recruitment | en | common knowledge – unverified | AMBIGUOUS. Russian guild words are verified LFGBB bad tags |
| `<{name}>` | guild recruitment | en | common knowledge – unverified | AMBIGUOUS. guild name in angle brackets |
| `raid times` | guild recruitment | en | common knowledge – unverified |  |
| `wtb a life` | joke | en | common knowledge – unverified | WTS/WTB + non-item noun (life, gf, bf, brain, skill, friends) |
| `selling my soul` | joke | en | common knowledge – unverified |  |
| `wts gold` | RMT advert | en | common knowledge – unverified | gold as the commodity |
| `wtb gold` | RMT advert | en | common knowledge – unverified |  |
| `www` | RMT advert | en | common knowledge – unverified | URL tokens: www, .com, dot com |
| `$` | RMT advert | en | common knowledge – unverified | real currency: $, usd, eur, paypal |
| `how much is` | price check question | en | common knowledge – unverified |  |
| `what's it worth` | price check question | en | common knowledge – unverified |  |
| `price check` | price check question | en | common knowledge – unverified |  |
| `suche gruppe` | group search | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | also gesucht, sucht, gruppe, grp, sfg, sfm |
| `sfg` | group search | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | suche für Gruppe |
| `heiler` | group role | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `fc` | ignored message | de | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. LFGBB German bad tag; meaning not stated |
| `gilde` | guild recruitment | de | common knowledge – unverified |  |
| `groupe` | group search | fr | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `quete` | quest group | fr | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |  |
| `buscando grupo` | group search | es | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | also bm, bdg, bg |
| `лфг` | group search | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | also лфм, лф2м, пати |
| `нужен` | group search | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | AMBIGUOUS. 'needed' + role; could precede an item |
| `гильдию` | guild recruitment | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | LFGBB bad tag; also 'гильдия' |
| `слой` | layer request | ru | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) | LFGBB bad tag |

Tell-tale combinations:

- **Group ads**: `lf{n}m`, `lfm`, `lfg`, a role word, a dungeon token, a fill count such as `11/25`, loot-rule tokens (`SR`, `MS>OS`, `HR`, `GDKP`). A dungeon token plus a price and `boost`/`carry`/`run` is a service listing; without a price it is a group ad.
- **Price check**: `PC` followed by a link, or a question about worth. There is an item and no intent to sell.
- **Link memes**: `anal` next to any link; the Thunderfury or Dirge link with no opener and no price.
- **RMT**: gold as the commodity, real-currency symbols, URLs, "power leveling". The wiki notes sellers post from level-1 characters with random-letter names.
- **Guild recruitment**: verified only through Russian ignore-tags; the English tokens are unverified.
- **Positive signal**: LFG Bulletin Board treats the hyperlink tokens `hitem`, `henchant` and `htrade` as trade tags, i.e. a message containing an item, enchant or profession link is trade-like even without an opener.

## 12. Ambiguous and contradictory expressions

The readings below are the author's analysis of how a human reads the message. Rows that cite a source rest on that source; the others are unverified judgement and should be checked against captured chat.

| expression | human reading | basis |
|---|---|---|
| `5g each or 20g for all` | Unit price 5g, lot price 20g. Two prices for one item; the lot quantity is whatever was stated or linked. | analysis |
| `WTS A B C 10g` | One price after several items is unclear: each, or the last item only. Do not assign the price to all items; mark as "price unclear". | analysis |
| `WTB X 5g, WTS Y` | Two listings. A new opener starts a new listing; a price binds to the nearest preceding item within its own segment. | analysis; Trade Board matches openers anywhere in the message ([TB](https://www.curseforge.com/wow/addons/trade-board)) |
| `LF enchanter` vs `enchanter LFW` | First is a request, second an offer. Word order around the profession noun decides, not the noun. | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua), [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M) |
| bare `LF enchanter` | A request with no item; the Enchanter addon deliberately ignores it. Classify as low-information request. | Kazimazi/Enchanter README (fetched via github.com/Kazimazi/Enchanter) |
| `WTS enchanting` / `WTS {profession} services` | Service offer although the opener is WTS. | [BARK](https://www.curseforge.com/wow/addons/tradebarker) |
| `mats provided` | In an enchanter's advert: crafter supplies. In a customer's request it would mean the customer has them. Decide by intent. | [CALG](https://www.curseforge.com/wow/addons/calgs-enchanter) |
| `your mats or mine` | Both options offered; expect two prices or a tip plus a full price. | analysis |
| `free, tips welcome` | Price is zero and a tip is optional. Do not store the tip as a price. | [ENGTIP](https://www.engadget.com/2007/12/07/wow-tipping-etiquette-and-social-networking/) |
| `tipping 5g` in a request | The requester states what they will pay; treat as the offered price. | [ENG09](https://www.engadget.com/2009/04/29/wow-rookie-the-art-of-conducting-business-in-2-trade/) |
| `10g min` | Price floor, not a duration. | [TIPPSA](https://us.forums.blizzard.com/en/wow/t/gold-tipping-psa-enchanting/1365221) for "MINIMUM" |
| `50g b/o` | Buyout price in an auction-style post; a lower `c/o` may exist. | unverified |
| `trade for X + gold` | Swap listing with an unpriced gold top-up. | unverified |
| `15 agi` vs `+15 agi` | Gloves (Superior Agility) or weapon (Agility). Needs a slot word. | [KAZ](https://raw.githubusercontent.com/Kazimazi/Enchanter/HEAD/Enchanter/Tags.lua) |
| `LF` | Group member, crafter or item. | [ENG07](https://www.engadget.com/2007-02-20-the-compleat-wow-abbreviations.html), [GIS](https://www.curseforge.com/wow/addons/guilditemscanner) |
| `suche` / `cherche` / `ищу` | Listed as group-search prefixes, yet they open buy requests too. | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |
| `TG` (German) | Trinkgeld (tip). | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) |
| `stk` | English "stack", German "Stück" (piece), and an LFGBB Stockade tag. | [LFGBB](https://raw.githubusercontent.com/Vysci/LFG-Bulletin-Board/HEAD/LFGBulletinBoard/Tags.lua) for the Stockade tag; rest unverified |
| `BS`, `DM`, `TB`, `SS`, `TM`, `PL`, `TP`, `WC`, `MC`, `HS`, `ST` | Two or more verified meanings each; never resolve without context. | [TERM_AM](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/A-M), [TERM_NZ](https://warcraft.wiki.gg/wiki/World_of_Warcraft_Terminology/N-Z), [ABBR](https://warcraft.wiki.gg/wiki/Abbreviation_guide) |
| `HoJ` | Trinket in loot talk, paladin stun on the wiki. The trinket is BoP and cannot be a listing. | [HOJ](https://warcraft.wiki.gg/wiki/HoJ) |

## What Forever changes

Found, with source:

- Released 4 November 2026, level cap 60 permanently ([FOREVER](https://warcraft.wiki.gg/wiki/WoW_Forever)).
- One "mega-realm" per ruleset per region (Normal, PvP, RP, RP-PvP; Hardcore later) ([FOREVER](https://warcraft.wiki.gg/wiki/WoW_Forever)). Trade-chat volume per channel is therefore expected to be far higher than on a Classic realm, but see the next list.
- Characters have **first and last names** ([FOREVER](https://warcraft.wiki.gg/wiki/WoW_Forever)). How a two-part name appears as the chat sender, and whether a whisper target contains a space, was not found.
- Professions: the nine classic primaries and three secondaries, no new profession; dozens of new or updated recipes per profession, many from the Azeroth Commerce Authority or Durotar Supply and Logistics; high-end recipes cost Merchant's Favor and need reputation; Minor Healing Potion and similar basic potions moved from Alchemy to First Aid; Legacy Points for levelling crafting professions; camping gives tradeskill utility; reagent bags exist ([FOREVER](https://warcraft.wiki.gg/wiki/WoW_Forever), [WT_PROF](https://www.warcrafttavern.com/forever/guides/professions/)).
- New commerce hubs named on the wiki: Three Corners in Redridge (Azeroth Commerce Authority), a site west of the Crossroads (Durotar Supply and Logistics); Dalaran is in the Alterac Mountains ([FOREVER](https://warcraft.wiki.gg/wiki/WoW_Forever)).
- Skyborne is the only race available to both factions ([FOREVER](https://warcraft.wiki.gg/wiki/WoW_Forever)).
- Enchanting differs from vanilla according to a third-party addon table captured on the Forever beta: necklace and off-hand enchants, a separate "Boots - Speed" next to "Minor Speed", new weapon enchants (Insight, Recovery, Revelation), "Gloves - Lotus Claw", and changed values on existing enchants ([PE_F](https://raw.githubusercontent.com/Snocean/ProEnchanters/HEAD/Enchants_Forever.lua)). This is addon data, not a Blizzard source, and only part of the file was read.
- Trade-related addons already list Forever as a supported flavour (interface 1.60.1): Trade Board and Pro Enchanters ([TB](https://www.curseforge.com/wow/addons/trade-board), Pro Enchanters CurseForge page).

Not found - stated plainly:

- **Nothing was found about the scope of the Trade channel in Forever** (city-only, region-wide, per layer). The generic wiki page says Trade is only usable in capital cities and shared between them ([CHAT](https://warcraft.wiki.gg/wiki/Chat)); a Classic forum thread says the same ([EUTRADE](https://eu.forums.blizzard.com/en/wow/t/2-trade-channel-is-it-worldwide/379137)). A US forum thread titled "Megaserver - yet tiny trade chat?" exists by title only and was not read, so no conclusion is drawn from it.
- Nothing was found about cross-faction trade, mail or auction-house scope in Forever from a fetched page.
- **No Forever-specific trade slang, abbreviations or item nicknames were found.** No Forever trade-chat quotations were found at all.
- No source confirms whether Jewelcrafting or Inscription exist in any form; they are simply not in the published profession lists.


## Row counts (verified / unverified)

| JSON key | verified | unverified |
|---|---|---|
| intents_sell | 12 | 13 |
| intents_buy | 18 | 14 |
| intents_trade | 2 | 8 |
| intents_service_offer | 10 | 5 |
| intents_service_request | 17 | 2 |
| payment_terms | 20 | 21 |
| price_terms | 8 | 34 |
| quantity_terms | 1 | 20 |
| materials_terms | 8 | 20 |
| profession_aliases | 24 | 29 |
| service_aliases | 52 | 15 |
| enchant_aliases | 80 | 5 |
| item_aliases | 23 | 60 |
| location_aliases | 27 | 17 |
| misspellings | 28 | 23 |
| not_trade_markers | 35 | 15 |
