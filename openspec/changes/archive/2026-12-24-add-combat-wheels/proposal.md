# Proposal

## Why

Shared wheels refuse to open in combat and close when a fight starts, so controller players lose them exactly when quick access matters most. Entries also cannot cast, use items or target, because ordinary addon code may not do that.

## What Changes

- Add public registration of combat-safe wheels. An addon registers the wheel before a fight and gets a launcher the player can put on a key binding or in a crossbar macro.
- Add entries for registered wheels that cast a spell, use an item, run a macro, target a party member or cast on one. Ordinary callbacks remain available.
- Let addons disable single entries and Custom windows: greyed out, slot kept, not selectable.
- Open **Custom** in combat with every registered window.
- Keep an open combat-safe wheel, including the current aim, when a fight starts.
- Keep the aim-and-release gesture. While a combat-safe wheel is open, temporarily switch on the game's stick-as-buttons setting and restore it afterwards.
- Let only one wheel stay open: opening another DeckCentered wheel replaces it, and opening Blizzard's wheel cancels it. In combat, the first Menu press closes the open wheel and the next opens Blizzard's.
- Keep `OpenWheel` blocked in combat. Registered contents and disabled states stay fixed until a fight ends.

Out of scope: a built-in party wheel, an in-game wheel editor, cooldown or health display, and picking up spells from action bars.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `controller-wheel`: adds combat-safe registration, combat actions and disabled entries; lets registered wheels and Custom work in combat; permits one temporary game setting change.

## Impact

- Adds a secure input path beside `Wheel.lua` and moves Custom onto it. The ring artwork is shared; `OpenWheel` callers need no changes.
- Adds public methods to the `DeckCentered` table and one saved recovery value to `DeckCenteredDB`.
- Existing Custom key assignments and crossbar macros keep working.
- Adapts further MIT-licensed code from ImprovedForever_Wheel with attribution. ControllerForever is evidence only.
- Extends the wheel example addon, Lua tests and developer documentation.
