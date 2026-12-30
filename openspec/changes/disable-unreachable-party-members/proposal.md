# Proposal

## Why

The player reported that a pick on the party wheel cast on themselves, and asked: "out of range spells should not cast on me, maybe show out of range as disabled?" The wheel only checks that the picked position exists. When the game finds no valid target there, Auto Self Cast puts the spell on the player (assumed cause, not observed; see [design.md](design.md#assumptions)).

## What Changes

- A party wheel pick of a member the pressed spell cannot reach (too far, not drawn, offline, other phase) casts nothing and leaves the wheel open.
- One exception, decided by the user: in combat, for a member who is drawn and only beyond the spell's range, the wheel closes and the pick goes to the game, which is expected to answer with its out-of-range error. The same happens in combat for a resurrection on a dead member and for Ritual of Summoning on a member who is not drawn or offline; neither can land on the player instead.
- Such a member is greyed out (portrait and health fill, also the name) and never highlighted, updated while the wheel is open, in and out of combat. Health stays readable and "Dead" stays.
- A dead or ghost member is refused and greyed for every spell but a resurrection. For a resurrection, a released ghost is greyed only when offline, as the game may report the ghost's whereabouts instead of the corpse's.
- The player's own share, a targetable member with no range answer and a dead member in resurrection range stay pickable. Ritual of Summoning keeps working on far members.
- The party wheel's `cast` snippet takes an optional second argument saying which targets the spell can reach. Without it, the wheel assumes a living member the game lets the player help. This changes behavior for other addons' party wheels.
- No new switch and no blocked buttons.

Out of scope: direct casts at a targeted member, line of sight, party frame fading, the Auto Self Cast setting and other wheels.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `party-casting`: a pick does not cast on a member the pressed spell cannot reach, apart from the exception above; dead members are picked only where the spell reaches them.
- `controller-wheel`: unreachable shares on a party wheel are greyed, never lit and do not pick, apart from the exception; the addon names the reachable targets with the spell.

## Impact

- `DeckCentered/SecureWheel.lua`: a secure target check, range reads and a far mark written outside combat.
- `DeckCentered/WheelRing.lua`: greyed shares.
- `DeckCentered_Party/DeckCentered_Party.lua`: classify resurrections and Ritual of Summoning, pass the reach on.
- Tests under `tests/`, the party wheel section of `DEVELOPMENT.md`, `README.md` and `DeckCentered_Party/README.md`.
- Ship `DeckCentered` and `DeckCentered_Party` together: a new core with an older module would refuse a far Ritual of Summoning.
