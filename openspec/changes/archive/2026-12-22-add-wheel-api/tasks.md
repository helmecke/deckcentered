# Tasks

## 1. Wheel renderer and public API

- [x] 1.1 Import as much compatible code as possible directly from installed ImprovedForever_Wheel `0.13.4`. Review `Ring.lua` for art, geometry, highlights, labels and page indicators. Record original files, ranges or symbols, where the code landed and why candidate blocks were changed or omitted. Verify the packaged distribution includes the full MIT notice and has no ImprovedForever runtime dependency.
- [x] 1.2 Add the core wheel API on the existing `DeckCentered` table and render an eight-slot ring with group titles and automatic overflow. Add Lua coverage for invalid requests leaving active data untouched, order preservation across groups and overflow, and nonselectable empty pages.
- [x] 1.3 Document the public wheel contract and add an independent example that calls the API without registering a Custom entry. Verify it works with and without DeckCentered and can show a wheel with two named groups, one spanning multiple pages, when DeckCentered is present.
- [x] 1.4 Match Blizzard's main gamepad radial artwork position on all shared wheels. Verify the unscaled offset, Steam Deck-sized fit, constrained display fallback and return to the native position in Lua.
- [x] 1.5 Match Blizzard's unset-slot rendering in the shared ring. Verify the background, hidden icons and labels, selection reset across pages, and the empty-page message in Lua.
- [x] 1.6 Defer the example's chat-triggered wheel request once until after the slash handler returns. Keep numeric actions and standalone help immediate; verify the host still rejects an ineligible deferred request.

## 2. Controller input and lifecycle

- [x] 2.1 Verify the chosen Forever binding, gamepad and lifecycle APIs against WowAddons `addon_guide` and the target build. Record the runtime and API source builds separately, and keep the Blizzard radial trace as a behavior reference only.
- [x] 2.2 Implement right-stick aim and return-to-center commit, shoulder paging and B cancel. Test press/release without aim, aim into an empty slot, paging while deflected, and one callback for a valid return to center after all wheel controls have been released. Test that a callback error leaves the next open usable.
- [x] 2.3 Integrate temporary input ownership with existing DeckCentered settings and Menu observation. Simulate combat entry and blocked opens, focus loss, device disconnect, and logout cleanup; verify that no canceled action is replayed. Run `tests/settings_input.lua` and `tests/menu_double_tap.lua` to check the existing paths.
- [x] 2.4 Integrate the canary's selective capture without changing settings or controller mappings. Simulate right-stick-only aim, simultaneous left-stick movement, unmatched events, preflight refusal, and cleanup.
- [x] 2.5 Confirm recenter on the next stick poll and recheck the opening device before committing. Regress neutral-before-disconnect, a late disconnect event with stale mapped state, interruption during confirmation, and one normal commit.

## 3. Custom window launcher

- [x] 3.1 Implement and document the separate public window registry. Build Custom through the public wheel API, using only opt-in windows and sorting alphabetically. Verify an empty message with no registrations, duplicate and invalid registration handling, and correct order with two registrations in reverse order.
- [x] 3.2 Add two independent addon window registration examples, reusing the wheel API example where useful. Verify feature detection, late registration, and standalone behavior with DeckCentered disabled. In Lua, verify Custom opens each registered addon's window and opening a direct API wheel does not add anything to Custom.
- [x] 3.3 Add and document the unbound WoW Custom launcher. Verify a fresh press opens Custom, a second press cancels an open wheel, and release or repeat does neither. Verify no binding defaults and no keyboard or mouse selection.
- [x] 3.4 Add and document the optional player-placed crossbar launcher. Simulate both launcher paths, one toggle per crossbar activation, ignored release and ineligible requests, and cancellation via either route. Keep the existing binding unbound by default and leave macro and slot placement to the player.

## 4. Integration verification

- [x] 4.1 Run `powershell -NoProfile -File tools/check.ps1`; inspect Lua 5.1, manifests and package checks, record installed versus isolated results, and confirm the isolated DeckCentered package has the binding, wheel assets and MIT notice without either ImprovedForever addon.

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
  wheels, while its D-pad changes pages. These sources do not establish
  native priority across input contexts.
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
  The full `tools/check.ps1` rerun on this revision exited 0.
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
