## Why

The party frames show a member's health and incoming heals but not the shield
that absorbs damage on top of it, so a healer cannot see how much a teammate can
still take. The owner asked for absorb shields and the Power Word: Shield debuff
on the party frames.

## What Changes

- The health bar of a party frame shows the member's damage absorb shield as
  Blizzard's classic party frame does: after the incoming heals, in the game's
  shield color with its striped overlay, and a glow at the right end when the
  shield reaches past the missing health.
- The existing incoming heal switch covers the shield too, and its label says so.
- **Not included: the Weakened Soul debuff.** The game gives an addon no safe way
  to pick that debuff out on a teammate in this build (see design.md). No
  substitute is shown.
- Heal absorbs are not drawn.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `party-frames`: new requirements for absorb shields on the health bar; the
  incoming heal opt-out also hides them.

## Impact

- `DeckCentered_PartyFrames`: `Heals.lua`, the main file (frame level of the mark
  frame, switch label), README. No new file.
- Tests and their mock, `tools/forever-source.ps1`, `ARCHITECTURE.md`,
  `DEVELOPMENT.md`, root `README.md`.
- No change to secure buttons, targeting, combat deferral, layout or aura icons.
