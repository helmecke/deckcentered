# Proposal

## Why

The classic party frames do not show who is out of reach, who answered a ready
check, who is already being resurrected or summoned, or who has drawn an enemy.
The module also hides Blizzard's compact frame, and with it the ready check
marks the player would otherwise see.

## What Changes

- A member out of range or in another phase is faded.
- Ready check answers show on the member's portrait and stay for a while after
  the check ends.
- An incoming resurrection or summon shows in the same place.
- A member an enemy is attacking gets a crossed-swords mark on the portrait.
- Two new account-wide switches, both on by default: range fading, and the
  status marks (ready check, resurrection, summon and aggro together).
- Where the game does not offer what a feature needs, or keeps a value secret,
  that feature shows nothing and the frames work as before.

Out of scope: every other party frame feature, such as absorbs, a dispel
highlight, other debuffs, raid markers, roles and sounds.

This change is built after `add-party-frame-incoming-heals` and is archived after
it: its delta extends that change's version of "Core information only".

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `party-frames`: frames also show range, ready check, resurrection, summon and
  aggro, with two switches.

## Impact

- `DeckCentered_PartyFrames`: a new file for the status display, small changes in
  the main file and the TOC.
- Game APIs: `UnitInRange`, `C_CurveUtil.EvaluateColorValueFromBoolean`,
  `UnitPhaseReason`, `GetReadyCheckStatus`, `UnitHasIncomingResurrection`,
  `C_IncomingSummon`, `UnitThreatSituation` and their events.
- Tests and their mock, the module and root READMEs, `ARCHITECTURE.md`,
  `DEVELOPMENT.md`, `tools/forever-source.ps1`.
- Secure clicks, D-pad targeting and combat deferral are unchanged.
