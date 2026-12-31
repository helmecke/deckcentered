# Tasks

## 1. Marker

- [x] 1.1 Create `DeckCentered_FiveSecondRule` with its TOC (group, icon, required core, `DeckFiveSecondRuleDB`), entry point and entry in `tools/packages.ps1`; verify `tools/check.ps1` accepts the package.
- [x] 1.2 Draw the marker on an overlay of the mana bar and run it for five seconds; verify in a Lua test with a simulated clock its start, middle and end, the right to left direction, the atlas and its size within the bar, that it takes no mouse input and that no `OnUpdate` is set.
- [x] 1.3 Start it from completed casts; verify that a mana cost starts and restarts it, that a free cast, a cost of another power type, an interrupted cast and another unit's cast do not, and that a secret mana cost starts it while a secret spell or cost type raises no error.
- [x] 1.4 Show it only on the player's mana; verify that the shift's own mana cost starts the time unseen, that leaving cat form three seconds after it shows two fifths left, that leaving it after five shows nothing, and a vehicle shows nothing.
- [x] 1.5 Check the needed functions before creating anything; verify for each missing one that no marker appears and no error is raised.

## 2. Settings and documentation

- [x] 2.1 Register the switch on its own subpage, in English and German; verify default on, account-wide storage and an immediate effect in both directions, also in combat and while the marker moves.
- [x] 2.2 Write the module's `README.md` and add the module to the root `README.md` and `ARCHITECTURE.md`, including that it needs the game's own player frame; verify each statement against the spec's scenarios.

## 3. Integration verification

- [x] 3.1 Add the relied-on mana bar, cast, power cost, duration and status bar names and the atlas to `tools/forever-source.ps1`; verify it exits 0 against the installed build.
- [x] 3.2 Run the module with DeckCentered's real settings registry in one Lua test, from login through a cast, a restart, a form change and the switch; verify the marker matches the spec at each step and the game's mana bar is unchanged.
- [x] 3.3 Run `powershell -NoProfile -File tools/check.ps1`; verify exit 0.
