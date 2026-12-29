# Proposal

## Why

The classic party frames show no auras, so a controller player cannot see on them what to remove from a teammate or which of their own buffs is still up. The player decided on 2026-12-29 to add exactly those two, superseding the earlier core-only scope.

## What Changes

- Each shown teammate's frame gets icons for two things only: debuffs the player can remove, and buffs the player cast (long passive buffs included).
- The game's own aura display does the selection and drawing, so it keeps working in combat.
- Icons take no mouse, block no click and leave D-pad targeting alone. No tooltips.
- A new account-wide switch turns the icons off; they are on by default.
- No pet frame, no player frame, no other auras.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `party-frames`: the frames show a limited set of aura icons, and the icons get their own opt-out.

## Impact

- `DeckCentered_PartyFrames`: aura display per button, one setting, README.
- Relies on Forever's `Blizzard_AuraContainer` (`CustomAuraContainerTemplate`).
- `tests/party_frames.lua` and its mock, `tools/forever-source.ps1`, `ARCHITECTURE.md`, `DEVELOPMENT.md`.
- No new dependency and no change to the core module.
