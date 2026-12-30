# Design

## Context

See [proposal.md](proposal.md) for motivation, and the [party-casting](specs/party-casting/spec.md) and [controller-wheel](specs/controller-wheel/spec.md) deltas for behavior.

- `AIM` in `DeckCentered/SecureWheel.lua` hides the ring and then checks only `UnitExists` before it casts (lines 214–242).
- Restricted snippets have `PlayerCanAssist`, `PlayerCanAttack`, `SecureCmdOptionParse`, `UnitIsDead` and `UnitIsGhost`, but no range, visibility or connection function (`RestrictedEnvironment.lua`, Forever `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`).
- `SecureActionButton_OnClick` passes the unit attribute to `CastSpellByID(spellID, unit)` after checking only that it exists (`SecureTemplates.lua:396–403, 719–721`).
- Ordinary code can write the ring's attributes outside combat only. The ring's `state-combat` driver (`SecureWheel.lua:259`) is updated on an `OnUpdate` after `PLAYER_REGEN_ENABLED`, not inside the event (`SecureStateDriver.lua:119–144`).
- `AIM` arms the ring before it can refuse, and `arm` leaves `ready` false while the stick reads 0.5 or more (`SecureWheel.lua:72–74, 179–186, 208`).
- A direction press sets the aim from the stick, or from the pressed direction near center, with no guard (`SecureWheel.lua:188–200`). The ring's tick returns early unless `aimed` is set (line 123), which `arm` clears, and game events can bring a tick forward (`SecureStateDriver.lua:142–144`).
- `Check` runs ten times a second, every frame while a pick is armed, and once on a direction press before its release (`SecureWheel.lua:429–433, 552–572`).
- `C_Spell.IsSpellInRange(spell, unit)` returns true, false or nil. No event reports a party member entering or leaving a spell's range: `SPELL_RANGE_CHECK_UPDATE` is for the current target only.
- ControllerForever is evidence only; its license forbids copying.

## Goals / Non-Goals

**Goals**

- Refuse in the secure snippet whatever it can know, in and out of combat.
- Block no button and keep spell knowledge in the Party module.

**Non-Goals**

- Line of sight, direct casts, party frames, the Auto Self Cast setting, other wheels and a new switch.
- The existing lost-wheel shield.

## Decisions

### Confirmed by the user (2026-12-29)

| Topic | Decision | Reason, conditions and what it supersedes |
| --- | --- | --- |
| Goal | "out of range spells should not cast on me, maybe show out of range as disabled?" | The report came from picking a member on the party wheel. |
| Scope | Party wheel picks only. | Direct casts at a targeted member are not covered. |
| Letting go on a greyed member | The wheel stays open. | Supersedes, for these members, the rule that a pick closes the wheel. Narrowed by the last row. |
| Acceptance criteria | Confirmed as summarized: casts nothing when out of reach (too far, not drawn, offline, other phase), in and out of combat, also between aim and release; greyed portrait and fill, never lit, live, health readable, "Dead" stays; wheel stays open, next aim, B and the same spell work; own share, unknown range and dead members in resurrection range pickable; Ritual of Summoning works on far members. Range is the pressed spell's own, not `UnitInRange`. No separate switch. The Auto Self Cast setting is not changed. | Supersedes `add-party-wheel`, which left range out and kept every dead member selectable. |
| Visible but too far, in combat | "Accept that it closes": the wheel may close, and letting go should give only the game's out-of-range error. The range shield is dropped; this change blocks no button. | Only in combat, only for a drawn member who is beyond the spell's range and otherwise a valid target. Reason: keeping the wheel open there needed an input shield that could not be shown to work. Supersedes "the wheel stays open" for this one case. |

### Decided by the lead (2026-12-29, after an independent review)

