# Design

## Context

See [proposal.md](proposal.md) for motivation and the [spec delta](specs/controller-wheel/spec.md) for behavior.

`Wheel.lua` is ordinary addon code: it polls the right stick, takes B and the shoulders through `BindingOwner.lua`, and calls Lua callbacks. In combat, WoW refuses override bindings from such code and never lets it cast, use items or target. Protected actions need a secure button clicked by a real key event, configured from attributes written before the fight.

Evidence, all static and none of it a DeckCentered runtime result:

- Client source: Forever `1.60.1 (71619)`, revision `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`. Restricted snippets can read the pad (`RestrictedEnvironment.lua:180`), set click bindings (`RestrictedFrames.lua:548`) and enable stick capture (`RestrictedFrames.lua:643`). In combat, snippets can only act on protected frames (`GetPossiblyForbiddenHandleFrame`).
- `SecureTemplates.lua` supports `spell`, `item`, `macro` and `target`, and acts on key release when `useOnKeyDown` is false.
- ImprovedForever_Wheel `0.13.4` (MIT) `Ring.lua` runs this model: secure openers, stick directions as clicks, "Use on release", paging and binding cleanup.
- ControllerForever also commits on stick release. Its license prohibits copying, so it is evidence only.

## Goals / Non-Goals

**Goals**

- One secure input path for registered wheels and Custom, in and out of combat, so behavior does not change when a fight starts.
- Share the renderer and validation with `OpenWheel`, whose behavior stays as it is.

**Non-Goals**

- Changing wheel contents or disabled states during a fight.
- Secure action types on `OpenWheel`, or units beyond the player and their party.
- A built-in party wheel, a wheel editor, cooldown or health display, or picking up spells from bars.

## Decisions

### Confirmed by the user

| Topic | Decision | Reason, conditions and what it supersedes |
| --- | --- | --- |
| Goal | Wheels work in combat. | Supersedes `add-wheel-api`'s "opens are blocked in combat and entering combat cancels a visible wheel" for combat-safe wheels and Custom. |
| Pick actions | Cast spells, use items, run macros, and target or cast on party members. | Supersedes `add-wheel-api`'s exclusion of spell, item and macro actions. Ordinary callbacks stay supported. |
| Source of wheels | Addons supply them. | The user chose this over a built-in party wheel and over a player-facing editor. The example addon demonstrates the feature. |
| Ordinary wheels | The addon decides per wheel. Unmarked wheels stay blocked in combat. | First answered as "per wheel or window", with Custom showing only marked windows. The next two rows replace the window part. |
| Disabled entries | Addons can mark items as disabled: greyed out, slot kept, not selectable. The addon handles it all, with no automatic greying or hiding. | Supersedes `add-wheel-api`'s "Disabled entries are outside this API". Also drops the idea that Custom filters unmarked windows. |
| Custom in combat | Opens with every registered window. | Accepted cost: a window that cannot open in combat may show an error. An addon can disable its window. |
| Pick gesture | Release the stick, as today, using a temporary change to `GamePadStickAxisButtons`. | Keeps one gesture for all wheels. Chosen over a confirm button and over offering both. Narrowly supersedes `add-wheel-api`'s rule against changing settings: this setting only, only while such a wheel is open, then restored. |
| Fight starts while open | Combat-safe wheels and Custom stay open and keep the aim. | Accepted cost: camera and buttons stay with the wheel until a pick or cancel. |
| Scope summary | Confirmed, including registration before the fight, `OpenWheel` refused in combat, contents fixed until it ends, and the existing Custom key and macro kept working. | The first three follow from WoW's combat rules. |

### Implementation choices

