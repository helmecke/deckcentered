# Proposal

## Why

The game writes a macro's name across its icon on the gamepad action bars. On a small screen the text covers the icon and is hard to read itself.

## What Changes

- Add an optional module, DeckCentered: Action Bar, that hides the macro names on the game's four gamepad action bars, on every bar page.
- Enable it by default, with one account-wide switch in the DeckCentered settings.

Out of scope: the mouse and keyboard action bars, the panel for editing the gamepad bars, stack counts and button prompts, and a choice per bar or macro.

## Capabilities

### New Capabilities

- `action-bar`: which text the gamepad action bars leave out, and how the player gets it back.

### Modified Capabilities

None.

## Impact

- Adds the package `DeckCentered_ActionBar`, which requires DeckCentered, and lists it in `tools/packages.ps1`.
- Changes the alpha of one label on each of the game's 28 pageable gamepad action buttons, reversibly.
- Adds the relied-on client names to `tools/forever-source.ps1`.
