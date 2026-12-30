# Proposal

## Why

The game shows experience in a long bar of its own, away from anything else the player looks at. A thin ring around the minimap shows the same progress where the eye already goes and clears a line from a small screen. The user knows such a ring from ControllerForever and wants it in DeckCentered.

## What Changes

- Add an optional module, DeckCentered: Minimap. It draws a thin gold ring around the game's round minimap that starts at the top and fills clockwise with the experience earned in the current level.
- Show rested experience as a paler stretch ahead of the fill, and what is still to earn as a dark track.
- Slide the fill and light its tip when experience is gained, and send one gold sweep around the ring on a level up.
- Hide the game's own experience bar while the ring is shown. A tracked reputation keeps its bar.
- Show no ring at the maximum level or while experience gain is off.
- Enable the ring by default, with one account-wide switch in the DeckCentered settings.

Out of scope: numbers or a percentage, a tooltip, a choice of color or width, other minimap shapes, reputation on the ring, and detecting other addons' rings.

## Capabilities

### New Capabilities

- `minimap-experience`: how experience appears around the minimap, when the game's own experience bar gives way to it, and how the player turns it off.

### Modified Capabilities

None.

## Impact

- Adds the package `DeckCentered_Minimap`, which requires DeckCentered, and lists it in `tools/packages.ps1`.
- Adds ring pictures of our own and the script that makes them.
- Changes the visibility and mouse input of the game's experience bar while the ring is shown. No bar is moved, reparented or unregistered, and no game setting changes.
- ControllerForever's XP Ring draws in the same place and hides the same bar. Players should use only one of the two. Its license forbids copying, so it is evidence only.
