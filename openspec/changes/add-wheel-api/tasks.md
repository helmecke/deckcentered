# Tasks

## 1. Wheel renderer and public API

- [x] 1.1 Import as much compatible code as possible directly from installed ImprovedForever_Wheel `0.13.4`. Review `Ring.lua` for art, geometry, highlights, labels and page indicators. Record original files, ranges or symbols, where the code landed and why candidate blocks were changed or omitted. Verify the packaged distribution includes the full MIT notice and has no ImprovedForever runtime dependency.
- [x] 1.2 Add the core wheel API on the existing `DeckCentered` table and render an eight-slot ring with group titles and automatic overflow. Add Lua coverage for invalid requests leaving active data untouched, order preservation across groups and overflow, and nonselectable empty pages.
- [x] 1.3 Document the public wheel contract and add an independent example that calls the API without registering a Custom entry. Verify it works with and without DeckCentered and can show a wheel with two named groups, one spanning multiple pages, when DeckCentered is present.
- [x] 1.4 Match Blizzard's main gamepad radial artwork position on all shared wheels. Verify the unscaled offset, Steam Deck-sized fit, constrained display fallback and return to the native position in Lua.
- [x] 1.5 Match Blizzard's unset-slot rendering in the shared ring. Verify the background, hidden icons and labels, selection reset across pages, and the empty-page message in Lua.
- [x] 1.6 Defer the example's chat-triggered wheel request once until after the slash handler returns. Keep numeric actions and standalone help immediate; verify the host still rejects an ineligible deferred request.

## 2. Controller input and lifecycle

- [x] 2.1 Verify the chosen Forever binding, gamepad and lifecycle APIs against WowAddons `addon_guide` and the target build before in-game testing. Record the runtime and API source builds separately, and keep the Blizzard radial trace as a behavior reference only.
- [x] 2.2 Implement right-stick aim and return-to-center commit, shoulder paging and B cancel. Test press/release without aim, aim into an empty slot, paging while deflected, and one callback for a valid return to center after all wheel controls have been released. Test that a callback error leaves the next open usable.
- [x] 2.3 Integrate temporary input ownership with existing DeckCentered settings and Menu observation. Test combat entry and blocked opens, focus loss and device disconnect, and verify that no canceled action is replayed. Run `tests/settings_input.lua` and `tests/menu_double_tap.lua` to check the existing paths.
- [x] 2.4 Integrate the canary's selective capture without changing settings or controller mappings. Simulate right-stick-only aim, simultaneous left-stick movement, unmatched events, preflight refusal, and cleanup. Production client acceptance remains in 4.2 and 4.3.
- [x] 2.5 Confirm recenter on the next stick poll and recheck the opening device before committing. Regress neutral-before-disconnect, a late disconnect event with stale mapped state, interruption during confirmation, and one normal commit.

## 3. Custom window launcher

- [x] 3.1 Implement and document the separate public window registry. Build Custom through the public wheel API, using only opt-in windows and sorting alphabetically. Verify an empty message with no registrations, duplicate and invalid registration handling, and correct order with two registrations in reverse order.
- [x] 3.2 Add two independent addon window registration examples, reusing the wheel API example where useful. Verify feature detection, late registration, and standalone behavior with DeckCentered disabled. With both registered, use Custom to open each addon's own window without setup; opening a direct API wheel must not add anything to Custom.
- [x] 3.3 Add and document the unbound WoW Custom launcher. Verify a fresh press opens Custom, a second press cancels an open wheel, and release or repeat does neither. Verify no binding defaults and no keyboard or mouse selection.
- [x] 3.4 Add and document the optional player-placed crossbar launcher. Simulate both launcher paths, one toggle per crossbar activation, ignored release and ineligible requests, and cancellation via either route. Keep the existing binding unbound by default and leave macro and slot placement to the player.

## 4. Integration verification

