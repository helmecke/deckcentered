# Design

## Context

See [proposal.md](proposal.md) for motivation and the [spec delta](specs/controller-wheel/spec.md) for behavior.

`Wheel.lua` is ordinary addon code: it polls the right stick, takes B and the shoulders through `BindingOwner.lua`, and calls Lua callbacks. In combat, WoW refuses override bindings from such code and never lets it cast, use items or target. Protected actions need a secure button clicked by a real key event, configured from attributes written before the fight.

Static evidence:

- Client source: Forever `1.60.1 (71619)`, revision `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`. Restricted snippets can read the pad (`RestrictedEnvironment.lua:180`), set click bindings (`RestrictedFrames.lua:548`) and enable stick capture (`RestrictedFrames.lua:643`). In combat, snippets can only act on protected frames (`GetPossiblyForbiddenHandleFrame`).
- `SecureTemplates.lua` supports `spell`, `item`, `macro` and `target`, and acts on key release when `useOnKeyDown` is false.
- ImprovedForever_Wheel `0.13.4` (MIT) `Ring.lua` runs this model: secure openers, stick directions as clicks, "Use on release", paging and binding cleanup.
- ControllerForever also commits on stick release. Its license prohibits copying, so it is evidence only.

### Client trial

On 2026-12-23 the player ran a throwaway addon on Forever `1.60.1 (71619)`. It used a secure ring, stick directions as clicks and "target yourself" as the protected action.

- `GamePadStickAxisButtons` started at `0`. Every logged switch to `1` and back succeeded, in and out of combat, with no blocked-action event.
- Releasing the stick closed the ring and fired the pick; 10 of the 13 recorded picks were in combat. A ring opened before the fight stayed usable after it started.
- The selective capture from `WheelInput.xml` worked: the log shows walking while aiming, and the player saw a still camera.
- With Blizzard's wheel open in combat, restoring the setting stopped every pick click. An input shield also stopped them, but swallowed B as well.
- Some releases were missed. With one button shared by all four directions, the second of two held directions often sent no release and stayed marked as held. The shield frame did receive both releases, so the shared button is the likely cause.

Not covered: spells, items, macros, party targets, disconnects, reloads with a wheel open, other dialogs, and closing on Menu.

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
| One wheel at a time | Opening Blizzard's wheel or any other wheel cancels the open one. | Requested after the client trial. Replaces the plan to hide our wheel and show it again. Also changes `add-wheel-api`'s rule that the Custom launcher cancels any open wheel: from another wheel, it now opens Custom. Covers DeckCentered's wheels and Blizzard's; other addons' own wheels cannot be detected in general. |
| Menu in combat | The first press closes our wheel; the second opens Blizzard's. | Chosen over opening Blizzard's wheel at once, which would leave B and the shoulders captured until B is pressed. Accepted cost: one extra press in this case. |
| Scope summary | Confirmed, including registration before the fight, `OpenWheel` refused in combat, contents fixed until it ends, and the existing Custom key and macro kept working. | The first three follow from WoW's combat rules. |

### Lead decisions

| Topic | Decision | Reason and bounds |
| --- | --- | --- |
| Launch in combat while another UI owns input | The launch is rejected but still holds the buttons the ring takes. It is handled exactly like a wheel that loses its input mid-fight: the invisible ring holds them with the stick setting at 0, and every release path (B, the same launcher, Menu, the end of the fight, reload or login) restores the player's own value. | Snippets cannot see a dialog, menu or native focus, and ordinary code cannot unbind in combat. The rejected ring stays invisible, never picks and never becomes visible or usable when the other UI closes. Outside combat a rejected launch captures nothing. Only 0, 1 or the saved value is ever written, and the saved value is never replaced by one of ours. Taking the buttons only after the first stick movement was rejected: eligible wheels take them at once. Supersedes the earlier bound that a rejected launch leaves the setting untouched. |
| Held shoulder or Menu key | A key held when the wheel opens or a fight starts stays with gameplay until released and is taken within about 0.2 seconds of that release. A faster second press reaches gameplay. For Menu, Blizzard's wheel then opens and ours turns invisible and cannot pick. | Gameplay must get the release of a held key, and no event tells a snippet about it; the ring looks five times a second. Taking held keys at once was rejected because it can leave their action or modifier stuck. |
| Stick direction held by a hidden wheel | A shield takes the pad's buttons, including B and Menu, exactly while the wheel is invisible and its secure aim is armed. It goes up before the setting is written. Only the ring clears the aim, on its tick or by closing; no timeout, release or setting value lowers the shield. | Writing the setting can itself release a held direction, and a refused write leaves the release to come; only an armed ring picks, so no release can cast at any frame rate. An addon cannot take single buttons in combat. No refused write has been observed. |

