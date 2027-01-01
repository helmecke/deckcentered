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
- The debuff line also shows Weakened Soul, the debuff that stops a new Power
  Word: Shield. The game cannot be asked for that spell on a teammate, so the
  line shows short debuffs cast by players instead (15 seconds or less), which
  can include others, mainly in PvP (see design.md).
- The debuff line stays at five icons: four removable debuffs and one such short
  debuff.
- Heal absorbs are not drawn.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `party-frames`: new requirements for absorb shields on the health bar; the
  incoming heal opt-out also hides them. The aura selection, limit and placement
  requirements cover the short debuffs cast by players.

## Impact

- `DeckCentered_PartyFrames`: `Heals.lua`, `Auras.lua`, the main file (frame level
  of the mark frame, switch label), README. No new file.
- Tests and their mock, `tools/forever-source.ps1`, `ARCHITECTURE.md`,
  `DEVELOPMENT.md`, root `README.md`.
- No change to secure buttons, targeting, combat deferral, layout or buff icons.
