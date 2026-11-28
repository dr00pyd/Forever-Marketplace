# Forever Marketplace: test strategy

## What is tested where

| Layer | How | Where |
|---|---|---|
| Trade language and parser | Corpora of messages with a facit, scored field by field | `tests/corpus*/`, `tests/run.py` |
| Parser rules that corpora do not pin down | Unit tests | `tests/unit/parser.lua` |
| Store, duplicates, lifetimes, limits | Unit tests | `tests/unit/store.lua` |
| The whole addon loaded in .toc order, chat intake, privacy, window, whisper | Unit tests with a stand-in for the game | `tests/unit/addon.lua`, `tests/mock.lua` |
| Does the game API exist and behave as assumed | In the game, with the probe | `FMProbe/`, `docs/INGAME_TEST.md` |
| Addon-to-addon messages | In the game, two players | `FMProbe` (`/fmprobe send`) |

Run everything: `python tests/run.py`. Lua runs in Lua 5.1 through the Python package `lupa`.

The stand-in for the game accepts any frame method. It finds errors in our own code; it proves nothing
about whether a game function exists. Only the in-game probe does that.

## The corpora

| Folder | What | Used for |
|---|---|---|
| `tests/corpus/generated.jsonl` | 1 200 synthetic messages, fixed seed (`tools/gen_corpus.py`) | Breadth: every price and quantity format in combination |
| `tests/corpus-manual/manual.jsonl` | Hand-written messages, independent of the generator | Development: every discovered error gets a regression case here |
| `tests/corpus-real/dev.jsonl` | Real trade lines, de-identified, facit checked by a person | Development |
| `tests/corpus-real/holdout.jsonl` | Real trade lines, 1 in 5 by hash | Scoring only |
| `tests/corpus-holdout/holdout.jsonl` | Hand-written held-out set | Scoring only |

**The held-out rule.** A failure in a held-out set is reported. It is fixed by adding a *new* message of the
same kind to a development corpus and changing the rules against that. Held-out messages are never copied
into development corpora and the rules are never tuned on them.

Honest note on the first held-out set: its first run (2026-11-25) scored ad precision 96.3 %, recall 98.1 %,
93.7 % of listings fully correct and one wrongly placed price (`tests/results/holdout-first-run-2026-11-25.txt`).
The error classes were then fixed in general. Because the same person wrote the rules and that set, it is
now a weaker measure than a set of real messages. The real held-out set replaces it as the main measure as
soon as it has a few hundred lines.

All item ids in synthetic data are fake (900000+); names, prices and posters in hand-written data are test
data.

## Building the real corpus (goal: 5 000 lines)

1. In the game: `/fm collect on`. Public trade lines are kept with the poster replaced by a number.
   Whispers are never read. Nothing is uploaded.
2. `/reload` or log out, so the game writes the saved variables.
3. `python tools/import_corpus.py <path to ForeverMarketplace.lua>` appends new, de-identified lines to
   `tests/corpus-real/unlabelled.jsonl`, each with the parser's reading as a suggestion.
4. A person checks every line: sets `verified`, `ad` and `listings`, and moves it to `dev.jsonl` or
   `holdout.jsonl` as its `set` field says (decided by a hash of the text, never by how the parser did).

`/fm dev on` does the same for only the lines the parser could not read in full (limit 500), and colours
the board by how each listing arrived: green heard in the player's own chat, blue passed on by another
player's addon, purple shared by the poster's own addon; import them
with `--list review`. These are where the dictionaries grow.

## What is measured

Per corpus and per category (synthetic, real, ambiguous, non-trade, held-out):

- **Is it a listing?** precision, recall, false positives, false negatives.
- **Listings**: precision and recall of individual listings, and the share that is fully correct (every
  checked field right).
- **Prices**: recall, and separately the number of **wrong prices**: a price shown that is not the facit's,
  or a price on a listing that should not exist.
- **Per field**: item id, price, price type, quantity, materials, negotiable, wanted item.
- **Speed**: milliseconds per message.

Targets for unambiguous trade messages: listing precision ≥ 98 %, recall ≥ 95 %, price recall ≥ 95 %,
zero wrong prices. `tests/run.py` fails when a wrong price exists anywhere or a unit test fails.

Results are written to `tests/results/<date>-<version>.json` so they can be followed over time.

## Every discovered error becomes a test

A message read wrongly in the game goes into `tests/corpus-manual/manual.jsonl` with its correct reading
before the rule is changed. A wrong behaviour in the store or the window gets a unit test.
