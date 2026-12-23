# Tasks

Read the [client trial](design.md#client-trial) results before starting.

## 1. Shared wheel data and disabled entries

- [x] 1.1 Extract page building and validation so each caller states which entry kinds it accepts; verify the existing `tests/controller_wheel.lua` passes unchanged and `OpenWheel` still rejects spell, item, macro and unit entries.
- [x] 1.2 Add `disabled` to wheel entries and `RegisterWindow`, draw it greyed out, and document it in `DEVELOPMENT.md`; verify in Lua that a disabled entry keeps its slot, never activates, leaves the wheel open and resets when its slot is reused on another page.
- [x] 1.3 Split the combat check from the "another UI owns input" check in `InputState.lua`; verify the settings window, Menu double tap and ordinary wheels still refuse combat in their existing tests.

## 2. Secure ring and registration

- [x] 2.1 Extend the test mocks with secure buttons, attributes, wrapped snippets and combat lockdown, so insecure protected calls fail in combat; verify with a test that deliberately makes such a call.
- [x] 2.2 Add `SecureWheel.lua` with the protected ring, launcher buttons, paging, close and key cleanup, adapting `Ring.lua` with its source ranges recorded in `DEVELOPMENT.md`; verify open, page, B and launcher cancel in and out of combat, and that held shoulders are taken only after release.
- [x] 2.3 Add `RegisterWheel` and `UpdateWheel`; verify invalid and duplicate requests change nothing, and that two updates in combat apply only the second when it ends.
- [x] 2.4 Document registration, launchers, key bindings and crossbar macros in `DEVELOPMENT.md`; verify the documented snippet runs in a Lua test.

## 3. Picking entries

- [x] 3.1 Save, switch and restore `GamePadStickAxisButtons`; verify normal close, refused change, refused restore retried after combat, and recovery at login.
- [x] 3.2 Implement aim and release with one button per stick direction and the opposite-slot protection; verify one pick per release, including the diagonal and rolling sequences the trial missed, no pick without aim, none on empty or disabled slots, and correct results for a flick that springs past center.
- [x] 3.3 Run spell, item and macro entries from the commit click; verify the exact secure attributes, one action per pick, and no attributes left over from the previous pick.
- [x] 3.4 Run callbacks after the one-poll confirmation; verify an error leaves the wheel usable and a disconnect before confirmation discards the pick.
- [x] 3.5 Add player and party entries with live names; verify target, cast on member, replaced member and empty position, including that an empty position never affects another unit.

## 4. Lifecycle in combat

- [x] 4.1 Keep combat-safe wheels open at combat start while ordinary wheels close; verify page and aim survive and the aimed entry activates once.
- [x] 4.2 Capture the camera stick on the secure path; verify the existing mouse, walking and camera cases pass there with no setting changed besides the stick setting.
- [x] 4.3 Close the ring on Menu during combat; verify the first press only closes it and clears every binding, the binding also appears when a fight starts with the ring open, and Menu is untouched outside combat.
- [x] 4.4 Handle other UI taking focus and disconnects; verify the ring hides outside combat, and that in combat it turns invisible, cannot pick and does not reappear, with the stick setting off while it holds controls and the player's value restored when it closes.
- [x] 4.5 Replace the open wheel when another opens; verify every combination of ordinary wheel, registered wheel and Custom, no pick from the cancelled wheel, and that an ineligible request leaves the open wheel alone.

## 5. Custom and examples

- [x] 5.1 Move Custom to the secure path with its existing button name and binding; verify the existing Custom tests pass, assigned keys are rerouted after a binding change, and it opens in combat with every window.
- [x] 5.2 Add `SetWindowDisabled`; verify changes apply at once outside combat and after the fight otherwise.
- [x] 5.3 Add a registered combat wheel with callback, spell, item, macro, party and disabled entries to `DeckWheelExample`, including its binding file in `tools/packages.ps1`; verify it loads with and without DeckCentered.
- [x] 5.4 Update `README.md`, `ARCHITECTURE.md` and the source lineage in `DEVELOPMENT.md`; verify no text still says that wheels never open in combat or that DeckCentered never changes a game setting.

## 6. Integration verification

- [x] 6.1 Add the relied-on secure templates and restricted methods to `tools/forever-source.ps1`; verify it exits 0 against the installed build.
- [x] 6.2 Run `powershell -NoProfile -File tools/check.ps1`; verify exit 0 and that the isolated packages contain the new files and MIT notice without either ImprovedForever addon.
- [x] 6.3 Open every wheel where Blizzard's radial is now; verify in Lua the default, a moved and a differently scaled radial, unavailable coordinates, the inward shift on both sides and opening in combat.
