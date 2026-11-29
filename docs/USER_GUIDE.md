# Forever Marketplace: user guide

Open the window with `/fm`, or with the coin button at the minimap.

## The board

The first five tabs show what players are offering and asking for right now: **Browse** (everything),
**Selling**, **Buying**, **Services** and **Trading**.

- **Search** looks in item names, services and player names. Several words must all match.
- **Filters**: type, category (item classes and professions), price, age, and **Show** (favorite players,
  players you rated 4 stars or more, listings shared by their owner, listings read from chat, and listings
  with a clear price).
- **Sort** by clicking a column header. Item: by name, then best match. Price: lowest, then highest.
  Player: by name, then by your rating. Age: newest, then oldest.
- **Click** a listing to see its details. **Right-click** to open a whisper to the player.
  **Shift-click** to put the item link into the chat box.

A listing is what a player said in chat. It does not mean the player is still online, and a price is what
was asked, not what something sold for. When the addon could not tell which item a price belongs to, it
shows "Price not specified"; the original message is always shown in the details.

### What you can do with somebody's listing

| Button | What it does |
|---|---|
| Whisper | Opens the chat box to that player with a suggested message. You send it yourself |
| Watch | Adds the item or profession to your watchlist |
| By this player | Shows everything that player has listed |
| Dismiss | Removes the listing from your list until it is posted again |
| Hide player | Hides everything that player lists. Undo it on the Reputation tab |
| Stars, Favorite | Your own private rating of the player |

## My Listings

- **Pending**: listings found in your own chat posts. **Confirm** one to keep it for 24 hours.
- **Create listing**: click in the item box and shift-click an item, drag it there, or type its name. For a
  service, click in "What is offered or wanted" and shift-click a recipe in your profession window: the
  recipe is linked and the profession is set. Or type a whole trade message in the box at the bottom and
  click **Fill in**.
- **Save and post to chat** saves the listing and shows its chat message. Change the text if you like,
  choose the channel, and click **Post**. One click posts one message; there is a short pause between posts.
- Other actions: Edit, Renew, Duplicate, Reserve, Pause, Mark as sold, Cancel listing, Delete.

Everyone in the channel who uses the addon gets your post on their board, read exactly as you wrote it.

## Watchlist

Type an item, choose whether you want it sold or wanted, optionally a highest price, and click **Add**.
You can also watch a profession or a player. When a matching listing appears you get a small notice at the
top of the screen and a sound. Click the notice to open the listing. Nothing is ever whispered or posted
for you.

## Reputation

Your own notes: stars, a text note, favorite, and "Hide listings" for any player. Only you see them. The
right side lists your own completed trades.

## Settings

- **Channels to read**: Trade, General and the optional ForeverMarket channel are on. Looking For Group,
  Say and Yell can be turned on. Whispers and group, raid and guild chat are never read.
- **Listing lifetime**: how long a listing read from chat stays.
- **Pass on trade chat**: on by default. Trade messages your addon reads in a city are passed on to the
  other addons in your guild, your group and the hidden network channel, and you get what their addons read. That
  is how you see the trade chat when you are not in a city.
- **Share my own listings**: off by default. When on, listings you created or confirmed are announced to
  the other addons. The badge at the top right shows COMMUNITY once another player's addon has been heard.
- **Market channel**: join or leave the ForeverMarket chat channel.
- **Tell chat about the addon**: one click posts one short message about Forever Marketplace to Trade (or
  General outside a city). Once every 15 minutes at most.
- **Notices**: the panel, the sound, and notices for favorite players.
- **Clear all listings** removes what was read from chat or received. Your own listings stay.

## Commands

| Command | What it does |
|---|---|
| `/fm` | Open or close the window |
| `/fm test <message>` | Show how a message would be read |
| `/fm status` | Version, number of listings, errors |

## Questions

**Why does a listing say "Price not specified" when the message had a price?**
The message named several items and one price without saying "each", or gave a number without g, s or c.
The addon never guesses. Read the original message in the details.

**Why does the list say "Reading is paused"?**
In instances and during encounters the game hides chat from addons. Reading starts again by itself.

**Can everybody on the server see my listing?**
Everybody in the chat channel you post to, and the addon users whose addons are reached by somebody
who read it there: their guild, their group and the hidden network channel that everyone on your side
who runs the addon is in.
