# Proposal

## Why

The classic party frames show a member's health but not the heals already on
their way, so a controller player heals targets that someone else is about to
fill. Blizzard's own party frames show these heals, and the module hides the
compact ones that would.

## What Changes

- Each party frame's health bar shows the incoming heals the game reports for
  that member: the player's own first, those of others after it, in Blizzard's
  classic art and prediction colors.
- The segments end at the end of the health bar. A dead or offline member shows
  none.
- A new account-wide switch for the incoming heals, on by default, next to the
  aura switch.
- Without the game's heal calculator the frames work as before, without heals.
- Only heals the game reports are shown. The module estimates none, so heals
  over time and other effects the game leaves out stay invisible.

Out of scope: estimates for heals over time, absorb shields, overheal display
and every other party frame feature.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `party-frames`: frames also show incoming heals, with their own switch.

## Impact

- `DeckCentered_PartyFrames`: a new file for the heal bars, small changes in the
  main file and the TOC.
- Game APIs: `CreateUnitHealPredictionCalculator`,
  `UnitGetDetailedHealPrediction`, `UNIT_HEAL_PREDICTION`.
- Tests and their mock, the module and root READMEs, `ARCHITECTURE.md`,
  `DEVELOPMENT.md`, `tools/forever-source.ps1`.
- Secure buttons, D-pad targeting and combat deferral are unchanged.
