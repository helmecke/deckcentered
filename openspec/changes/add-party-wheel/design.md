# Design

## Context

See [proposal.md](proposal.md) for motivation, and the [party-casting](specs/party-casting/spec.md) and [controller-wheel](specs/controller-wheel/spec.md) deltas for behavior.

`SecureWheel.lua` can already cast on `player` and `party1` to `party4` in combat. Its aim snippet picks the nearest of eight fixed slots, its contents are written before a fight, and `WheelRing.lua` draws eight fixed slots.

Static evidence, from Forever `1.60.1 (71619)`, revision `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`:

- A gamepad slot runs `PressActionButton` → `Click` → `OnClick` (`Blizzard_GamepadActionBars/MainActionBarFrame.lua:690`). Its action slot is the button's ID with `actionpage` 1 (`ActionBarButton.lua:1059–1095`).
- `SecureHandlerWrapScript` runs a snippet before a protected button's click, and returning `false` stops the click (`SecureHandlers.lua`, `Wrapped_Click`).
- Snippets have `GetActionInfo`, `IsSpellHelpful`, `IsSpellHarmful`, `UnitCanAttack`, `UnitExists`, `UnitPlayerOrPetInParty` and `PlayerInGroup`. They have no range check, unit comparison or unit name (`RestrictedEnvironment.lua`).
- `StatusBar:SetMinMaxValues` and `SetValue` are documented as accepting secret values from addon code. `UnitHealth` and `UnitHealthMax` may return them.
- ControllerForever wraps the same native buttons for the same purpose. Its license prohibits copying, so it is evidence only.

## Goals / Non-Goals

**Goals**

- Reuse the one secure ring, with its stick setting, input-loss handling and cleanup.
- Leave a press alone unless every condition for the wheel is met.

**Non-Goals**

- A general way to intercept actions, or public variable-share layouts for other wheels.
- Units beyond the player and their party.

## Decisions

### Confirmed by the user

| Topic | Decision | Reason, conditions and what it supersedes |
| --- | --- | --- |
| What a flick does | Pick a member and cast on them; the target stays. | Chosen over picking a heal for the current target, and over only targeting the member. |
| How the spell is chosen | "Every cast of a spell which can target a party member, not just heal, will trigger the wheel, select party member spell is cast on that party member." | Replaces the lead's proposals: one wheel with a page per heal, reopening on the last heal, or a button per heal. No class heal table is needed. |
| When to cast directly | Solo, in a raid, or with a party member already targeted. | Limits "every cast". |
| Spells that heal or harm | Attack if an enemy is targeted; otherwise open the wheel. | Chosen over always or never opening. Accepted cost: healing with such a spell mid-fight needs the enemy target dropped first. |
| Member display | Name and health bar. | Accepted cost: the shared wheel has to learn to draw bars. |
| Layout | "There should be as many compartments as party member evenly spaced, with 2 member each 50% of the wheel." The player counts as one share and stays at the top; shares are recalculated on each opening. | Supersedes the lead's fixed positions with blank slots. Accepted cost: directions change with the party's size. |
| Scope summary | Confirmed on 2026-12-24, including: B or the same spell cancels, another party spell switches; targeting yourself counts as a party member; dead members stay selectable; only Blizzard's gamepad bars; a separate addon, on by default, with one switch; raids, range, cooldowns and a spell list left out. | Follows from the choices above and the existing wheel rules. Also keeps `add-combat-wheels`' decision that addons supply wheels. |

### Awaiting the user

| Topic | Proposal | Why it differs from the confirmed summary |
| --- | --- | --- |
| A party member's pet is targeted | Cast directly, so the spell goes to the pet. | The summary said the wheel opens. In combat, snippets can only ask whether the target is a player **or pet** in the party. Opening the wheel for pets would mean opening it for targeted members too, which contradicts an explicit choice. |

### Implementation choices

