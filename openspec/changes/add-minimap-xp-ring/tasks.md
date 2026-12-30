# Tasks

## 1. Module and pictures

- [x] 1.1 Create `DeckCentered_Minimap` with its TOC (group, icon, required core, `DeckMinimapDB`), entry point and entry in `tools/packages.ps1`; verify `tools/check.ps1` accepts the package.
- [x] 1.2 Move the TGA writer out of `tools/wheel-art.lua` into a file it loads; verify `tests/wheel_art.lua` passes and the wheel's pictures are unchanged in git.
- [x] 1.3 Add `tools/ring-art.lua` for the ring and the tip's glow and list both pictures as package files; verify in a Lua test that the files match the script's output and that the band has the designed radius and width.

## 2. Ring

- [x] 2.1 Draw the track, rested stretch and fill in `Ring.lua` as a child of the minimap; verify in Lua the values for no, partial and overflowing rested experience, the start at the top, the size after the minimap changes, and that no part takes mouse input.
- [x] 2.2 Read experience and listen to the events; verify that the ring is absent at the maximum level, with experience gain off, with banked experience, a zero maximum or a secret value, and returns when experience can be earned again.
- [x] 2.3 Add the sliding fill, the tip's light and the level-up sweep; verify with a simulated clock that each ends and stops its `OnUpdate`, that login and reload do not animate, and that both orders of `PLAYER_LEVEL_UP` and `PLAYER_XP_UPDATE` give one sweep and the right final fill.
- [x] 2.4 Check the needed functions before creating anything; verify for each missing one that no ring appears and no error is raised.

## 3. The game's experience bar

- [x] 3.1 Hide and restore the experience bar, its frame, tick marks and mouse input in `GameBar.lua`; verify with mocks of both containers that every changed value returns to what it was, and that missing fields leave the bar untouched.
- [x] 3.2 Follow the game's bar changes through the two hooks; verify starting and stopping to track a reputation, with experience in either container, and that new tick marks after a resize are treated the same.
- [x] 3.3 Drive it from the ring's visibility and Edit Mode; verify the bar is back with the switch off, the minimap hidden, the maximum level reached and Edit Mode open, and hidden again afterwards.
- [x] 3.4 Defer mouse input changes on a protected bar during combat; verify the change is applied once after combat, with the latest state.

## 4. Settings and documentation

- [x] 4.1 Register the switch on its own subpage, in English and German; verify default on, account-wide storage and an immediate effect in both directions, also in combat.
- [x] 4.2 Write the module's `README.md` and add the module to the root `README.md` and `ARCHITECTURE.md`, including the ControllerForever conflict and what is changed on the game's bar; verify each statement against the spec's scenarios.

## 5. Integration verification

- [x] 5.1 Add the relied-on minimap, status bar, tracking bar and Edit Mode names to `tools/forever-source.ps1`; verify it exits 0 against the installed build.
- [x] 5.2 Run the module with DeckCentered in one Lua test, from login through gained experience, a level up, a tracked reputation and the switch; verify ring and bar are never both shown or both missing below the maximum level outside Edit Mode.
- [x] 5.3 Run `powershell -NoProfile -File tools/check.ps1`; verify exit 0.