- **Registration API.** Add `DeckCentered:RegisterWheel(spec)` and `DeckCentered:UpdateWheel(spec)`, taking the `OpenWheel` version 1 shape plus `id`. Registering marks the wheel as combat-safe, so no separate flag is needed. An `OpenWheel` flag was rejected: contents must reach secure attributes before the fight. Both return `true` or `false, reason`; in combat they validate, queue the latest spec and return `true`.
- **Entries.** Each entry has exactly one of `activate`, `spell`, `item`, `macro` (macro text) or `unit`. `unit` is `player` or `party1` to `party4`, targets by default, and may be combined with `spell` to cast. `title` may be omitted only on unit entries, where the renderer shows the current name. `disabled = true` works on every wheel, including `OpenWheel`.
- **Windows.** `RegisterWindow` accepts `disabled`. `DeckCentered:SetWindowDisabled(id, disabled)` changes it later, queued during combat.
- **Launchers.** Each wheel gets a secure button named `DeckCenteredWheel_<id>`. An addon can declare `CLICK DeckCenteredWheel_<id>:LeftButton` in its own `Bindings.xml`, and `/click DeckCenteredWheel_<id> Macro` works from the crossbar. A snippet opens the secure ring.
- **Existing Custom launcher.** Keep the button name `DeckCenteredCustomWheelLauncher`, now secure, so macros still work. Keep the `DECKCENTERED_CUSTOM_WHEEL` binding, and route its assigned keys to the secure button with override bindings refreshed on `UPDATE_BINDINGS` outside combat. A renamed binding would silently drop the player's key.
- **Secure ring.** A new `SecureWheel.lua` owns a protected frame, page and entry attributes, and buttons for stick, paging and close. Snippets open and hide the ring, take the keys, choose the slot and set the action. A held shoulder is taken only after release so gameplay gets its key-up. The insecure side mirrors state for drawing.
- **Picking.** Adapt ImprovedForever's stick handler, including its protection against a fast flick springing past center into the opposite slot. Keep DeckCentered's rule that empty and disabled slots do not close the wheel.
- **Callbacks.** The commit click performs protected actions itself. For callbacks, an insecure post-click step waits one stick poll, rechecks the opening device, then calls through the normal error path. Protected actions cannot wait, because they must happen inside the click.
- **Units.** Snippets check `UnitExists` before acting, so an empty position does nothing instead of falling back to another target.
- **Stick setting.** Save the old value in `DeckCenteredDB` before changing it, restore it on hide, and retry on `PLAYER_REGEN_ENABLED` and at login.
- **Camera and movement.** Start from the selective capture frames in `WheelInput.xml`, which are shown and hidden rather than reconfigured. Do not adopt ImprovedForever's camera-speed setting changes; the user approved only one setting.
- **Other UI taking focus.** Outside combat, hide the ring as today. In combat, ordinary code cannot hide it, so make it invisible and show an unprotected input shield that keeps stick directions from reaching the pick button. Invisibility alone, as in ImprovedForever, could still fire a pick.
- **Shared code.** Move page building and validation behind one function that takes the allowed entry kinds. `WheelRing.lua` gains the disabled look and live unit names. `InputState.lua` separates "combat" from "another UI owns input" so each path asks the right question.

## Risks / Trade-offs

- [The game may refuse the stick setting during combat] → Without it no release is reported and nothing can be picked. Try this in the client before building. If refused, return to the user: the confirm button they declined is the known alternative.
- [Camera capture is only proven outside combat, for ordinary frames] → Try it in the same client experiment. Capturing both sticks would pause walking and break the existing movement requirement.
- [The input shield is unproven] → Include it in the experiment. If it fails, no known method meets the focus requirement in combat; ask the user before relaxing it.
- [A disconnect that looks like a stick release could fire a protected action] → Require the pad state to be readable in the snippet. The one-poll confirmation cannot apply here; the spec limits that guarantee to callback entries.
- [Moving Custom to the secure path could regress it] → Keep the existing Custom tests and run them against the new path before removing the old one.
- [Lua mocks cannot prove taint safety or real input order] → Report them as simulation only.

## Migration Plan

Ship in one release; no player action is needed. Addons adopt `RegisterWheel` through feature detection. To roll back, restore the previous package after closing any open wheel, so the stick setting has been restored.

## Assumptions

- `GamePadStickAxisButtons` can be changed in combat. Both reference addons attempt it, and ImprovedForever explicitly handles refusal.
- A short client experiment covering the first three risks happens before implementation. It is separate from this change's tasks because the project keeps in-game player tests out of OpenSpec changes.
- Method, field and button names are proposals. Showing a live name on untitled unit entries is an implementation proposal to avoid stale names after a roster change.
