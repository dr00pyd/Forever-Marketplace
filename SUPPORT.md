# Support

## Something is wrong

1. Type `/fm status` in the game. Note the version and the error count. If the count is not 0, the lines
   printed below it say where the errors happened.
2. If the game showed an error window, copy its first line.
3. Say what you did, what you expected and what happened instead. A screenshot helps.

## A message was read wrongly

Type `/fm test ` followed by the message. The addon prints how it reads it. Send that line together with
what the message really meant. Every such report becomes a test, so the same mistake cannot come back.

To collect several at once: `/fm dev on` adds a **Wrong reading** button to every listing. It saves the
message (without the player's name) in the addon's saved variables on your computer.

## Start over

- Settings, **Clear all listings**: removes what was read from chat or received. Your own listings stay.
- To reset everything, close the game and delete
  `WTF/Account/<account>/SavedVariables/ForeverMarketplace.lua`.

## What the addon does not do

It does not read whispers or group, raid or guild chat. It does not post, whisper or repeat anything by
itself. It does not send anything outside the game. See `PRIVACY.md`.