### Implementation choices

- **Registration API.** Add `DeckCentered:RegisterWheel(spec)` and `DeckCentered:UpdateWheel(spec)`, taking the `OpenWheel` version 1 shape plus `id`. Registering marks the wheel as combat-safe, so no separate flag is needed. An `OpenWheel` flag was rejected: contents must reach secure attributes before the fight. Both return `true` or `false, reason`; in combat they validate, queue the latest spec and return `true`.
- **Entries.** Each entry has exactly one of `activate`, `spell`, `item`, `macro` (macro text) or `unit`. `unit` is `player` or `party1` to `party4`, targets by default, and may be combined with `spell` to cast. `title` may be omitted only on unit entries, where the renderer shows the current name. `disabled = true` works on every wheel, including `OpenWheel`.
- **Windows.** `RegisterWindow` accepts `disabled`. `DeckCentered:SetWindowDisabled(id, disabled)` changes it later, queued during combat.
- **Launchers.** Each wheel gets a secure button named `DeckCenteredWheel_<id>`. An addon can declare `CLICK DeckCenteredWheel_<id>:LeftButton` in its own `Bindings.xml`, and `/click DeckCenteredWheel_<id> Macro` works from the crossbar. A snippet opens the secure ring.
- **Existing Custom launcher.** Keep the button name `DeckCenteredCustomWheelLauncher`, now secure, so macros still work. Keep the `DECKCENTERED_CUSTOM_WHEEL` binding, and route its assigned keys to the secure button with override bindings refreshed on `UPDATE_BINDINGS` outside combat. A renamed binding would silently drop the player's key.
- **Secure ring.** A new `SecureWheel.lua` owns a protected frame, page and entry attributes, and buttons for stick, paging and close. Snippets open and hide the ring, take the keys, choose the slot and set the action. A held shoulder is taken only after release so gameplay gets its key-up. The insecure side mirrors state for drawing.
- **Stick buttons.** Use one secure button per stick direction, because the shared trial button missed releases. As a second check, treat any release with the stick back near center as letting go, as ImprovedForever does. Neither fix has been tried in the client.
- **Late releases.** After two ticks in a row with the stick centered (length squared below 0.04), or at once when the stick cannot be read, the ring disarms: it clears the aim and the held directions, so a release still to come picks nothing.
- **Picking.** Adapt ImprovedForever's stick handler, including its protection against a fast flick springing past center into the opposite slot. Keep DeckCentered's rule that empty and disabled slots do not close the wheel.
- **Callbacks.** The commit click performs protected actions itself. For callbacks, an insecure post-click step waits one stick poll, rechecks the opening device, then calls through the normal error path. Protected actions cannot wait, because they must happen inside the click.
- **Units.** Snippets check `UnitExists` before acting, so an empty position does nothing instead of falling back to another target.
- **Stick setting.** Save the old value in `DeckCenteredDB` before changing it, restore it on hide, and retry on `PLAYER_REGEN_ENABLED` and at login.
- **Camera and movement.** Reuse the selective capture frames in `WheelInput.xml`, which worked in the trial. Do not adopt ImprovedForever's camera-speed setting changes; the user approved only one setting.
- **Replacing a wheel.** All combat-safe wheels share one ring, so a launcher snippet can cancel and switch to another wheel in combat. Outside combat, opening an ordinary wheel closes the secure ring and the reverse.
- **Menu key.** During combat, the ring also binds the keys assigned to `OPENRADIAL`, looked up as `MenuDoubleTap.lua` does, to the secure close button. A state driver adds this when a fight starts with the ring open and removes it when the fight ends. Opening Blizzard's wheel from our own code was rejected because it could taint that wheel.
- **Other UI taking focus.** Outside combat, hide the ring. In combat, ordinary code cannot hide it, and WoW deliberately keeps snippets from seeing its transparency. Make it invisible and switch the stick setting off, which stops picks, and do not bring it back. B, a launcher press or the end of the fight then clears the remaining key captures and restores the player's value. The input shield was rejected because it also takes B from the other UI. It remains only while the invisible ring is armed, by a direction held at the loss or, after a refused write, pressed later: it takes the pad's buttons until the ring disarms, so nothing can be picked.
- **Changed mapping in combat.** The snippets get stick readings without names and read the right stick's index written before the fight. Addon code compares it with the current mapping at each launch, each frame and on a configuration change, and treats a wheel with a stale index as one that lost its input. A launch is therefore rejected the same way: it holds the buttons, invisibly, until one press or the end of the fight.
- **Wheel position.** Read the center of `GamepadRadial.Background` at each fit, because other addons may re-anchor Blizzard's radial. Reading needs no hook or write, and the drawing is unprotected, so its anchor can move in combat. A fixed offset or a setting of our own was rejected: neither follows the radial.
- **Shared code.** Move page building and validation behind one function that takes the allowed entry kinds. `WheelRing.lua` gains the disabled look and live unit names. `InputState.lua` separates "combat" from "another UI owns input" so each path asks the right question.

