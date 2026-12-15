# Proposal

## Why

Players on Steam Deck need one controller-accessible place to adjust settings
from independent addons. Addon authors should be able to contribute a switch
without changing DeckCentered or moving the player's saved data.

## What Changes

This retrospective records the delivered behavior at `247e13a`.

- Accept versioned toggle definitions and isolate provider errors.
- Group switches by purpose in `/dc`, with source labels, mouse access and
  temporary controller input that yields to the game.
- Demonstrate optional integration with the standalone DeckClock addon.
- Keep HUD editing native and improve the placement and content of its
  controller hints. The experimental standalone preview was discarded.

## Capabilities

### New Capabilities

- `settings-registration`: independent providers, validation and value ownership.
- `settings-navigation`: category tabs, row selection and local input handling.
- `native-edit-mode`: contextual controller hints in WoW's HUD editor.

### Modified Capabilities

None. The OpenSpec inventory was empty at the time of this retrospective.

## Impact

The Forever 16001 addon exposes `DeckCentered:RegisterSettings` version 1.
The optional clock ships separately, with its own preferences. The change
affects the settings window, Edit Mode hints, Lua tests and ADRs 0001–0004.
Opening settings with a Menu double tap is outside this milestone.
