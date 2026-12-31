# Design

## Context

See [proposal.md](proposal.md) for motivation and [the action-bar spec](specs/action-bar/spec.md) for behavior. This change was written down after the module was built in commit `1df5d53`.

Read in Gethe's Forever source for 1.60.1 (71619), commit `2b3f09328`:

- `GamepadActionBarButtonTemplate` inherits `ActionBarButtonTemplate`, whose label with the key `Name` carries the text.
- `ActionBarActionButtonMixin:Update` sets that text for every action for which `C_ActionBar.UsesActionText` is true, and empties it otherwise. No code found in the action bar addons sets the label's alpha or hides it.
- The four bars are found under `GamepadMainActionBarFrame.PageUnit`. Bar pages reuse the same buttons. The right cluster of the top bar is reserved for jump, interact and the like.
- The API documentation of `SetAlpha` for regions names no combat restriction.

Nothing above was observed in the client by us.

## Goals / Non-Goals

**Goals:**

- Leave the buttons' behavior and the game's own updates alone.

**Non-Goals:**

- No public API and no general styling of action buttons.

## Decisions

### Decisions of the user

| # | Decision | Condition or reason | Supersedes |
| --- | --- | --- | --- |
| U1 | Hide macro names on the gamepad action bar. | First request, 2026-12-30. | |
| U2 | The whole plan was confirmed: a module of its own named DeckCentered: Action Bar, the 28 regular buttons of the four bars, one switch that is on by default and account-wide, and the mouse and keyboard bars and the edit panel left as they are. | Presented as a plan on 2026-12-30 with these points, including that other actions with such a text lose it too. Confirmed on 2026-12-31. | |

### Decisions of the agent

**A module of its own.** No existing module covers the action bar. Placing it in the core was offered as the alternative and not recommended, because features live in modules. The saved variable is `DeckActionBarDB` and the provider ID `DeckActionBar`.

**Alpha 0 on the label.** The game rewrites the text with every update, so emptying it would need a hook on each button. The alpha stays, so it is set once when the addon loads. The alpha found is kept and put back when the switch is turned off. Nothing is written on the buttons themselves.

**All texts of that label.** Telling macros from other actions would need a check at every update. The README names the effect.

**Missing parts are skipped.** Without a bar, button or label, the others are still handled and no error is raised.

## Risks / Trade-offs

- [An action other than a macro loses its text] → Accepted in U2. The README says so.
- [A client update renames the label or sets its alpha] → `tools/forever-source.ps1` reports a missing name. It does not notice a new use of the alpha.

## Assumptions

- Setting the alpha of a label on a protected button is allowed in combat.
- The gamepad bars exist when the addon loads, because the game's own addon for them is not loaded on demand.
