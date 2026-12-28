# Design

## Context

Source evidence only, from Gethe/wow-ui-source at `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac` (Forever 1.60.1 71619). No behavior below has been observed in the client. Paths are under `Interface/AddOns/`.

- `Blizzard_EditMode/Shared/EditModeManager.lua:468-471`: the Gamepad UI forces raid-style party frames.
- `Blizzard_UnitFrame/Shared/PartyFrame.lua:47-49` and `Mainline/PartyMemberFrame.lua:446-451`: the classic frames are then hidden.
- `Blizzard_GamepadTargeting/RaidPartyTargeting/RaidTargetDPAD.lua:74-92` targets through `CompactPartyFrame`; `Blizzard_GamepadSmartNavigation/SmartNavigation.lua:1207-1212` accepts only visible buttons with a valid rect. Alpha does not affect either.
- `SmartNavigation.lua:785-789,1220,1261` uses a button's custom cursor anchor for the cursor and for direction search. `Utility.lua:14-30,169-182` sets it, and notes secure values may be written only out of combat.
- `SmartNavigation.lua:1711-1727` picks the initial button by the compact button's real position, not the anchor.
- `Utility.lua` `SmartNavigation_MarkFrameIgnored` removes a frame from navigation.
- `GroupTargeting.lua` clicks the selected button, or reads its `unit`.
- `Blizzard_GamepadSharedUtility/PromptedBindings/PromptedBindingFooter.lua:245-248` parents prompt legends to the compact frame, so they inherit its alpha.
- `Blizzard_UnitFrame/Shared/CompactUnitFrame.xml:50,87-90`: selection highlight and ready-check icon ignore parent alpha.
- `Blizzard_UnitFrame/Shared/CompactPartyFrame.lua:159-212`: five member buttons include the player, are sorted by a replaceable function and are reassigned on roster changes; pet buttons exist too.

Reference only: the installed EllesmereUIRaidFrames 10.2.5 uses a secure group header (`EUI_RaidFrames_Party.lua:627-648,741-805`) and suppresses Blizzard frames invasively (`EllesmereUIRaidFrames.lua:950-968,1028-1053`). Its license does not permit reuse.

## Goals / Non-Goals

**Goals:** See proposal.md. Reversible changes to Blizzard frames; no restricted action from addon code.

**Non-Goals:** raid frames, a player frame, pets, auras, ready-check or range display, a preview mode, dragging, changes to Edit Mode, game settings, bindings, the party wheel or presets, and support for other party frame addons.

## Decisions

### Decision log

"Player" is the addon's owner, whose choices reached the planner through the lead session. "Planner" is the planning agent (Sonnet 5.6); its choices are not yet confirmed by the player.

| # | Decision | By | Reason | Conditions / supersedes |
| --- | --- | --- | --- | --- |
| 1 | Show Blizzard's default party frames under the Gamepad UI, horizontal like Ellesmere | Player | Initial goal | Layout refined by 8 |
| 2 | Separate module `DeckCentered_PartyFrames`, requires core, on by default, account-wide opt-out | Player | Family convention | |
| 3 | Act only under the Gamepad UI; restore Blizzard behavior when it is off, the module is disabled or Edit Mode is open; no raid changes | Player | Leave other modes alone | |
| 4 | Keep party wheel, direct bindings and presets | Player | No regressions | |
| 5 | Classic portraits and bars with Blizzard art | Player | Wanted look | Originally preferred the native frames; accepts a matching replacement. Supersedes that preference |
| 6 | Four secure unit buttons `party1`-`party4`, no player frame | Player, after an Opus 5.6 review | Forever hides the native ones | Supersedes an Ellesmere-like secure group header |
| 7 | Show only portrait, name, health, power, dead/offline and current target | Player | Core information | No pets or auras. Supersedes the first assumption that pets follow Blizzard |
| 8 | Horizontal by default, shown members centered near the bottom; optional column at bottom left growing upward; own X/Y offsets per layout | Player | Small screen | |
| 9 | Temporary gaps or off-center in combat are fine; recenter afterwards, defer restricted work | Player | Combat restrictions | |
| 10 | Preserve D-pad targeting; the current target mark suffices, no preview | Player | Controller use | Row navigates left/right, column up/down |
| 11 | No competing party frame replacements are assumed | Player | Scope | |
| 12 | Keep `CompactPartyFrame` shown and transparent instead of replacing Blizzard's selector; map cursor anchors by unit, accounting for player, sorting and roster changes; never mislead | Opus 5.6 review, adopted | Targeting needs visible, valid compact buttons | Falls back to unchanged Blizzard frames if unavailable. Supersedes the Ellesmere-like replacement with a secure group header and its own selection handling |

