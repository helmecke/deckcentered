# Design

## Context

See [proposal.md](proposal.md) for motivation, and the [party-casting](specs/party-casting/spec.md) and [controller-wheel](specs/controller-wheel/spec.md) deltas for behavior.

`SecureWheel.lua` can already cast on `player` and `party1` to `party4` in combat. Its aim snippet picks the nearest of eight fixed slots, its contents are written before a fight, and `WheelRing.lua` draws eight fixed slots.

Static evidence, from Forever `1.60.1 (71619)`, revision `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`:

- A gamepad slot runs `PressActionButton` → `Click` → `OnClick` (`Blizzard_GamepadActionBars/MainActionBarFrame.lua:690`). Its action slot is the button's ID with `actionpage` 1 (`ActionBarButton.lua:1059–1095`).
- `SecureHandlerWrapScript` runs a snippet before a protected button's click, and returning `false` stops the click (`SecureHandlers.lua`, `Wrapped_Click`).
- Snippets have `GetActionInfo`, `IsSpellHelpful`, `IsSpellHarmful`, `PlayerCanAttack`, `UnitExists`, `UnitPlayerOrPetInParty` and `PlayerInGroup`. They have no range check, unit comparison or unit name (`RestrictedEnvironment.lua`).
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
| A party member's pet is targeted | Cast directly, so the spell goes to the pet. | Supersedes the confirmed summary, in which the wheel opened. In combat, snippets can only ask whether the target is a player **or pet** in the party. Chosen over always opening the wheel for friendly targets, which would also open it for targeted members. |

### Implementation choices

