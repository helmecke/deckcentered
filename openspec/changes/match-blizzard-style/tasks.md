# Tasks

## 1. Glow of the controller list

- [ ] 1.1 Give `Glow.lua` the menu layout and let `List.lua` show that glow while the list is open; verify in `tests/controller_list.lua` that it shows with the chosen colour and opacity, goes on B, pick and every give-way, is absent without the atlas or template, and in the Questie tests that the filter's list glows and My Journey does not.

## 2. Wheel sounds

- [ ] 2.1 Play the radial's opening and closing sounds from `WheelRing.lua`; verify in the wheel tests, ordinary and combat-safe, one of each per appearance and disappearance, none for a rejected launch, and no error without the sound kits.
- [ ] 2.2 Play the page sound; verify shoulders and page macros in and out of combat, and none at opening.
- [ ] 2.3 Play the highlight sound when the mark reaches another place; verify slots and party shares, and none for a resting aim, an unset slot, an unreachable share or a redraw after a roster or binding change.

## 3. Disabled wheel slots

- [ ] 3.1 Draw the radial's disabled art under disabled entries; verify it by page, after paging and after a party wheel, and that a missing atlas leaves the greyed icon and label.
- [ ] 3.2 Mark an aimed disabled slot greyed in the ordinary and combat-safe wheels; verify the mark, its sound, and that letting go picks nothing and leaves the wheel open.

## 4. The game's words

- [ ] 4.1 Use the game's strings for Select, Back, Close and No in My Journey's footer; verify in `tests/questie_buttons.lua` with other stand-in strings that they show, and today's words without them.
- [ ] 4.2 Use the game's strings for Dead and Offline on party frames and the party wheel; verify both ways in their tests.
- [ ] 4.3 Add the strings, sound kits, atlases and functions of groups 1 to 5 that the UI source names to `tools/forever-source.ps1`; verify it exits 0.

## 5. Party frame tooltip

- [ ] 5.1 Show and fade the game's unit tooltip with the pointer; verify in `tests/party_frames.lua` that the frame is handed to the game's functions, no buff list is opened, clicks are unchanged and a missing function raises no error.

## 6. Radial entry

- [ ] 6.1 Draw the entry's icon 38 wide; verify in `tests/minimap_radial_entry.lua`.
- [ ] 6.2 Show the radial's disabled art on the entry in combat; verify start and end of combat, a page change, and no error when the radial lacks the place's geometry.

## 7. Documentation and integration

- [ ] 7.1 Update `DEVELOPMENT.md`, `ARCHITECTURE.md`, the module READMEs and `.opencode/skills/wow-controller-style` where they describe the list, wheels, words, party frames or the shared rules; verify each statement against the specs of this change.
- [ ] 7.2 Check every module against the moved rules (switch default, account-wide, no reload, missing parts, on screen); verify each by naming the test that covers it, and add the test where none does.
- [ ] 7.3 Run `powershell -NoProfile -File tools/check.ps1` and `openspec validate match-blizzard-style --strict`; verify both exit 0.

## Workflow follow-up

- Archive `add-questie-journey-controller` before this change.