## Risks / Trade-offs

- [A later client build may refuse the stick setting in combat] → Nothing can then be picked, but B and the launcher still close the wheel. The confirm button the user declined is the known alternative.
- [Releases can still be missed] → Cover the recorded diagonal and rolling sequences in tests, and suggest diagonal aiming as an in-game check.
- [A dialog opening mid-fight leaves B and the shoulders captured] → One B press returns them. Menu, the common case, closes the wheel properly.
- [A launch in combat with a dialog already open takes B, the shoulders and Menu from it] → Accepted. One press of B, the launcher or Menu returns them, as does the end of the fight.
- [An invisible wheel with an armed aim takes B and Menu until the aim is cleared, normally within about 0.4 seconds of the stick centering and longer in a stutter] → Accepted. Releasing the stick frees them.
- [A shoulder or Menu press within about 0.2 seconds of releasing a held one reaches gameplay] → Accepted. A later press works; after a fast Menu press Blizzard's wheel is open and ours cannot pick.
- [A disconnect that looks like a stick release could fire a protected action] → Require the pad state to be readable in the snippet. The one-poll confirmation cannot apply here; the spec limits that guarantee to callback entries.
- [A stick release handled before the game reports a changed controller mapping can still pick the aimed entry] → Accepted by the lead; the final review rated it major. It needs a mapping change during a fight at the moment of release, and it picks the entry the player had aimed at on a visible wheel. Snippets get no stick names, so protected entries cannot check for it. The client's real event order is unknown.
- [Moving Custom to the secure path could regress it] → Keep the existing Custom tests and run them against the new path before removing the old one.
- [Lua mocks cannot prove taint safety or real input order] → Report them as simulation only.

## Migration Plan

Ship in one release; no player action is needed. Addons adopt `RegisterWheel` through feature detection. To roll back, restore the previous package after closing any open wheel, so the stick setting has been restored.

## Assumptions

- The trial's result for its one protected action carries over to spells, items, macros and party units, which use the same secure button type.
- Method, field and button names are proposals. Showing a live name on untitled unit entries is an implementation proposal to avoid stale names after a roster change.
