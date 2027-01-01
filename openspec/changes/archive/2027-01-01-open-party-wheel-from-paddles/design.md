# Design

## Context

See [proposal.md](proposal.md) for motivation and [the party-casting spec](specs/party-casting/spec.md) for behavior.

Read in the installed GamepadExtraButtons 0.6.2 (`Core.lua`) and in Gethe's Forever source for 1.60.1 (71619):

- Each paddle has a hidden secure button per layer, named `GamepadExtraButtonsAction<id><Base|LT|RT|LTRT>`. Its slot is in the `action` attribute. The IDs are in `GamepadExtraButtonsDB.buttons`.
- A router picks the layer and clicks that button through `SECURE_ACTIONS.click`, which calls `Click(button)` without a down state. There is one click per press and no release.
- The buttons are made on `PLAYER_ENTERING_WORLD`, and when the player adds a paddle.

Nothing above was observed in the client by us.

## Goals / Non-Goals

**Goals:**

- The same decision for a press on a bar and on a paddle.

**Non-Goals:**

- No public API for other bar addons.

## Decisions

### Decisions of the user

| # | Decision | Condition or reason | Supersedes |
| --- | --- | --- | --- |
| U1 | The party wheel must work on paddles. | Answer on 2027-01-01; repeated as "a must" when asked whether to build it. | |
| U2 | Try a ready-made paddle addon before building one. | Answer on 2027-01-01. The trial in a dungeon felt good for Renew and Shield. GamepadExtraButtons is the addon found installed. | |
| U3 | Accept and archive the change. | The player installed it, reported on 2027-01-01 that it feels good, and then approved archiving. The special cases named in the module's README were not reported on. | |

### Decisions of the agent

**Extend DeckCentered: Party instead of adding a module.** Only the source of the press is new.

**Wrap the layer's button, not the router.** The router would have to be asked for the layer again. The layer's button knows its slot.

**One shared snippet.** Both hooks use the same text up to the point where the wheel has taken the press. Blizzard's buttons then need their release handled; a paddle press is simply stopped.

**Look again on the next frame and when a slot changes.** The order in which two addons receive the same event is not ours to set. A new paddle counts when a spell is dropped on it.

## Risks / Trade-offs

- [An update of GamepadExtraButtons renames its buttons] → Its presses cast as they do without the module. The README names the version.

## Assumptions

- A hidden, parentless secure button runs its wrapped click in combat. GamepadExtraButtons' own router relies on the same.
