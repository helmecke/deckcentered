## Context

The party wheel's shares are assigned in the restricted `open` snippet of `DeckCentered/SecureWheel.lua`, also during combat. On Forever 1.60.1 snippets have `UnitExists` but no class or role call. See proposal.md for the motivation.

## Goals / Non-Goals

**Goals:** a fixed place for the tank without touching picking, aiming or drawing, which all read the share attributes.

**Non-Goals:** a setting; raids; updating the choice during a fight.

## Decisions

From the request that started this change (the session that owns the outcome):

- The tank takes the last share; the player stays first and the others keep party order.
- Order of preference: tank role; then, without a role, warrior, druid, paladin; then the same among damage dealers. Ties go to the lower party index, a healer is never picked, and a tank-role player leaves the order unchanged.
- A secret, missing or absent role or class raises no error. A secret class matches no class rule; a secret role is unknown, not "no role".
- A stale place during a fight is accepted.

Made while implementing:

- Insecure code chooses outside lockdown and writes one ring attribute, `tank`, holding the unit token; the snippet appends that unit last if it exists. Alternative: writing the whole order, which would freeze the members during combat.
- "No role" is any non-secret answer other than tank, healer or damage. Forever's documented value is `Constants.LFG_ROLEConstants.LFG_ROLE_NO_ROLE` (-1); testing for the three roles also covers a missing role call, without depending on that constant.
- Only party members are candidates. The player blocks the choice by the tank role alone, so a warrior player does not stop a party member from being chosen by class, as the request names only the role.
- The choice is refreshed on `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD`, `GROUP_ROSTER_UPDATE`, `PLAYER_ROLES_ASSIGNED`, `PLAYER_REGEN_ENABLED` and a party member's `UNIT_NAME_UPDATE`. The last is when a late class arrives: Forever's `CompactUnitFrame.lua` recolors by class on it.

## Risks / Trade-offs

- [A member joins or moves during a fight] → the chosen position may hold another player until the fight ends; each share still shows and casts on one unit.
- [The class rules guess wrong, such as for a feral druid with no role] → assigning the tank role decides it.
- [Identity restrictions lift without one of the events] → the choice waits for the next of them.
