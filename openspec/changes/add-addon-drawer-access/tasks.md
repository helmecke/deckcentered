# Tasks

## 1. Radial entry

- [x] 1.1 Restore `NativeWheelSettings.lua` and its test from `224a737~1` as `DeckCentered_Minimap/RadialEntry.lua` and `tests/minimap_radial_entry.lua`, with the module's own checks in place of the core's; verify the test covers the place below Clock, Questie Gamepad's place, other pages, a full page, cancel, a short flick and still-active bindings.
- [x] 1.2 Keep the entry visible and greyed out in combat; verify in Lua that a pick in combat neither closes the radial nor opens anything later, and that the entry follows combat starting and ending while the page is shown.
- [x] 1.3 Open the drawer from the entry in `Drawer.lua`, and show the entry only while the drawer button is visible; verify that one pick opens it once, that an empty drawer gives no entry, and that the radial's pages and entries are unchanged after a session.
- [x] 1.4 Add the relied-on radial, drawer and menu names to `tools/forever-source.ps1`; verify it exits 0 against the installed build.

## 2. Select in the drawer (replaced by section 6 after the trial)

- [x] 2.1 Pass the controller's select as a right click through `Menu.ModifyMenu`; verify with a mock of the menu that the original click function gets `RightButton`, the entry's data and the menu, for entries from the TOC, from `RegisterAddon` and from the library.
- [x] 2.2 Tell the mouse from the controller; verify that left and right mouse clicks arrive unchanged with the controller interface on and off, also directly before and after a controller press, and that no other menu tag is touched.

## 3. Icons

- [x] 3.1 Match icons with drawer entries in `Icons.lua`; verify in Lua the library's own entries, TOC folder names and titles, color codes, spaces and case, a self-built button with and without an entry, and that similar names do not match.
- [x] 3.2 Add missing library icons to the drawer and remove our entries again; verify that no addon is listed twice, that an icon switched off in its addon is not added, that a later entry by the library replaces ours, and that the other addons' settings tables are unchanged.
- [x] 3.3 Hide reachable icons and keep them hidden; verify icons present at login, created later, shown again by their addon and belonging to an addon loaded on demand, and that the game's buttons and unmatched buttons stay shown.
- [x] 3.4 Restore the icons; verify that each is back as its own addon wants it, including one switched off meanwhile, and that a protected button changes only after combat.
- [x] 3.5 Check the needed functions before changing anything; verify for a missing drawer, a drawer the game has switched off, a missing library and a missing `Menu.ModifyMenu` that nothing becomes unreachable and no error is raised.

## 4. Settings and documentation

- [x] 4.1 Register both switches with explanations in English and German; verify default on, account-wide storage, an effect without a reload in both directions, and that ring, access and icons do not affect each other, also when the ring cannot be drawn.
- [x] 4.2 Update the TOC notes, the module's `README.md`, the root `README.md` and `ARCHITECTURE.md`: how to open the drawer, what A does and its limits, which icons stay, the lost badges, and conflicts with other icon collectors; verify each statement against the spec's scenarios.

## 5. Integration verification

- [x] 5.1 Run the module with DeckCentered in one Lua test, from login with library, TOC and self-built icons through the radial pick, a selection in the drawer, combat and both switches; verify after every step that each addon is on the minimap or in the drawer unless its player switched it off.
- [x] 5.2 Run `powershell -NoProfile -File tools/check.ps1`; verify exit 0.

## 6. A list of our own in place of the game's drawer

- [x] 6.1 Add `DeckCentered/List.lua` with `DeckCentered:OpenList(spec)`, adapting `SettingsInput.lua` and its test from `224a737~1`; verify in Lua moving, both ends, scrolling, A, B, a mouse click, a key held while opening, a key owned by another override, and that bindings are cleared only after the used key is released.
- [x] 6.2 Close the list for combat, the radial, a wheel, native focus, a game menu, a blocking window, the controller interface going off and a disconnect, and refuse to open under each; verify each case in Lua and that no binding is left.
- [x] 6.3 Give the list the look of the game's drawer menu; verify that every atlas, texture, font, global string and sound it names exists in the installed build through `tools/forever-source.ps1`, and in Lua the row layout, the pointer, the hints and the clamping.
- [x] 6.4 Build the list from the drawer's entries in `Drawer.lua` and open it from the radial entry; verify the order against the game's sort, a left click on the icon for entries with a library icon and on the entry for those from the TOC and from `RegisterAddon` without one, tooltips, an entry whose function raises an error, and that `registeredAddons` is unchanged.
- [x] 6.5 Remove `OpenMenu`, `Menu.ModifyMenu`, the mouse watch and `tests/minimap_drawer_select.lua`; verify with a search that the module and the list neither open a game menu nor touch `SmartNavigation` or write to `FrameControlsManager`.
- [x] 6.6 Update the switch's label and explanation in both languages, `DEVELOPMENT.md` for the list, the module's `README.md`, the root `README.md` and `ARCHITECTURE.md`, including its outdated `compartmentData` criterion; verify each statement against the spec's scenarios.
- [ ] 6.7 Extend the session test: login, radial pick, moving, opening an addon, B, combat and both switches, with every addon on the minimap or in the list after each step, and a self-built button that loses its drawer entry coming back; then run `powershell -NoProfile -File tools/check.ps1` and verify exit 0.
