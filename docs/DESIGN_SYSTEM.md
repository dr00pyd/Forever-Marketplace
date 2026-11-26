# Forever Marketplace: design system

State: **chosen from the game's own UI source, not yet seen in the game.** `/fmprobe ui` shows every
component below in one window. This document is locked after that screenshot has been reviewed.

Principle: only the game's own frames, textures and fonts. No image files ship with the addon. The concept
image is a guide for layout and quality, not a graphic resource.

## Components

| Use | Native component | Fallback if the client lacks it |
|---|---|---|
| Window | `ButtonFrameTemplate` (title bar, portrait, close button, inset) | `BasicFrameTemplateWithInset`, then a dark dialog backdrop |
| Main navigation | `PanelTabButtonTemplate` under the window, `PanelTemplates_*` | Plain buttons |
| Search | `SearchBoxTemplate` | `InputBoxTemplate` |
| Filters | `WowStyle1DropdownTemplate` with radio entries | A button that steps through the choices |
| List | `WowScrollBoxList` + `MinimalScrollBar`, linear view, 38 px rows | A fixed pool of rows moved with the mouse wheel |
| Buttons | `UIPanelButtonTemplate` | Plain button with text |
| Checkboxes | `UICheckButtonTemplate` | Plain check button |
| Details panel | `InsetFrameTemplate` | Dark translucent background |
| Item tooltip | `GameTooltip:SetHyperlink` | none |
| Confirmation | `StaticPopup` | Act without asking |
| Minimap button | `MiniMap-TrackingBorder`, `UI-Minimap-ZoomButton-Highlight` | none |
| Resize grip | `UI-ChatIM-SizeGrabber-*` | none |

Every template is created through `Skin.create`, which tries each name in turn, so a missing template can
never stop the addon from opening.

## Layout

- Default 980 × 600, resizable between 960 × 560 and 1500 × 1000, movable, kept on screen, closes with Esc.
  Size and position are remembered.
- Top row: search, type (Browse and Services only), category, price, age, reset.
- Left: column headers (click to sort; click again to reverse price and age) and the list.
- Right, 330 px: details of the selected listing.
- Bottom left: number of listings. Top right: the mode badge (`LOCAL`).

## Type and colour

| Use | Font object |
|---|---|
| Listing name in the list | `GameFontNormal`, in the item's quality colour when the client knows the item |
| Second line, counters, notes | `GameFontDisableSmall` |
| Price, player, age | `GameFontHighlightSmall` |
| Details title | `GameFontNormalLarge` |
| Details price | `GameFontHighlightLarge` |
| Settings headings | `GameFontNormalLarge` |

Listing type tags: WTS gold, WTB blue, WTT violet, LFW green, LF orange. A listing without a price shows
"Price not specified" in grey, never an empty cell.

Money is written with the game's coin icons (`Interface\MoneyFrame\UI-GoldIcon` and so on), zero parts left
out, thousands separated by a space: `1 250` gold.

## Rules

- Everything visible works. A tab or button is added in the milestone that makes it work.
- No advertising, no references to other products, no locked features.
- A listing never claims the poster is online.
- The original message is always shown beside what was understood from it.
