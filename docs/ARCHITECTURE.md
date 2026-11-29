# Forever Marketplace: architecture

Version 0.1.0. Scope: a standalone addon. No external client, backend, website or account.

## The parts

```
chat event ──> Core/Events ──queue──> Parser/ChatParser ──> Listings/ListingStore ──> UI
                  │                        │                       │
                  │                        └ Data/Language/*       └ saved variable ForeverMarketplaceDB
                  └ only the public channels ticked in Settings        Data/ItemIndex
```

| Folder | Responsibility | Touches the game API |
|---|---|---|
| `Core/Constants.lua` | Types, statuses, limits, default lifetimes | no |
| `Core/Init.lua` | Safe helpers (`try`, `clean`, `str`, `num`), message bus, error log | only through `rawget(_G, …)` |
| `Data/Language/*.lua` | The trade language as data: intents, terms, professions, services, payment, prices, places, nicknames, misspellings | no |
| `Data/ItemIndex.lua` | Generated: 9 122 tradeable item names → item id | no |
| `Parser/*.lua` | Message → listings. Pure functions | no |
| `Listings/*.lua` | The listing record, duplicate rules, lifetimes, the store and its queries | no |
| `Core/Database.lua` | Saved variables: defaults, repair, schema version | yes |
| `Core/Identity.lua` | Ruleset, faction, the player's own names and id | yes |
| `Core/Events.lua` | Chat intake, the queue, tickers, slash commands, developer tools | yes |
| `UI/*.lua` | Window, list, details, settings, minimap button | yes |

Everything above the line "touches the game API: no" runs unchanged in the offline tests. That is the
reason for the split: the parser and the store are the parts where a mistake costs the player money, so
they are the parts that can be tested thousands of times without the game.

Modules never reach into each other's frames. They talk through `ns.Bus` messages:
`READY`, `LISTINGS_CHANGED`, `SETTINGS_CHANGED`, `TOGGLE_WINDOW`.

## The parser

`ChatParser.parse(raw)` returns `{ isAd, listings, reason, tradeLike }`.

1. **Normalise** (`Normalizer`): colour codes, textures and raid markers are removed; item, enchant, spell
   and trade links become placeholders and are kept in a list; unmistakable typing slips are corrected.
   The text is kept in original case and in lower case at the same length, so positions match.
2. **Intents** (`IntentParser`): every opener is found as a whole word. Weak words ("sell", "need", "lf")
   count only when their part of the message holds a link, a price or a profession. "anyone selling X?" is
   turned into a buy request. A message is cut into segments, one per intent.
3. **Per segment**: prices are found first (`PriceParser`) and masked, then material phrases, then it is
   decided whether the segment is about a service or about items.
4. **Items**: quantities are found (`QuantityParser`); links, prices, quantities and the text between them
   become tokens in reading order. A price belongs to the items written since the previous price. One item
   and one price: assigned. Several items and "each": assigned to all. Several items and a bare price: **not
   assigned**, the listing is flagged `price_ambiguous`. "for all"/"for both": kept as a bundle price.
5. **Plain-text names** (`ItemParser`): cleaned of filler words, then looked up in the nickname list and the
   item index. An id is set only on an exact match on a name that one item alone carries.
6. **Services** (`ServiceParser`): profession or service, who brings the materials, the fee.
7. **Confidence**: every field gets its own (`conf.intent`, `conf.item`, `conf.price`, `conf.quantity`,
   `conf.service`); the listing's confidence is the lowest of them.

Two rules sit above the rest: a price is never guessed, and an item id is never guessed.

### Confidence values

| Field | 1.0 | 0.9 | 0.8–0.85 | 0.7 | 0.5 | 0.4 |
|---|---|---|---|---|---|---|
| intent | trade abbreviation (WTS) | plain word (selling); profession after LF | "anyone selling?"; link after LF | weak word with proof | no intent word, link + price + "pst" | |
| item | item link | exact name in the index | nickname; leading words match a name | | unknown name | unknown name with no price, amount or contact |
| price | one item, one price, type stated | type not stated; shared "each" | | price written before the item | | |
| quantity | "20x", "x20", "(20)" | bare number before a link | leading number in plain text | | | |
| service | | profession named | inherited from the previous list entry | | no profession | |

Listings under 0.45 are hidden unless "Show listings read with low confidence" is on.

## The listing record

One flat table per listing (`ListingModel.fromParsed`). Fields from the project plan, adapted to Forever:

- `realm_id` / `realm_name` are replaced by `ruleset` (PvE, PvP, RP, RPPvP, HC) and `faction`, because
  Forever has no realm per character.
- `seller_identity_status` is `GUID` when the chat event carried a player id, otherwise `NAME`.
- `price_copper` is always whole copper. `price_max` holds the upper end of a range.
- `seller_key` + `subject_key` (type + item id, or type + name, or type + profession + service) identify
  "the same listing". Price and quantity are not part of the key.
- `revision` goes up on every change by the poster. `tombstones` and central ordering belong to M2 and M4.

## Duplicates and lifetimes