- [x] 4.1 Run `powershell -NoProfile -File tools/check.ps1`; inspect Lua 5.1, manifests and package checks, record installed versus isolated results, and confirm the isolated DeckCentered package has the binding, wheel assets and MIT notice without either ImprovedForever addon.
- [ ] 4.2 On WoW Forever `1.60.1 (71542)` with a controller and ImprovedForever absent or disabled, verify Custom from both a keyboard and controller assignment and the direct addon wheel. Check empty Custom and two sorted opt-in windows, page and group prompts, right-stick aim and return-to-center (once only), launcher release alone, both cancel paths, and Steam Deck readability. Check that mouse movement leaves the wheel open and the left stick still moves the character. Verify the new binding starts unbound on a profile without an assignment.
- [ ] 4.3 In the same client, verify blocked opens during combat, cancel on combat entry, and cleanup when native UI or DeckCentered settings takes focus or the gamepad disconnects. Verify gameplay controls resume, registered windows return after reload, and existing single-Menu and eligible Menu double-tap handling still work. Save fresh WowAddons error captures after testing and report player observations separately from Lua errors, taint or blocked actions. The player waived the live open-wheel `/reload` case only; the reload cleanup requirement and simulation still apply.
- [ ] 4.4 On Forever 1.60.1 (71542), place the documented Custom macro in the desired native crossbar slot. Verify the assigned keyboard still opens, the slot opens once, releasing its control neither closes nor commits, a fresh activation cancels, and combat and native UI focus block openings. Observe a fresh witness capture for this route.

### Player evidence

- The player's comparison screenshots on Forever 71542 show Blizzard's and
  DeckCentered's artwork centers aligned in the shown viewport. They also
  show plain dark unset slices in Blizzard's wheel versus grey fill and a
  grey icon and label for the disabled Legacy entry. The pre-fix DeckCentered
  wheel used ImprovedForever's disabled fill for unset slots.
- On the staged 71542 build before the crossbar addition, the player confirmed the keyboard binding opened Custom. The D-pad right test animated the native action-bar slot without opening Custom; this prompted approval of the optional crossbar launcher. This does not complete the broader controller, combat, focus, or error-capture checks.
- On the staged 71542 build with the crossbar addition, the player confirmed
  that both the keyboard binding and the D-pad Right macro opened Custom.
  B and a second D-pad Right press each closed the wheel. Combat prevented
  opening the wheel and closed it on combat entry. The player corrected the
  movement observations: mouse movement closed the wheel, and the left stick
  did not move the character while the wheel was open.
- The standalone canary on Forever 71542 let the player walk while aiming
  and kept the camera visibly still. `observe`: Left=1036, Right=772,
  Movement=1036, Camera passed=772, caught=0, ordered pairs=735, peak=1.12.
  `aim`: Left=1061, Right=872, Movement=1061, Camera passed=6, caught=866,
  ordered pairs=843, peak=1.14. The six passing events were not classified;
  this is evidence of no visible drift in that trial, not of zero leakage
  or integrated DeckCentered behavior.
- On the staged production build, the player confirmed that mouse movement
  leaves the wheel open, the character can walk while aiming without visible
  camera motion, and returning the stick to center opens the selected window
  once. The player also confirmed the corrected unset-slot appearance. This
  does not verify icon, label, or highlight cleanup during live paging.
- The player reported that bare `/deckwheel` from chat was rejected as
  unavailable while another UI had input or in combat; numeric actions
  worked. The player also reported that LB/RB still went to the game, without
  identifying the wheel or page count for that earlier shoulder test.
- After `/reload` with `24885b6` staged, the player confirmed that bare
  `/deckwheel` opened from chat and physical RB → RB → LB moved through
  `Numbered choices 1/2` → `Numbered choices 2/2` → `Greeting` →
  `Numbered choices 2/2`. This verifies the example's open, overflow and
  group paging on that setup. The report did not cover simultaneous
  gameplay actions, stale artwork, or shoulder restoration.
- The player reported that the Game Menu interruption and crossbar retests
  “work” and then reported “reloaded.” The reports do not identify which
  crossbar subcases were exercised or whether a wheel was open at reload.
  They give no visible outcome for controller disconnect, Menu single- or
  double-tap handling, or wheel cleanup and recovery across reload.
- The player subsequently reported that disconnecting while aimed activates
  the highlighted selection on the pre-fix build, and that the Menu checks
  work. The reported reload and fresh witness capture establish a session
  save; they do not establish wheel cleanup or recovery across reload.
- On 2026-12-22, the player replied “works; reloaded” to the two-step
  `8bf72b0` retest. Disconnecting while still aimed closed Custom without
  opening the highlighted window or replaying the action on reconnect.
  Reopening Custom and intentionally returning the stick to center opened
  the window exactly once. The subsequent reload was to save the capture;
  it did not test reloading with the wheel still open.
- On the same staged build, the player confirmed that combat entry while
  aimed closes the wheel without activating or replaying the selection and
  that DeckCentered settings taking focus dismisses the wheel without
  activation. The player waived testing `/reload` while the wheel is open
  because opening chat closes it before the command can run. This waiver
  applies only to live verification.
