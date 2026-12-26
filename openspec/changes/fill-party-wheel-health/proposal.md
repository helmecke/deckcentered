# Proposal

## Why

The party wheel shows health as a 96 by 12 bar under each name, which is hard to read at a glance on a Steam Deck. The rest of each share stays empty. Filling the share itself makes the most hurt member visible at once.

## What Changes

- Fill each member's share with their class color as health rises, growing from the hub to the rim. Where health is missing, the plain wheel shows.
- Remove the small health bar.
- Keep the rims, dividers, portrait and name visible over the fill. Names turn white with a dark outline, so they read on every class color.
- Mark the aimed share by lighting its own inner border, as the stock wheel does, instead of a gold tint, which would change the class colors.
- Show a dead member as an empty share with a grey portrait and the word "Dead". They stay selectable.

Out of scope: a setting for the old look, health numbers, a low-health warning, and any change to casting, aiming or other wheels.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `controller-wheel`: a party wheel's shares show health as a class-colored fill instead of a bar, and mark the aimed share by lighting its border.

## Impact

- Changes the party drawing in `DeckCentered/WheelRing.lua`.
- Adds five generated pictures in `DeckCentered/Art`, their generator `tools/wheel-art.lua`, and their entries in `tools/packages.ps1`.
- Uses the game's `gamepad-radial-menu-selected` atlas, which the eight-slot wheels already show, for the aimed share. `SecureWheel.lua`, `DeckCentered_Party` code and the registration contract stay as they are.
- Relies on `UnitHealthPercent` with step curves, which DeckCentered has not used before; `tools/forever-source.ps1` traces it.
- Updates `tests/secure_party.lua`, its mock, adds `tests/wheel_art.lua`, and updates `DEVELOPMENT.md` and the `DeckCentered_Party` README.
