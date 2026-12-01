# Forever Marketplace

**Trade chat, organized.** An addon for World of Warcraft: Forever that turns the trade channel into a
searchable board. It reads the WTS, WTB, WTT and LFW messages players post and shows them as listings you
can search, filter and sort. You can manage your own listings, post them to chat, watch for items, keep
private notes about players and see what has been asked for an item before.

It works on its own. No other program, no account, no website and no internet connection outside the game
are needed.

Status: **0.5.12, beta.** The board, the listing form, recipe links and posting to chat have run in the game. The watchlist,
reputation and sharing are new and still being tested in the game, so expect rough edges and please report
what you find (see `SUPPORT.md`).

## What it does

**The board**
- Reads the public channels you choose (Trade, General and Looking For Group by default). Whispers, party, raid, guild and officer chat
  are never read.
- Understands selling, buying, trading, offered and requested services; several listings in one message;
  prices per item, per stack and in total; ranges, quantities, who brings the materials, places.
- Never guesses. If it is unclear which item a price belongs to, the listing shows "Price not specified",
  and the original message is always shown beside it. An item id is only set from a real item link or an
  exact, unique item name.
- One listing per poster and item: a repost renews it, a new price updates it.
- Listings leave the list by themselves (60 minutes; 15 for portals and summons; adjustable).

**Groups** (tab Groups)
- Who is looking for a group, and which groups are looking for players, read from the same chat: the place
  or the quest, the roles asked for, the player and how long ago. Filter by who is looking, what for and
  role. Right-click to whisper.
- A message stays for 15 minutes and only the player's newest one is shown. These are kept in memory and
  are not saved.

**Your own listings** (tab My Listings)
- Your own chat posts are found automatically and wait under Pending until you confirm them.
- Create a listing in the addon: drag an item from your bags or type its name.
- Edit, confirm, renew, duplicate, reserve, pause, mark as sold, delete.
- Post to chat: the addon writes the message, you can change it and choose the channel, and your click
  posts it. One click, one message. Nothing is ever posted or repeated automatically.

**Watchlist**
- "Tell me when Arcane Crystal is listed at most 15g." Items, professions and players can be watched.
- A match shows a small notice on your screen. It never whispers or posts anything.

**Reputation** (personal)
- 1 to 5 stars, a note and a favorite mark for any player. Only you see them. They are not a shared rating.
- Your own completed trades are recorded locally when the game reports "Trade complete".

**Asking prices**
- For each item, the prices seen in listings: middle value, range, how many and how old. Always labelled as
  asking prices. A listing is not proof of a sale.

**Between addons**
- **Pass on trade chat** (on by default): trade chat only exists in the cities. Trade messages an addon
  reads there are passed on to the other addons, so you see them when you are far away. Each line arrives once. A
  player who logs in is told the newest lines by whichever addon has them.
- **Share my own listings** (off by default): the listings you create or confirm are announced to the
  other addons. Only the owner of a listing can change or remove it.
- Reach is your guild, your group and the network channel: a hidden channel that everyone on your side
  who runs the addon is in, whatever their guild. The addon joins it by itself while either setting is
  on, and leaves it when both are off. Nothing is shown from it in your chat windows.
- The badge shows COMMUNITY only after another player's addon has actually been heard.

**Languages**
- The addon's own texts are in English, Swedish and Spanish. Choose under Settings, Language; Auto follows
  the game's language where the addon has it.
- Chat is read the same way whatever you choose. What the addon writes to chat or suggests as a whisper is
  in English, the language of the trade chat.

## Install

1. Close the game.
2. Unzip into `World of Warcraft/_forever_/Interface/AddOns/` so that the folder
   `Interface/AddOns/ForeverMarketplace/` exists.
3. Start the game. Type `/fm`, or click the coin button at the minimap.

## Commands

| Command | What it does |
|---|---|
| `/fm` | Open or close the window |
| `/fm test <message>` | Show how a message would be read |
| `/fm status` | Version, number of listings, errors |

Developer commands (`/fm dev`, `/fm collect`) are described in `docs/TEST_STRATEGY.md`. They are off unless
you turn them on, and what they keep stays on your computer.

## Privacy

See `PRIVACY.md`.

## For developers

The source, the tests and the build tools are in the project's repository. The trade language (words,
abbreviations, nicknames, misspellings) lives in `Data/Language/`, one file per kind.

## License

MIT, see `LICENSE.txt`. World of Warcraft is a trademark of Blizzard Entertainment. This addon is not made
or endorsed by Blizzard.