### Planner decisions

Each can be revised without changing the module's shape.

- **Self in targeting:** the player's compact button stays selectable and its cursor points at Blizzard's `PlayerFrame`. Alternative: ignore it in navigation, which would remove self-targeting that exists today. Condition: revisit if the player wants a different behavior.
- **Pets:** pet compact buttons are marked ignored while active, because no pet frame exists to point at (follows 7).
- **Signed offsets:** add an `"offset"` setting type to the core. The existing placement type allows only nonnegative insets and no X offset on a centered anchor. Alternative: corner anchors, which would lose centering.
- **Clicks:** left click targets, right click opens the unit menu, as Blizzard's frames do.
- **Defaults:** row offset `x = 0, y = 220` from bottom center; column offset `x = 24, y = 220` from bottom left, in UIParent units, chosen to sit above the action bars.

### Frames

A non-secure module creates one container and four `SecureUnitButtonTemplate` buttons at load, outside combat. A state driver on the container hides it in raids; unit watch shows each button. Positions are recomputed out of combat from the existing members: a centered row, or a column from the bottom left. Fixed frames were chosen over a secure group header (decision 6).

Art is referenced by Blizzard's atlas names (`UI-HUD-UnitFrame-Party-PortraitOn` and its bar, mask and state variants); no files are copied. Health and power go straight into status bars, and names into font strings, without arithmetic or comparisons, so secret values pass through. A secret `UnitIsUnit` result is passed to a widget method that accepts secret booleans if Forever has one, else the mark stays hidden.

### Targeting through proxies

Each compact member button gets one permanent custom cursor anchor, set out of combat, to its own invisible, unprotected proxy frame. The proxy is then laid over the new frame matching the button's current `unit`, or over `PlayerFrame` for `player`. When Blizzard reassigns units (hook on `CompactUnitFrame_SetUnit`), only the proxy moves, which is allowed in combat. Anchoring directly to the unit buttons would need a secure write that combat forbids, leaving the cursor on the wrong frame after a roster or sort change. A button whose unit has no visible counterpart has no proxy rect and is therefore not selectable.

### Suppressing the compact frame

While active: compact frame alpha 0; highlight and ready-check regions alpha 0; mouse off on its buttons; `SetIgnoreParentAlpha(true)` on the two targeting prompt legends. Nothing is hidden, reparented or unregistered, so Blizzard's selector keeps working. The prompts stay at Blizzard's frame position. The module records each prior value and restores exactly what it changed, reapplying after Blizzard sets the frames up again.

### One state function

One `Update` derives "active" from Gamepad UI, switch, Edit Mode and group type, then applies or restores. It runs on the matching events, the Gamepad UI transition callbacks and Edit Mode enter/exit. In combat it only marks itself pending and runs on `PLAYER_REGEN_ENABLED`. Before any change it checks that every needed frame and function exists.

## Risks / Trade-offs

- [`PlayerFrame` is far from the row, so D-pad direction search may not reach it after leaving it] → Initial selection still follows Blizzard; the player decides after trying it whether another self behavior is wanted.
- [Unit button clicks in combat are unverified] → Plain secure templates and attributes only.
- [Cursor alignment and scaled rects are unverified] → Geometry tests; offsets on the anchor are constants in one place.
- [Addon writes to smart navigation values or compact frames taint Blizzard code] → Use only Blizzard's setter functions, out of combat; write no Lua fields on Blizzard frames.
- [Invisible frames still catch the mouse, or other children ignore parent alpha] → Disable mouse and list the known regions; tests cover them.
- [Blizzard's ready-check icons disappear with the compact frame] → Accepted by the core-only scope (decision 7).
- [Entering Edit Mode or toggling the Gamepad UI in combat cannot be applied] → Applied when combat ends (decision 9).
- [A client update renames the internals] → Safe fallback; record the build in `DEVELOPMENT.md`.

## Migration Plan

New package plus one additive core setting type; deploy both together. Against an older core without `supportsOffset`, the module registers only its toggles and uses default offsets. Rollback: disable or remove the module and reload.

## Assumptions

- No other addon replaces Blizzard's party frames (decision 11).
- The pinned source matches the installed client; nothing here is a runtime claim.

## Open Questions

None block implementation. The planner decisions above await the player's confirmation; the self-targeting one would change `specs/party-frames` and tasks 3.2 if revised.
