# Proposal

## Why

The wheels carry text above and below the ring that mostly repeats what the player already sees or knows. The party wheel does not show which spell it will cast where the player looks: in its open middle.

## What Changes

- The open party wheel shows the pressed spell's icon with its name below it in the middle, in and out of fights. Pressing another party spell updates both. Long names wrap to two lines.
- The party wheel shows no text or bar above or below the ring.
- On every shared wheel (open method, registered combat-safe, Custom, party), the top block (title, group name, page dots, shoulder prompts, bar) shows only when the wheel has more than one page.
- The bottom block (aimed entry's name, aim and close hints, bar) goes away on every wheel. It is meant for D-pad actions such as Emotes and Sit/Stand on Blizzard's main wheel, and no DeckCentered wheel has any.
- The message of a wheel without entries moves to the middle.

Unchanged: picking, closing, aim highlight, member portraits, names and health, which spells open the wheel, and the wheel's size and position.

Out of scope: greying out members, a dispel marker, a new setting, D-pad actions.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `controller-wheel`: wheels show page text only with several pages and nothing below the ring; the empty message and a party wheel's spell move to the middle.

## Impact

- `DeckCentered/WheelRing.lua` (drawing), `Wheel.lua` and `SecureWheel.lua` (what they pass to it), `Locales.lua` (two unused strings).
- The tests that read the removed texts, and the Lua mocks.
- `tools/forever-source.ps1`, `README.md`, `DEVELOPMENT.md` and the `DeckCentered_Party` README.
- No change to the public API: titles and group titles stay required and accepted.
