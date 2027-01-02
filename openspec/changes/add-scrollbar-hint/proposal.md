# Proposal

## Why

A DeckCentered window scrolls with the right stick, but nothing says so, and in My Journey the stick scrolls the details even while the highlight is in the list. The player asked for the game's scroll icon as a general rule, and for scrolling where the highlight is.

## What Changes

- In every DeckCentered window, the scrollbar the right stick would move shows the game's right stick icon on its handle.
- The core shows the icon, on a frame of its own; a module only names the scrollbar.
- My Journey: with the highlight in the list, the right stick scrolls the list; in the details, toolbar or header it scrolls the details, as before.
- My Journey: a right stick scroll of the list or the details never moves the highlight, and with it the scrolling, to the other side. Where that side shows nothing to highlight, there is no highlight.
- The view never moves back by itself during or after scrolling. It may move on a press with no highlight in view: D-pad moves on from the remembered entry and shows the result; A brings that entry back into view and highlights it, activating nothing. X then does nothing.
- My Journey's note window: the stick scrolls the message wherever the highlight is.
- Two exceptions to the button hint rules, for the scrollbar icon only: it may cover what the game's icon covers at its size (content and controls on both sides of the bar, and the bar's arrows; clicks go through), and it is the same picture for every controller.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `controller-hints`: a scrollbar shows the right stick icon; the size, controller-icon and cover-nothing rules account for it.
- `questie-journey`: which box the right stick scrolls, and where the highlight goes while it scrolls.

## Impact

- `DeckCentered/WindowInput.lua`: new optional `scrollBar` in `NewWindowInput`.
- `DeckCentered_Questie/DeckCentered_Questie.lua`: one choice of the scrolled box, for scrolling and icon; the highlight during a scroll.
- Tests and their stand-ins under `tests/`; `DeckCentered_Questie/README.md`, `DEVELOPMENT.md`, `ARCHITECTURE.md`.
- Relies on the game's `GamepadScrollBarHintTemplate` and on Questie's scrollbars being `MinimalScrollBar` frames beside their scroll boxes. Questie is not changed.
