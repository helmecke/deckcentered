# Proposal

## Why

When the player looks away from a world unit or object, the card vanishes at once and the game's own tooltip becomes visible for the length of its fade. The player sees a second tooltip in another place just as inspection ends, which is the clutter the card is meant to remove.

## What Changes

- The card fades out when the game fades its world tooltip, instead of vanishing.
- The game's tooltip stays hidden for the whole of that fade if the card was showing for the same inspection.
- A new inspection or a UI tooltip interrupts the fade at once.
- Where the game hides its tooltip without a fade, the card still disappears at once.
- If the game's own tooltip was showing because the card could not represent the content, it keeps its normal fade.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `world-tooltips`: define how the card ends with an inspection, and extend native suppression through the fade that follows a shown card.

## Impact

- `DeckCentered_Tooltip/WorldTooltip.lua`: dismissal handling and the card's fade.
- `tests/world_tooltips.lua`: the mock gains the game's real dismissal order, including `FadeOut`. One assertion that accepts the current behavior changes.
- `tools/forever-source.ps1`: traces the additional game call the module relies on.
- `DeckCentered_Tooltip/README.md`: describes how the card goes away.
- No new settings, saved values, dependencies or changes to other modules.
