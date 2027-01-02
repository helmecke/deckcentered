# Tasks

## 1. The icon in the core

- [x] 1.1 Add the optional `scrollBar` to `NewWindowInput` in `DeckCentered/WindowInput.lua` with the icon frame of its own, and stand-ins for the template and a bar; verify in `tests/window_input.lua`: centred on the thumb, size, no mouse, moves with another bar, none without a returned bar or while bar or thumb are hidden.
- [x] 1.2 Verify in `tests/window_input.lua` that the icon goes at close, combat, game menu, wheel, list, controller interface off and disconnect, and that a missing template, art, bar, track or thumb gives no icon, no error and unchanged scrolling; no icon either while the stick cannot be captured. An error in `scrollBar` is handled as one in `press` or `scroll`: reported to the game's handler, and the window left to the mouse until shown again.
- [x] 1.3 Describe `scrollBar` in `DEVELOPMENT.md` ("A window's controller input") and the icon in `ARCHITECTURE.md`; verify the text against the code.

## 2. Scrolling where the highlight is in My Journey

- [ ] 2.1 Replace the choice in `Scroll` with one function for the box, including the list and the note window's message; verify in `tests/questie_buttons.lua`: list, details, toolbar, header, note window, question, a side that fits, camera still, selected quest unchanged.
- [ ] 2.2 Keep the highlight on the scrolled side; verify in `tests/questie_navigation.lua`: the entry leaves the list; details with only text; D-pad, A, B and X afterwards; view not pulled back, also after the controller is taken and given back; a late layout with the same rows keeps the highlight away; a stick step that brings no new row, followed by Questie's own refresh with other content, falls back as before, as do Y and the tabs. The stand-in scroll box gets `FindElementData` and initializes rows only when the shown range or the data changes.
- [ ] 2.3 Give `scrollBar` the bar of that box, and give `tests/lib/questie_mock.lua` bars placed and hidden as Questie's, also in the note window, where the scroll box sits in a middle frame (as in `ScrollingEditBoxTemplate`) and the bar beside that frame, so that the grandparent lookup runs; verify the icon is on the scrolled side's bar and absent when it fits.
- [ ] 2.4 Update `DeckCentered_Questie/README.md` (right stick, highlight while scrolling, note window, icon, relied-on Questie names); verify the text against the code.

## 3. Integration

- [ ] 3.1 Run `powershell -NoProfile -File tools/check.ps1` and `openspec validate add-scrollbar-hint --strict`; both pass.