`Deduplicator.classify` gives one of: `NEW`, `DUPLICATE` (same message within 3 seconds, e.g. seen in two
channels), `REPOST` (renews the lifetime), `PRICE_UPDATE`, `QUANTITY_UPDATE`, `DETAILS_UPDATE`.

Lifetimes (`ListingLifecycle`): 60 minutes; 15 minutes for portals and summons; both set in Settings.
Expired listings are not shown, and are deleted 24 hours later. A dismissed listing is deleted at once and
returns only when it is posted again.

## Performance and safety

- The chat event handler only checks for secret values and the channel, and puts the line in a queue.
  A ticker reads at most 6 lines every 0.1 second, so a burst of chat cannot cost a visible frame.
- The queue holds 200 lines; when full, the oldest unread line gives way.
- The store holds 2 000 listings; the oldest ended listings go first.
- Measured offline (5 000 listings): 0.27 ms to read and store a message, 35 ms to filter and sort.
- The list is the game's virtual scroll box: only visible rows exist as frames.
- Incoming text is untrusted: lengths are capped, marker bytes are stripped, nothing from a message is ever
  run or used as a pattern. Saved listings are validated on load; invalid ones are dropped.
- In instances and encounters the game hands addons secret values. Those lines are counted and skipped.

## Own listings, sharing and the rest (0.2.0)

| Folder | Responsibility | Touches the game API |
|---|---|---|
| `Listings/ListingStore.lua` | Also: own listings (create, edit, status), tombstones, listings received from other players | no |
| `Communication/Protocol.lua` | The message format between addons: encode, decode, validate | no |
| `Communication/CommunitySync.lua` | Who to send to, the outgoing pace, what is accepted on the way in | through one small transport table |
| `Communication/Network.lua` | The network channel: a hidden chat channel per side that addons use to reach each other across guilds; joined while needed, kept out of the chat windows | yes |
| `Communication/Compose.lua` | The chat message for a listing; posting on the player's click; the market channel | yes |
| `Watchlist/Watchlist.lua` | Watches and matching | no |
| `Reputation/PersonalReviews.lua`, `TradeLog.lua` | The player's own notes; own completed trades | trade window only |
| `Market/PriceHistory.lua` | Asking prices per item, summary and comparison | no |
| `Market/Activity.lua` | One nameless row for each listing read from chat: kind, item or craft, amount, price | no |

**Status of an own listing.** `ACTIVE`, `RESERVED`, `PAUSED`, `SOLD`, `CANCELLED`, `EXPIRED`, `DELETED`.
Allowed changes are a table in `ListingLifecycle`. Paused listings do not run out. Deleting leaves a
tombstone (`id -> revision, time`, kept 7 days), so an old message can never bring the listing back.

**Detected, confirmed, written.** A listing found in the player's own chat post is `owner_confirmed = false`
and lives as long as anybody else's. Confirming it, or writing it in the addon, makes it the owner's word:
24 hours (7 days for a crafting service). Once confirmed, a later chat post renews it but does not
overwrite what the owner set.

**Sharing.** One line of at most 255 bytes per message: `version ^ kind ^ message id ^ fields`. Kinds:
`H` hello, `L` the full current state of one own listing, `D` delete, `Q` "send me your live listings".
The rules that keep it safe:

- Own listings (L, D): a player only announces their own listings that they created or confirmed.
- Chat lines (C): a public trade message is passed on, word for word, only by an addon that heard it in
  chat itself. What arrived as C is never passed on again unasked. Only when a player asks what is listed (at
  login) does an addon tell what it knows, however it came to know it: at most 20 lines, at most every two
  minutes, and whoever already has a line drops it. So nothing loops, and the listings stay in the network
  as long as any addon that has them is logged in. Each line has a key (hash of writer and text). Senders wait a random 1 to 6 seconds and stay
  silent when the key was passed on meanwhile on that distribution; the same key is passed on again after
  ten minutes at the earliest; a receiver drops a key it heard or got at about the same time or later.
  A new player's request is answered with the 20 newest lines, under the same rules. The receiver reads
  the line with its own parser and keeps only item, recipe and profession links.
- The owner is the character the game reports as the sender. A listing id that already belongs to another
  sender is refused. An id is never taken from the message as an identity.
- Revisions only go up; anything at or below a tombstone is ignored.
- Lifetimes travel as seconds from now. Nobody's clock is trusted.
- Outgoing: 4 messages at once, then one per 1.5 seconds; the queue holds 120. Incoming: more than 40
  messages in 10 seconds from one sender are dropped; message ids are remembered to drop repeats.
- The mode is `COMMUNITY` only while sharing is on and another player's addon has been heard in the last
  15 minutes. A message the game accepted for sending proves nothing and changes nothing.

The request-for-all-listings is the spec's `SYNC_REQUEST`; its response is ordinary `L` messages. `L` also
covers the spec's create, update, renew and status messages: the receiver compares revisions.

## Later phases

The store and the record are plain data with stable keys and revisions, which is what addon-to-addon
synchronisation (M4) needs. No synchronisation code, empty module or placeholder exists today.
