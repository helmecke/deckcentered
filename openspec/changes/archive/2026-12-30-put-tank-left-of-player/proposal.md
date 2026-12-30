## Why

A healer reaches for the tank more than for anyone else, but the tank's share on the party wheel depends on the party position, so it moves from group to group. A fixed place can be flicked at without looking.

## What Changes

- The party's tank takes the last share of a party wheel, directly counterclockwise of the player. The player stays at the top; the other members keep party order.
- The tank is the member with the assigned tank role, else a likely one by class: warrior, druid or paladin, members without a role before damage dealers. A healer is never picked.
- The order stays as today when the player has the tank role or nobody qualifies.
- The choice is made outside combat; during a fight it stays as it was.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `controller-wheel`: the order of a party wheel's shares, and which member takes the last one.

## Impact

- `DeckCentered/SecureWheel.lua`; tests in `tests/secure_party.lua` and `tests/lib/secure_mock.lua`.
- `DeckCentered_Party/README.md` and `DEVELOPMENT.md`.
- No setting, no API change.
