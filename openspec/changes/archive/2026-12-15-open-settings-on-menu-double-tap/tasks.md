# Tasks

## 1. Observe Menu without taking its binding

- [x] 1.1 Verify the Forever 16001 input, mapping and radial observation calls against the client API and UI source. Record how to distinguish a pre-existing menu from one opened by the first press in `design.md`, including the fallback if observation fails.
- [x] 1.2 Implement a two-press recognizer with a release between presses. Add `tests/menu_double_tap.lua` cases for single press, held repeat, exactly 350 ms, over 350 ms and consuming a pair only once. Run the test with Lua 5.1.
- [x] 1.3 Cancel incomplete pairs and pending handoffs on combat, dialogs, Edit Mode, unrelated focus, opt-out, device changes or opening settings. Test interruptions before and after the second press, including a blocker that clears before the next frame.

## 2. Make General usable without extensions

- [x] 2.1 Store the default-on account preference in `DeckCenteredDB` and add a localized General toggle using the existing row controls. Update `tests/settings_sync.lua` to check missing values, preserved false, unrelated preferences, mouse activation and re-enabling via `/dc`.
- [x] 2.2 Replace the multi-tab input gate with action-based availability. Run `tests/settings_input.lua` with new checks for confirmation and close on General alone, no shoulder overrides or tab hints there, and both appearing after late registration.
- [x] 2.3 Update `README.md` to replace the mouse-only General description. Check the switch label against the rendered UI and document account scope and the two fallback launchers.

## 3. Connect the gesture to the existing window

- [x] 3.1 Start observation after preferences initialize, before the first `/dc` invocation. Wire the verified handoff to `OpenWindow` and update TOC order if needed. Test a cold first open and confirm a second gesture preserves the current tab and row.
- [x] 3.2 Extend the gesture tests to simulate an expected radial transition, existing menu, retained native focus and a stale next-frame callback. Verify only the valid transition opens settings, without changing Menu bindings or calling native focus mutators.
- [x] 3.3 Document single versus double press, cancellation and DeckKit's manual opt-out under `/deckkit` → Controls → Menu. Verify the instructions match ADRs 0004 and 0005 and that the implementation never changes DeckKit preferences.

## 4. Verify the integrated change

- [x] 4.1 Run Lua 5.1 syntax checks and each `tests/*.lua` separately. Install the complete updated addon and separate DeckClock example. Run `wowaddons check --json` and `wowaddons try` with `--json` for each addon; record the scope and investigate findings.
- [x] 4.2 In Forever, test single press, hold, double tap, interruptions, already-open behavior, opt-out across reload and characters, and both fallback launchers. Confirm controller use with General alone and with DeckClock, including return to gameplay.
- [x] 4.3 After using the gesture, close settings, switch interaction targets and loot. Reload and verify a fresh `wowaddons errors DeckCentered --json` capture. Record the observed results separately from simulations and update the implementation status in `ARCHITECTURE.md` only after acceptance.

## Verification log

- Automated: Lua 5.1.5 syntax checks, all four test scripts in separate processes,
  `lua.exe tests/settings_sync.lua cold` and strict OpenSpec validation passed.
- Installed: verified manifest, referenced files and README byte-for-byte for
  DeckCentered and the separate DeckClock. Both `wowaddons try` simulations
  returned no errors. An isolated `wowaddons check` of those packages passed.
- Full AddOns check: 644 findings, none for DeckCentered or DeckClock.
  Examples include Questie manifest versions and deprecated ChatDeck APIs.
- Forever, 2026-12-15 (player report): single press, hold and double tap worked.
  General worked with and without DeckClock. Disabling the gesture persisted
  across `/reload`. After re-enabling, opening and closing settings, switching
  interaction targets and looting worked. The final reload looked good.
- Error witness after that reload: `wowaddons errors DeckCentered --json`
  returned no errors, `watch: ready`, `game_open: true`, `saved_seconds_ago: 1`.
- Forever (player report): an interrupted gesture left settings closed. A second
  gesture while settings were open preserved the selected tab and row. Opt-out
  persisted on another character. Both `/dc` and the AddOns launcher worked
  with the gesture disabled.
