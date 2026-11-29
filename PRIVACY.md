# Forever Marketplace: what it reads, keeps and sends

## What is read

- Messages in the public chat channels you tick in Settings. Trade, General and the optional ForeverMarket
  channel are on by default. Looking For Group, Say and Yell are off until you turn them on.
- Nothing else. The addon does not register for whispers, party, raid, instance, guild, officer or
  Battle.net chat, so the game never hands those messages to it. A test in the source checks that the names
  of those events appear nowhere in the code.
- Your own trade window, to keep your own trade history (see below).

## What is kept, all of it on your own computer

| What | Contents | How long |
|---|---|---|
| Listings read from chat, by your addon or passed on by another player's | Poster's character name (and id when the game gives one), channel, the message, what was understood, and who passed it on | Until they expire (60 minutes by default) plus one day. At most 2 000 |
| Your own listings | What you wrote or confirmed | Until you delete them; sold and cancelled ones for 7 days |
| Watches | What you asked to be told about | Until you remove them |
| Your notes about players | Name, your stars, your note, favorite mark, number of trades with you | Until you clear them. At most 500 players |
| Your trade history | Partner's name, items and money each way, time | The latest 200 trades |
| Asking prices | Item id, price, time, faction, ruleset. No names | 30 days are counted. At most 1 500 items |
| Trade activity | For each listing read from public chat: its kind (selling, buying, trade, service), item id, amount, price, craft, recipe id, whose materials, faction, ruleset, time. No names, no message text | 14 days. At most 2 000 rows |
| Recipes linked in chat | The recipe's number and name (for example Enchant Weapon - Crusader). No names of players | Until you clear the saved file. At most 600 |
| Messages between addons | Time, direction, where (guild, group, channel), kind of message, the other player's name. Not the content | The latest 300 |

Messages that are not listings are discarded as soon as they have been read.

Everything is in the addon's saved variables file
(`WTF/Account/<account>/SavedVariables/ForeverMarketplace.lua`). "Clear all listings" in Settings removes
what was read from chat or received from others.

## What is sent

Three things, each with its own control:

1. **Post to chat.** When you click Post, the message you see in the dialog is sent to the channel you
   chose, exactly as an ordinary chat message from you.
2. **Pass on trade chat (on by default, Settings).** Public trade messages your addon reads in the
   channels you ticked are passed on to other players who run the addon, in your guild, your group and the
   hidden network channel that the addon joins for this (see below): the message as it stood in chat, who wrote it and in which
   kind of channel. Only messages read as a listing are passed on, and only public ones. This is what lets
   players who are not in a city see the trade chat. Turning the setting off stops it at once, and you then
   receive nothing from others either.
3. **Share my own listings (optional, off by default).** When you turn this on in Settings, the listings you
   created or confirmed are announced to other players in your guild and group who run the addon: item,
   quantity, price, status and your description. Turning the setting off stops it at once.

Your notes about players, your watches, your trade history and anything that is not a public trade message
are never sent.

**The network channel.** While "Pass on trade chat" or "Share my own listings" is on, the addon joins a
chat channel named ForeverNetworkA (Alliance) or ForeverNetworkH (Horde). It is used for addon messages
only, it is kept out of your chat windows, and it is left when both settings are off or you log out.
Other players in the channel can see, as with any chat channel, that your character is in it.

The addon cannot reach the internet; addons can only use the game's own chat and addon messages.

## Your notes about other players

Stars, notes and favorites are for you alone. They are never sent, shared or shown to anyone else, and the
addon does not present them as a community rating.

## Developer tools (off by default)

- `/fm collect on` keeps the raw text of public trade messages, with each poster replaced by a number.
  Limit 6 000 lines. `/fm collect clear` removes them.
- `/fm dev on` keeps the text of public trade messages the addon could not read in full. Limit 500 lines.

Both stay on your computer. If you share such a file with the developers, `tools/import_corpus.py`
replaces character names inside the message text before anything is used as test data.