- **Package.** Add `addons/DeckParty` with `## Dependencies: DeckCentered`, because it does nothing alone. It owns the hook, the spell list and the switch; DeckCentered owns the wheel.
- **Registration.** `RegisterWheel` accepts `layout = "party"` in place of `groups`. A separate method was rejected because ID, title, queueing and launcher rules are the same.
- **Opening for a spell.** The wheel's launcher button carries a `cast` snippet. DeckParty's snippet reaches it through a frame reference and calls `launcher:RunAttribute("cast", spellID)`, which returns `"opened"`, `"closed"` or nil. An ordinary click on a party wheel's launcher does nothing, as it names no spell.
- **Hook.** Wrap `OnClick` of the action buttons on the native pageable bars, outside combat, once each. Read the slot live, so page changes in combat work. Act on the press only; return `false` only for `"opened"` or `"closed"`. Replacing bindings was rejected because it would bypass Blizzard's paging and modifier layers.
- **Order of checks.** Same spell while open closes first. Then: switched on, known party spell, `PlayerInGroup()` is `party`, no attackable target for a heal-or-harm spell, and no target for which `UnitPlayerOrPetInParty` is true.
- **Spell list.** Outside combat, go through the spellbook and write one attribute per spell ID: party spell, or heal-or-harm. A party spell is helpful, has a range, and gives a range answer for the player. That excludes totem spells that count as helpful. Name resurrections and pet-only heals explicitly, since the range answer misjudges them. Refresh on `SPELLS_CHANGED` and after combat.
- **Rank.** Pass on the slot's own spell ID, so the pressed rank is cast.
- **Shares.** On opening, a snippet counts existing party positions, lists them clockwise after the player and stores the count. The `steer` snippet uses that count instead of eight; other wheels store eight.
- **Aim guard.** The present guard against springing past center compares slot numbers, which cannot work with two halves. Remember the stick's last aim angle and refuse a turn of more than 90 degrees without a new direction press. Use it for every wheel, so there is one rule.
- **Drawing.** Lay out icon, label and highlight from the share's angle. The stock highlight wedge fits an eighth of the circle, so draw larger shares from addon-owned textures, plus divider lines. Use the member's portrait as icon.
- **Health.** Give each share a status bar and pass `UnitHealthMax` and `UnitHealth` straight through without comparing or formatting them. Update on `UNIT_HEALTH` and `UNIT_MAXHEALTH` while the wheel is visible. Use `UnitIsDeadOrGhost` for the dead mark.
- **Switch.** One toggle through `RegisterSettings`, stored in `DeckPartyDB`. It writes one attribute outside combat; in combat it waits for the end.

## Risks / Trade-offs

- [Wrapping Blizzard's buttons may cause taint or blocked actions] → Wrap only outside combat, write no Lua fields or attributes on those buttons, and let every unhandled press through unchanged. Lua mocks cannot prove this.
- [Another UI may own input when the wheel is asked for in combat] → The existing lost-wheel rule applies: the press is used up, nothing is cast, and one press of B frees the controls.
- [With three or five people, straight down is the border between two shares] → Follows from the player at the top and even shares. The highlight shows who is aimed at before letting go.
- [Directions change when the party's size changes] → Accepted by the user with the layout.
- [ControllerForever's matching option would hook the same presses] → Document it. DeckCentered does not detect or change other addons.
- [A mouse click on a gamepad bar slot also opens the wheel] → Snippets cannot tell it from a press. Accepted, as aiming needs the controller anyway.
- [Changing the aim guard could regress existing wheels] → Keep the existing picking tests unchanged and passing.

## Migration Plan

Ship DeckCentered and DeckParty together. DeckParty checks that party wheels are supported and stays inactive with an older DeckCentered. To roll back, remove DeckParty; the hooks last only until a reload.

## Assumptions

None of these has been observed in the client:

- The wrap works on the native bars in combat with DeckCentered's ring. If it fails, this approach fails.
- Status bars draw restricted health values in combat. If not, the bar is omitted as the spec allows, and the user should hear of it because they chose health bars.
- `UnitPlayerOrPetInParty` is true for the player's own unit. If not, targeting yourself opens the wheel, contrary to the confirmed summary, and needs the user's decision.
- The names `DeckParty` and `layout = "party"` are proposals.