- **Package.** Add `addons/DeckParty` with `## Dependencies: DeckCentered`, because it does nothing alone. It owns the hook, the spell list and the switch; DeckCentered owns the wheel.
- **Registration.** `RegisterWheel` accepts `layout = "party"` in place of `groups`. A separate method was rejected because ID, title, queueing and launcher rules are the same.
- **Opening for a spell.** The wheel's launcher button carries `cast` and `close` snippets. DeckParty's snippet reaches it through a frame reference and calls `launcher:RunAttribute("cast", spellID)`, which returns `"opened"`, `"closed"` or nil. `close` only closes a wheel open for that spell, so DeckParty can do that before its own conditions without reading DeckCentered's ring. An ordinary click on a party wheel's launcher does nothing, as it names no spell.
- **Hook.** Wrap `OnClick` of the action buttons on the native pageable bars, outside combat, once each. Read the slot live, so page changes in combat work. Decide on the press; return `false` only when the wheel closed or `cast` answered. A release reaches the button too: a gamepad's through `PressActionButton`, and a mouse click casts on it (`TriggerSecureClick`). A taken press therefore marks the pressed button with an attribute, and that button's next release runs Blizzard's handler under the button name `deckparty`, whose `type` and `typerelease` attributes are empty. The handler resets `clickedUsingMouse` and acts on nothing. A wrap on `OnDragStart` drops the mark, because a drag ends a press without a release. Replacing bindings was rejected because it would bypass Blizzard's paging and modifier layers.
- **Order of checks.** Switched on comes first; switched off, the hook takes no press, and applying the switch closes the party wheel it opened. Then the same spell while open closes. Then: known party spell, `PlayerInGroup()` is `party`, no attackable target for a heal-or-harm spell, and no target for which `UnitPlayerOrPetInParty` is true.
- **Spell list.** Outside combat, go through the spellbook and write one attribute per spell ID: party spell, or heal-or-harm. A party spell is helpful, has a range, and gives a range answer for the player. That excludes totem spells that count as helpful. Spells that answer may misjudge are named instead, by one spell ID each, matched by localized name to cover all ranks: resurrections (also Forever's druid Revive), dispels, spells for another member only (Blessing of Sacrifice, Divine Intervention, Ritual of Summoning), and Dispel Magic and Holy Shock as heal-or-harm. Mend Pet and Health Funnel are excluded by name. IDs and texts come from Wowhead Forever. Refresh on `SPELLS_CHANGED` and after combat.
- **Rank.** Pass on the slot's own spell ID, so the pressed rank is cast.
- **Shares.** On opening, a snippet counts existing party positions, lists them clockwise after the player and stores the count. The `steer` snippet uses that count instead of eight; other wheels store eight.
- **Aim guard.** A guard comparing slot numbers cannot work with two halves. Remember where the stick last aimed, as a direction, and refuse a turn beyond 135 degrees (a cosine below -0.7071) without a new direction press. Use it for every wheel, so there is one rule. The old guard allowed two of eight slots, turns of up to 135 degrees, so eight-slot wheels accept every turn they accepted before; a turn of exactly 135 degrees from a diagonal stays refused. A spring back past center, about 180 degrees, is refused for any number of shares.
- **Drawing.** Lay out portrait, name and health bar from the share's angle. The stock ring, atlas `gamepad-radial-menu-wheelbg` (`GamepadRadial.xml`), bakes eight spokes into one texture with the disc and rims, and the pinned source names no variant without them. The user wants the game's own style, so a party wheel hides the full ring and draws the same atlas in sectors, on the same draw layer. A sector is one texture: `SetVertexOffset` places its corners and the eight-value `SetTexCoord` picks the art, only turned or mirrored, never stretched.
  - Each divider gets a 26 degree sector holding the nearest stock spoke and its bevels, turned into place.
  - The arc up to the next one holds only art within 9.5 degrees of a stock compartment's middle, walked to and fro, so neighbouring edges show matching art, as far as the stock ring repeats every 45 degrees.
  - Sectors run from radius 50, inside the open hub, to 258, past the rim, so their straight edges never cut the round art.
  - The file and the atlas's place in it come from `C_Texture.GetAtlasInfo`, pixel snapping is off, and the layout is redone only when the count changes. Without that data the wheel draws a dark band and one line per divider.
  - The highlight stays a gold fill in addon-owned strips, within the rims and off the spokes. `gamepad-radial-menu-selected` is an eighth wedge whose source gives its size and place but not where the art lies inside, so cutting it could not be checked without seeing it.
  - Rejected: imitating the ring with coloured lines and strips (the first fix, not the game's style). The spell's name stands under the title, so a switch shows.
- **Health.** Give each share a status bar and pass `UnitHealthMax` and `UnitHealth` straight through without comparing or formatting them. Update on `UNIT_HEALTH` and `UNIT_MAXHEALTH` while the wheel is visible. Use `UnitIsDeadOrGhost` for the dead mark.
- **Switch.** One toggle through `RegisterSettings`, stored in `DeckPartyDB`. Outside combat it writes one attribute and, switching off, closes its open wheel; in combat it waits for the end.

## Risks / Trade-offs

- [Wrapping Blizzard's buttons may cause taint or blocked actions] → Wrap only outside combat, write no Lua fields on those buttons, only the three attributes of a taken press from the secure snippet, and let every unhandled press through unchanged. Lua mocks cannot prove this.
- [Another UI may own input when the wheel is asked for in combat] → The existing lost-wheel rule applies: the press is used up, nothing is cast, and one press of B frees the controls.
- [With three or five people, straight down is the border between two shares] → Follows from the player at the top and even shares. The highlight shows who is aimed at before letting go.
- [Directions change when the party's size changes] → Accepted by the user with the layout.
- [ControllerForever's matching option would hook the same presses] → Document it. DeckCentered does not detect or change other addons.
- [A mouse click on a gamepad bar slot also opens the wheel] → Snippets cannot tell it from a press. Accepted, as aiming needs the controller anyway.
- [A mouse press whose release never arrives and starts no drag, such as a button hidden while held] → Its mark stays, and that button's next release does nothing: one mouse click may be lost. No wrap sees the mouse go down.
- [The pad presses a slot whose taken mouse press is still held] → That pad press does nothing. Accepted: nothing is cast wrongly, and it takes both inputs on one slot at once.
- [Quick Keybind mode starts while a taken press is held] → Blizzard's handler would see the release as a key named `deckparty`. Accepted as remote; whether the game can get there is unverified.
- [The pad's mapping loses its right stick during combat] → The press is taken and no wheel can aim, so it is used up. Accepted: the `controller-wheel` spec treats combat wheels this way. No workaround.
- [The client refuses to switch `GamePadStickAxisButtons`] → The same outcome and the same acceptance: the wheel cannot be aimed.
- [Changing the aim guard could regress existing wheels] → Keep the existing picking tests unchanged and passing.

## Migration Plan

Ship DeckCentered and DeckParty together. DeckParty checks that party wheels are supported and stays inactive with an older DeckCentered. To roll back, remove DeckParty; the hooks last only until a reload.

## Client trial

A throwaway addon ran in one party fight on 2026-12-24, on `1.60.1 (71619)`, with three people and a priest. It wrapped the same buttons and toggled a plain protected panel.

- The wrap took on all 28 pageable buttons. In combat, one press of a party spell showed the panel and a second hid it. An attack still cast, as the player reported. No blocked action or addon error was logged.
- `UnitHealth` was secret for every unit, and `UnitHealthMax` for party members. The bars still followed health, as the player reported.
- `UnitPlayerOrPetInParty("player")` was true in a snippet; with an enemy or no target, `"target"` was false.
- ControllerForever may have been running during this trial: its saved state was enabled when the session ended. As it wraps the same buttons, the trial does not show the wrap working alone.
- The spell list held heals, shields, buffs and Cure Disease, all with their ranks, plus Mind Vision. Resurrection and Dispel Magic were absent; whether the character knew them was not recorded. `C_Spell.IsSpellInRange` documents nil for a missing or invalid target, and the player is no valid target for a resurrection; for dispels nothing shows what it answers. Both are therefore named (see Spell list).

## In-game result

The user tried the installed party wheel on 2026-12-24, with ControllerForever off, and reported:

- Casting works while the bar-switching trigger is held.
- The heal lands on the picked member, and the enemy target stays.
- With yourself, a party member or a pet targeted, the heal casts directly.
- Dispel Magic without an enemy target works.
- Names, health bars and highlight are readable.
- Aiming in the existing wheels feels the same.
- No blocked-action message appeared while attacking and changing bars in combat.

One fault: with three people, the stock ring's eight spokes showed behind the three shares, so the wheel read as eight compartments. The user's decision is as many evenly spaced compartments as party members (see Drawing).

## Assumptions

Accepted by the user, not observed:

- A resurrection works through the wheel. It was not tried, because nobody died.

Not observed in the client:

- `GetAtlasInfo` gives a file for the ring's atlas, and the sectors show it: their edges leave no seam, and the art's light looks right when turned or mirrored.
- The stock art is 540 by 541 around the ring's centre, with the spokes every 45 degrees and their bevels within 13 degrees of them, as measured on a screenshot.
- The gold fill stays within the rims at 1280x800.
- The names `DeckParty` and `layout = "party"` are proposals.
