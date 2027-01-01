# Proposal

## Why

Blizzard's gamepad bars have no slots for back paddles. A healer who puts friendly spells on paddles with GamepadExtraButtons keeps both thumbs on the sticks, but loses the party wheel, because DeckCentered: Party leaves other addons' bars alone.

## What Changes

- A party spell on a paddle slot of GamepadExtraButtons opens the party wheel, on all four trigger layers, under the same rules as on Blizzard's bars.
- Nothing changes without GamepadExtraButtons, or if its buttons can no longer be found.

Out of scope: other paddle addons, a paddle bar of our own, and macros, items or harmful spells on paddles.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `party-casting`: presses on GamepadExtraButtons' slots open the wheel.

## Impact

- Changes `DeckCentered_Party` only. GamepadExtraButtons stays optional and unchanged; none of its code is copied, as its license reserves all rights.
- Relies on the button names and saved paddle list of GamepadExtraButtons 0.6.2.
