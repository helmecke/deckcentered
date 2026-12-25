# Proposal

## Why

On a controller, helping a party member takes two steps: target them, then cast. That also drops the current enemy target. Players want to press the spell they already have on their bars and flick the right stick at the member who should get it.

## What Changes

- Add an optional package, DeckParty. In a party, pressing a spell that can go on a party member on Blizzard's gamepad bars opens a wheel of the party instead of casting. Letting go of the stick casts that spell on the chosen member and keeps the current target.
- Cast directly, without the wheel, when solo, in a raid, or when a party member is already targeted. A spell that can heal or harm hits a targeted enemy.
- Split the wheel evenly between the player and the current party members, from halves for two people to fifths for five.
- Show each member's name and health bar, also in combat, and mark dead members while keeping them selectable for resurrections.
- Let addons register such a party wheel with DeckCentered and open it for a given spell from their own secure code.
- Enable the feature by default, with one on/off switch in the DeckCentered settings.

Out of scope: raids, range or cooldown display, choosing which spells open the wheel, player macros, spell flyouts, keyboard bars and other addons' bars.

## Capabilities

### New Capabilities

- `party-casting`: when a spell press opens the party wheel, when it casts directly, and how the player turns the feature off.

### Modified Capabilities

- `controller-wheel`: adds party wheels with even shares and health bars that are opened for a spell. Exempts them from the eight-slot layout, and lets their shares follow the party during combat.

## Impact

- Adds the package `addons/DeckParty`, which requires DeckCentered, and lists it in `tools/packages.ps1`.
- Extends `SecureWheel.lua` (aiming with a variable number of shares, opening for a spell) and `WheelRing.lua` (drawing shares and health). Existing wheels keep their eight slots and behavior.
- Hooks the click of Blizzard's own gamepad action buttons, which DeckCentered has not done before. No bindings, bar contents or further game settings change.
- ControllerForever's "Open on a Friendly Spell" option hooks the same presses. Players should use only one of the two.