- The disconnect retest after loading the staged build exercised a registered
  window in Custom, confirming at least that registration after reload. The
  previous walking-and-aiming result confirmed camera suppression while
  Custom was open; it did not test normal camera movement after dismissal or
  reload, or confirm that both expected window registrations returned.

### Remaining in-game verification

- **4.2:** Check the unbound default on a fresh binding profile and a direct
  WoW controller binding on a control the native crossbar doesn't consume.
  Verify the integration with ImprovedForever absent or disabled; the most
  recently written character addon list marks both ImprovedForever addons
  enabled. Verify empty Custom, two sorted opt-in windows and each callback,
  and selection on the direct addon wheel. Check aim-only camera behavior,
  launcher release without a commit and cancellation while aimed via B
  and the launcher. During paging, check for gameplay actions and stale
  icons, labels and highlights. Check native shoulder behavior on a one-page
  Custom wheel and after closing the example, alignment across viewport
  changes, and Steam Deck readability.
- **4.3:** Verify normal movement and right-stick camera control with the
  wheel closed after an interruption and after a normal reload. Confirm
  that both expected windows are registered after that reload; combine this
  with the sorted-windows check in 4.2. Save a witness capture associated
  with the combat and settings-focus cases. The Menu checks, Game Menu
  interruption, disconnect/reconnect, combat and settings-focus visible
  outcomes are already reported; the live open-wheel reload case is waived.
- **4.4:** Confirm exactly one open on the physical press, no close or commit
  on release, mixed-launcher cancellation, and macro-specific blocking
  during combat, native UI focus, or when no usable controller is available.
  Save a fresh witness capture tied to these crossbar checks.
- Record device, resolution, scale, locale, preset and launcher assignments
  with the runtime observations. Report witness findings separately.

### Witness readiness

- The installed WowAddons witness reported `ready` with the game open.
  Queries for `DeckCentered` and `DeckWheelExample` returned no entries
  from the same saved snapshot, about 11 hours 36 minutes old at inspection.
  That snapshot does not establish error, taint, or blocked-action coverage
  for the confirmed example retest or the remaining checks.
- After the reported reload, queries for DeckCentered, DeckWheelExample,
  DeckClock, DeckNotes and DeckStatus still returned no entries from the
  snapshot saved at 09:15:20 local time on 2026-12-21 (about 11 hours
  40 minutes old at inspection). No newer witness save was present.
  The most recently written character addon list marked `!WowAddons`
  disabled; another character's list marked it enabled. The installed
  witness can report Lua errors, warnings, and blocked or forbidden actions
  it captures; these stale queries do not cover the latest run or establish
  that it was free of taint.
- After the player enabled `!WowAddons` and reported another reload on
  2026-12-21, the most recently written character addon list marked the
  witness enabled. A fresh snapshot replaced the 09:15:20 local save at
  21:04:42 local time (29–31 seconds old when queried). It returned no
  recorded Lua errors, warnings, or blocked/forbidden actions for
  DeckCentered, DeckWheelExample, DeckClock, DeckNotes or DeckStatus.
  The snapshot does not establish that the earlier retests ran with
  the witness enabled, prove absence of taint, or verify visible behavior.
- The save reload after the `8bf72b0` retest produced a new snapshot at
  06:33:33 local on 2026-12-22, replacing the 21:04:42 snapshot from the
  previous evening. It was 37–40 seconds old when queried. The witness was
  enabled in the latest saved character profile and reported no recorded Lua
  errors, warnings, or blocked/forbidden actions for DeckCentered,
  DeckWheelExample, DeckClock, DeckNotes or DeckStatus. This is coverage for
  the reported retest session; the player report supplies the visible
  outcomes. It does not rule out taint or cover earlier crossbar tests.
- At 06:48:51 local on 2026-12-22, the witness still returned the 06:33:33
  disconnect/recenter snapshot. There was no later save tied to the
  reported combat-entry and DeckCentered settings-focus cases, so those
  cases have player observations only and no confirmed witness coverage.

### Checkout evidence

- The disconnect regression fails against the old renderer on the first
  neutral sample while the device is still valid. It also checks loss of the
  opening ID before a late event, changed camera mapping, cancellation and
  paging during the confirmation window, and exactly one normal recenter
  callback. The simulation verifies handling of these orderings, not the
  actual timing on the player's controller. `tools/check.ps1` exited 0;
  the isolated package check and dry run passed, and all 15 live files
  matched the verified package after staging.