| Topic | Decision | Reason, conditions and what it supersedes |
| --- | --- | --- |
| Dead members | Without a reach and with `"harm"`, dead and ghost members are refused and greyed, in and out of combat. Resurrections keep them pickable. | The user's goal: a heal on a dead member must not land on the player. Supersedes "a heal picked on a dead member is unchanged". |
| Next aim after a refusal | The ring is ready at once. Until the stick has rested, a new direction press more than 135 degrees from the refused aim sets no aim. | "The next aim works", yet a spring-back that sends its own press must never pick: the opposite share can be the player, the reported bug. Accepted cost: a deliberate flick to the opposite side in that moment is ignored. Supersedes "ready at once, whatever the stick reads", and narrows the confirmed "next aim works". |
| Combat guard for far marks | The game's `[combat]` condition; marks are not cleared when a fight starts. | Restricted `PlayerInCombat` also counts the pet's fight. Supersedes the clearing, the write stop and the pet exception. |
| Near-center press after a refusal (2026-12-29, after the code review) | While a refused aim is kept, a press read too near center, where the pressed direction stands in, is ignored when it is 90 degrees or more from the refused aim (cosine below 0.01, so rounding cannot let an exact 90 through). The 135-degree rule stays for presses with a readable stick. | A spring-back can only press directions 90 degrees or more from the refused aim, exactly 90 when flick and spring-back are both read near center, so this covers every one; a diagonal one presses two, one of them under 135 degrees. Narrows the row above and the confirmed "next aim works". |
| Released ghosts (2026-12-29, after the code review) | For a resurrection (`"dead"`), a ghost member is greyed and marked only when offline; visibility, phase and range of the ghost do not count. Dead members who have not released keep the full check. | Those answers may describe the ghost rather than the corpse the resurrection goes on. The game decides, and a resurrection cannot go on the living player. Narrows "too far" in the acceptance criteria. |
| Phase and Ritual of Summoning | Phase does not stop the ritual, like range and visibility. | Aligns the spec with the design; the game decides. |

### Implementation choices (proposed by the planning agent, open to revision)

**1. Two checks at release.** For a party pick other than `player`, whose position exists, and before `ring:Hide()`, `AIM` refuses if:

- the game gives the spell no target, by the table below, in and out of combat; or
- the player is out of combat and the ring has the far mark for that unit.

A refusal leaves the wheel open with the aim dropped. Empty and disabled slots of other wheels stay as they are. After `arm`, it:

- sets `ready` to true, so the next aim works whatever the stick reads;
- keeps the refused aim's direction (`aimx`, `aimy`) in ring attributes of its own.

While that direction is kept, a direction press sets neither `aimed` nor `sticky`, so its release picks nothing, if its aim from the stick has a cosine below -0.7071 to it, the rule `follow` uses, or if the stick is too near center to read and the pressed direction has a cosine below 0.01 to it. Any other press aims at once and leaves the kept direction in place.

The ignored press's release is an ordinary let-go without an aim, which arms the ring again and would leave `ready` false with the stick still deflected. While a direction is kept, such a let-go sets `ready` to true.

The tick drops the kept direction once it has seen the stick near center (squared length below 0.04) twice in a row, with no direction press between. This check comes before the early return for an unaimed ring. Two sightings, not one: a single tick can sample a spring-back as it crosses center and let its press through. The kept direction is also dropped when the ring opens or closes.

`reach` is a ring attribute written by `cast` from its second argument.

| `reach` | The game has a target when |
| --- | --- |
| nil | `PlayerCanAssist`, and neither `UnitIsDead` nor `UnitIsGhost` |
| `"harm"` | `PlayerCanAssist` or `PlayerCanAttack`, and neither `UnitIsDead` nor `UnitIsGhost` |
| `"dead"` | `PlayerCanAssist` or `UnitIsDead` or `UnitIsGhost` |
| `"any"` | always |

An empty position keeps its current behavior: the wheel closes and nothing is cast.

