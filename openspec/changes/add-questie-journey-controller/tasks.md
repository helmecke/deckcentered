# Tasks

## 1. Window input in the core

- [x] 1.1 Move the button hints of `DeckCentered/List.lua` into a shared footer that takes any prompts; verify that `tests/controller_list.lua` passes unchanged.
- [x] 1.2 Add `DeckCentered/WindowInput.lua`: a session with keys, press handlers, prompts and release, on top of `BindingOwner` and `InputState`; verify in a Lua test a key held while opening, a used key given back only once let go, a key owned by another override, and taking the keys again once they are free.
- [x] 1.3 Give way to combat, the radial, a wheel, the list, native focus, a game menu, a blocking window, the controller interface going off and a disconnect; verify each case in the test and that no binding is left.
- [x] 1.4 Add held D-pad repeat and right stick scrolling with a still camera; verify start, repeat and stop of both, and that the stick capture ends with the session.
- [x] 1.5 Describe the session in `DEVELOPMENT.md` and `ARCHITECTURE.md` as for DeckCentered modules only; verify every statement against the test.

## 2. Package

- [x] 2.1 Add `DeckCentered_Questie` with TOC, switch, settings text in English and German, and an entry in `tools/packages.ps1`; verify default on, account-wide storage, an effect without a reload in both directions, and that nothing happens without Questie.
- [x] 2.2 Build a test model of the My Journey window with side tabs, zone tabs, a reused-row list, details, History, note window and question, following the facts in `design.md` and copying no Questie code; verify that it reproduces the reset of hover on an update and the filter's guarded generator.
- [x] 2.3 Check for the needed parts on first opening; verify for each missing part that no button is taken and no error is raised.

## 3. Move, highlight and select

- [x] 3.1 Collect the visible controls into regions and move between them; verify that every clickable control of the model is reached, that divider, grip, drag bar and the tabs outside the window are not, and that a vanished control gives way to another.
- [x] 3.2 Move through the list beyond the visible rows; verify that each of 100 rows is reached in order in both directions and that the highlighted row is always visible.
- [x] 3.3 Highlight through the control's own hover; verify one hovered control at a time, the selected row's look, the hover after a refresh, a mouse movement in between, and the tooltip hidden after A.
- [x] 3.4 Activate with A; verify quests, headers, rows that open another page, links, footer buttons and tab closing, and that moving alone changes neither details nor Questie's Back.

## 4. Buttons

- [x] 4.1 Add B and Y; verify details to list to closed, closing from every other region, and Y with and without something to go back to.
- [x] 4.2 Add LB/RB and LT/RT with their hints; verify both ends, a single tab, the overview, History without LT/RT, and that the settings tab is never reached by LB or RB.
- [x] 4.3 Add X and the return from the map; verify an unselected quest, one without a map, the map opened from a link's button, closing the map in combat, and that the window stays closed after every other way of closing.
- [x] 4.4 Set the footer's prompts by place; verify them for list, details, overview, text field, note window and question.
- [x] 4.6 Give the button hints the game's sizes and move Questie's header row to make room while the controller interface is active; verify sizes, gaps at the default and narrowest window with one and many tabs, the gaps after Questie's relayouts, Questie's own anchors without the controller interface, and that nothing is anchored again while the controller is elsewhere.
- [x] 4.7 Show the D-pad as "Navigate" in the footer; verify it by place, its position, none while a field has the cursor, and the width under the narrowest window in both languages.
- [x] 4.8 Write the hint rules for every DeckCentered window as `controller-hints`; verify each size against the code and the game's source, and each scenario by a test or as visible only in the client.
- [x] 4.5 Add Select for the search with its hint at the field; verify it from the list, the details and History, pressed again, with search results shown, and doing nothing in the note window and the question.

## 5. Text, notes and filter

- [x] 5.1 Handle text fields; verify that A enters, B leaves without closing, the other buttons do nothing meanwhile, and search results can be reached afterwards.
- [x] 5.2 Cover the note window and the question before deleting; verify adding a note, closing with the text kept, both answers, B as No, and the way back to My Journey.
- [x] 5.3 Show the filter's choices in the controller list; verify each choice, B, `IsMenuOpen` restored also after an error, the filter left out when its choices cannot be read, and the window having the controller again afterwards.
- [x] 5.5 Write the glow rule for every DeckCentered window as `native-look`; verify it against the core and the game's source, and each scenario by a test.
- [x] 5.4 Put the game's glow around the window that has the controller, in the core beside the footer; verify shown, hidden whenever the controller is given back, both settings including a change while shown, the note window and the question, and a missing template or atlas.

## 6. Documentation and integration

- [x] 6.1 Write the module's `README.md` with the buttons, the limits and the Questie names and version relied on, and update the root `README.md` and `ARCHITECTURE.md`; verify each statement against the spec's scenarios.
- [x] 6.2 Add the game names relied on to `tools/forever-source.ps1`; verify it exits 0 against the installed build.
- [x] 6.3 Run the module with the core in one Lua test, from opening through browsing, map, History, notes, combat and the switch; verify after each step who has the buttons and that none is left bound at the end.
- [x] 6.4 Run `powershell -NoProfile -File tools/check.ps1`; verify exit 0.