- Forever 71542 `ChatFrameEditBox.lua:269–274` invokes the slash callback
  with the chat edit box before `ClearChat()`. The example queues one call
  for chat dispatch and lets the host check eligibility at that point. The
  Lua regression checks focus release, refusal if focus persists, and
  immediate direct actions. `ClearChat()` can retain focus in some chat
  modes; the one-shot call does not clear or wait indefinitely for focus.
  The example passed isolated WowAddons checks and dry runs with and without
  DeckCentered; both installed example files matched the verified package.
- `Wheel.lua` installs shoulder overrides only for multiple pages, excludes
  the Custom launcher assignments and waits for held keys to be released.
  `Blizzard_Gamepad/Bindings.xml:14–26` defines crossbar and targeting
  modifiers in `GamepadModeInGameCore`; `Core.lua:48–57` activates or
  deactivates that context with the input preset. Blizzard's own radial
  uses a binding group (`GamepadRadial.lua:494–502`); its function bindings
  default to down clicks and install priority overrides on `UIParent`
  (`BindingSetFactory.lua:53–70`, `InputFunctionBinding.lua:45–50`).
  DeckCentered installs its overrides on its own cleanup owner.
  The installed ImprovedForever
  ring (`Ring.lua:209–235,593–622,643–680`) uses priority temporary bindings
  for unmodified and modified chords after release; its shoulders switch
  wheels, while its D-pad changes pages. These sources identify different
  routes; the later player retest confirms DeckCentered received the paging
  inputs on that setup, without establishing native priority in other contexts.
- The unset-slot regression rejects the previous renderer's disabled
  texture. It verifies icon visibility and label/highlight reset on
  transitions between full, partial and empty pages. The isolated package
  check and dry run passed, and all 15 live files matched the verified build.
- The positioning regression verifies the same native offset for Custom
  and the direct example, including 1280 × 800 and a 1228.8 × 768 `UIParent`
  viewport. It checks inward clamping after resize and restores the exact
  offset when the viewport fits again. The isolated package check and dry
  run passed, and all 15 live package files matched the verified build.
- The selective capture regression simulates right-only aim, left-only
  movement, concurrent events, missing pairs, unexpected events, focus
  loss and frame cleanup. The simulation tests our event handling, not
  the WoW client's propagation behavior. The revised isolated DeckCentered
  package passed `wowaddons check --json` and `wowaddons try DeckCentered
  --json` before all 15 package files were verified in the live staging folder.
- The mouse-activity change removes cancellation on input activity and
  interface-style changes and keeps sampling the opening controller. The
  Lua regression checks that both signals leave the wheel open, the same
  controller can still aim, and unavailable mapped input cancels rather
  than committing. The new isolated DeckCentered package passed
  `wowaddons check --json` and `wowaddons try DeckCentered --json`; all 14
  installed package files matched the verified candidate after staging.
  The full `tools/check.ps1` rerun on this revision exited 0. No fresh
  live session or witness capture was available at follow-up.
- `tools/check.ps1` exited 0 with Lua and luac 5.1.5. All Lua tests passed,
  including the simulated wheel, settings input, and Menu cases. These tests
  did not exercise actual device input, protected UI or taint.
- The configured AddOns check reported 812 unrelated findings and no project
  addon findings. The isolated check and dry runs for DeckCentered, DeckClock,
  DeckWheelExample, DeckNotes and DeckStatus passed. Separate isolated dry
  runs for the three wheel examples passed without DeckCentered.
- The isolated package included `Bindings.xml`, `IMPROVEDFOREVER-MIT.txt`,
  `WheelRing.lua`, `Wheel.lua` and `CustomWheel.lua`; both ImprovedForever
  addons were absent. `Bindings.xml` parsed and declared no default binding.
  The notice was byte-for-byte identical to the installed upstream `LICENSE`.
  The wheel references the client's stock art. The matched build and source
  citations are in [DEVELOPMENT.md](../../../DEVELOPMENT.md#wheel-api-evidence).
- The crossbar regression runs the original XML binding body, simulates the
  action-bar down and up edges, checks mixed-launcher cancellation, and checks
  combat, focus and controller eligibility. It cannot verify delivery from
  a live macro or native taint.
- The revised DeckCentered package passed isolated `wowaddons check --json`
  and `wowaddons try DeckCentered --json` before staging. All 14 staged files
  matched that verified package, including the unchanged binding file and
  upstream license notice. The full `tools/check.ps1` rerun exited 0 with
  the crossbar change; the installed scan again reported 812 unrelated
  findings and no project-addon findings.