In combat only this table applies, so a pick it passes goes to the game: a drawn member only out of range (the user's decided case) and also, under `"dead"`, a dead member who is not drawn or offline, and under `"any"`, an offline member. Without the shield nothing can hold these: snippets have no connection or visibility function. Neither a resurrection nor Ritual of Summoning can go on the living player instead, so the cost is a closed wheel.

**2. Reach without spell knowledge in the core.** The Party module maps its spell list to the argument: heal-or-harm spells to `"harm"`, resurrections to `"dead"`, Ritual of Summoning to `"any"`, everything else to nil. Only resurrections are told apart for dead members, so they do not depend on the game calling a dead member assistable. Rejected: a spell list in the core; exempting every dead member, which would let a heal through to a dead member.

**3. State of a share.** Ordinary code reads each share but the player's whose position exists. It is *unreachable* if the check by the table fails (with `UnitCanAssist`, `UnitCanAttack` and `UnitIsDeadOrGhost`), or it is not `UnitIsConnected`, or, unless `reach` is `"any"`, it is not `UnitIsVisible`, has a `UnitPhaseReason` or `IsSpellInRange` is false. Under `"dead"`, a ghost (`UnitIsGhost`) is unreachable only if it is not `UnitIsConnected`. A secret or nil answer counts as reachable and alive: only a definite answer greys, so under `"dead"` a withheld death state does not grey an unassistable member either.

Unreachable shares are marked `disabled` in `offered`, which `Aim()` already never lights, and drawn grey: desaturated portrait, fill in the existing `GREY`, grey name. The name is added to the confirmed portrait and fill, because a dead member has no fill and an already grey portrait.

**4. Far mark, outside combat.** The ring attributes `far-party1` to `far-party4` are true for an unreachable share and nil otherwise. It covers range, and also visibility, connection and phase should the game still offer a target for them.

- **Reaching the ring.** The read in choice 3 writes it, only when it differs and not `InCombatLockdown()`.
- **Fresh.** Every opening, spell switch and roster change reads all shares, so outside combat an old mark is replaced before anything can be picked. `Check` reads them too: ten times a second, every frame while a pick is armed and on each direction press.
- **In combat.** Marks stay as last written and do not count: `AIM` honors one only if `SecureCmdOptionParse("[combat] 1")` is not true and the ring's `state-combat` is not `"combat"`.
- **Fight ends.** `PLAYER_REGEN_ENABLED` reads an open wheel afresh and writes its marks. The condition can turn false before that handler has run; `state-combat` closes this gap, as the driver updates it only afterwards. A periodic driver update between the two, if the client allows one, could at most refuse once from an old mark, with the wheel open and nothing cast.
- **Load during a fight.** The lockdown is on, so nothing is written.

**5. No range shield.** An input shield raised for a far aim was rejected: Blizzard states that "the up event is only called for the frame that blocked input in the down event" (`Blizzard_GamepadActionBars/ClassActionFlyout.lua:56–59`), and the shield would come up after the direction went down, so the release might still reach `AIM`. Where it did work, it took B, bar buttons and new presses while shown. This supersedes the planning agent's first draft.

Rejected as a backstop: switching `autoSelfCast` off while a party wheel is open. The user confirmed that the setting stays as it is.

**6. Refresh cost.** The reads of choice 4 share `Check`'s cadence; no new timer. Regions and marks are written only on a change, and health events must not undo the grey. `tests/wheel_budget.lua` holds these numbers: idle, at most 10 range reads per other member a second; armed, at most 61; no region or ring write without a change; a health event writes no more than now; a closed wheel reads nothing.

**7. Tests.** `tests/lib/secure_mock.lua` gains per-unit switches: assistable (restricted `PlayerCanAssist` and `UnitCanAssist`), connected, visible, phase, and a range answer of true, false, nil or secret; restricted `UnitIsDead`, `UnitIsGhost` and `SecureCmdOptionParse`. Its secure action also models the first assumption below: a spell other than Ritual of Summoning on a drawn unit that is out of range is recorded as refused by the game and not as a cast, on that unit or any other. `tests/party_casting.lua` replaces its own `IsSpellInRange`, which accepts only `player`.

## Risks / Trade-offs

- [In combat, a pick on a visible but too distant member closes the wheel] → Accepted by the user; press the spell again. The grey share and missing highlight warn beforehand.
- [In combat, the wheel also closes for a dead member who is not drawn or offline (resurrections) and an offline member (Ritual of Summoning)] → Follows from dropping the shield; the user's decision named only the visible, too distant case. Not yet confirmed by the user.
- [In combat, undrawn, offline and phased members are protected only if `PlayerCanAssist` is false for them, which is unverified] → If it is true, the pick goes to the game and Auto Self Cast may put it on the player, the reported problem. No backstop in this change; the mock records the hand-over.
- [Outside combat, a member leaves range after the last read] → Same outcome as in combat, for one frame.
- [A dead member who is out of range looks almost like one in range for a resurrection] → Grey name and no highlight tell them apart.
- [Until the stick has rested, the near-center rule also drops some normal next flicks, as little as 67 degrees from the refused aim: a neighbor with five shares, a share at 90 degrees with four or at 120 with three; with two presses it can depend on their order] → Accepted: a lost flick casts nothing, which is better than a cast on the player.
- [After a refusal, a deliberate flick to the opposite side, or one read near center 90 degrees or more away, is ignored until the stick has rested, usually about 0.4 seconds] → Accepted by the lead; flick again.
- [A spring-back's press might be handled before the aimed direction's release] → The aim would move before any refusal, for reachable picks too, as it does today. Not covered by this change; unverified.
- [Another addon's party wheel names a spell without its reach] → Hostile, unassistable and dead members are refused. Documented in `DEVELOPMENT.md`.

## Migration Plan

Ship `DeckCentered` and `DeckCentered_Party` together. An older core ignores the extra argument. To roll back, restore both.

## Assumptions

Not observed in the client:

| Assumption | If it is wrong |
| --- | --- |
| `CastSpellByID` on a drawn, valid unit that is only out of range gives the game's out-of-range error and casts nothing, not on the player either. In the combat case, preventing a self cast depends on this refusal alone. | In combat, a pick on a visible but too distant member can still cast on the player, which is the reported problem. Nothing in this design prevents it. |
| The reported self cast comes from a member the game finds no valid target for, whom Auto Self Cast replaces with the player (evidence: a comment in ControllerForever about a fixed-unit cast on an undrawn member, and a retail forum report about secure buttons). | The greying and refusals still stop such picks, but the reported self cast may have another cause and remain. |
| `UnitCanAssist` is false for offline, undrawn and other-phase members. | Outside combat the far mark still refuses them. In combat their pick reaches the game, which may cast on the player. |
| `IsSpellInRange` answers for party members, also in combat, without secrets. | Visible members who are only too far stay colored and pickable; the game then decides. |
| `UnitIsDead` or `UnitIsGhost` is true for a dead party member, in snippets and ordinary code. | A heal on a dead member goes to the game, which may cast on the player. |
| A feigning hunter does not read as dead to party members. | Heals on that hunter are refused and the share is grey while they feign. |
| A direction's release is handled before any press its spring-back sends. | The press moves the aim to the opposite share and the release picks it, also the player's. |
| A spring-back lands within 45 degrees of straight back. | A press further off counts as a new aim and can pick the share there. |
| A stick seen near center on two ticks in a row is at rest, also when events bring ticks closer than 0.2 seconds. | A spring-back's press could be accepted after a refusal. |
| Restricted `PlayerCanAssist` works for party units in combat. | Living members would be refused and the wheel would stay open on every pick; this shows on the first use. |
| Ritual of Summoning needs no range and fails harmlessly for a phase it cannot cross. | A phased member stays colored for the ritual and the game reports the error. |
| A resurrection or Ritual of Summoning on a member it cannot reach casts nothing and never redirects to the player. | In combat, and for a released ghost also outside it, the game may cast on someone the player did not pick. |
| For a released ghost, `UnitIsVisible` and `IsSpellInRange` may measure the ghost rather than the corpse, so they are not used for a resurrection. | A ghost with its corpse out of range stays colored; the game reports the error. |
| `IsSpellInRange` answers usefully for a dead, unreleased target with a resurrection. | A dead member in range could be greyed and, outside combat, not picked; or one out of range stays colored. |
| `IsSpellInRange` answers for the spell ID from the bar, also a lower rank. | Members who are only too far stay colored and pickable; the game then decides. |
