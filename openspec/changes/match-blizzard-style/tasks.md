# Tasks

## 1. Glow of the controller list

- [x] 1.1 Give `Glow.lua` the menu layout and let `List.lua` show that glow while the list is open; verify in `tests/controller_list.lua` that it shows with the chosen colour and opacity, goes on B, pick and every give-way, is absent without the atlas or template, and in the Questie tests that the filter's list glows and My Journey does not.

## 2. Wheel sounds

- [x] 2.1 Play the radial's opening and closing sounds from `WheelRing.lua`; verify in the wheel tests, ordinary and combat-safe, one of each per appearance and disappearance, none for a rejected launch, and no error without the sound kits.
- [x] 2.2 Play the page sound; verify shoulders and page macros in and out of combat, and none at opening.
- [x] 2.3 Play the highlight sound when the mark reaches another place; verify slots and party shares, and none for a resting aim, an unset slot, an unreachable share or a redraw after a roster or binding change.
- [x] 2.4 Offer the "Wheel sounds" switch on the Quick wheel's subpage, in English and German; verify that it is on by default and saved account-wide, that off silences every wheel in and out of combat at once, and that the other switches and the wheels are unchanged.

## 3. Disabled wheel slots

- [x] 3.1 Draw the radial's disabled art under disabled entries; verify it by page, after paging and after a party wheel, that a missing atlas leaves the greyed icon and label, and that a used-up item and an empty or unusable worn slot get no art and can still be picked.
- [x] 3.2 Mark an aimed disabled slot greyed in the ordinary and combat-safe wheels; verify the mark, its sound, that letting go picks nothing and leaves the wheel open, and that an unset slot gets no mark.

## 4. The game's words

- [x] 4.1 Use the game's strings for Select, Back, Close and No in My Journey's footer; verify in `tests/questie_buttons.lua` with other stand-in strings that they show, today's words without them, and that Previous, Show on map, Answer and Leave field stay.
- [x] 4.2 Give the controller list and My Journey's Navigate a word of their own for a missing game string; verify in `tests/controller_list.lua` that the list opens without `ACTION_LABEL_SELECT` and `FRAME_ACTION_CLOSE` and shows those words, and in `tests/questie_buttons.lua` that My Journey opens without `FRAME_ACTION_NAVIGATE` and raises no error.
- [x] 4.3 Use the game's strings for Dead and Offline on party frames and the party wheel; verify both ways in their tests.
- [x] 4.4 Add the strings, sound kits, atlases and functions of groups 1 to 5 that the UI source names to `tools/forever-source.ps1`; verify it exits 0.

## 5. Party frame tooltip

- [x] 5.1 Show and fade the game's unit tooltip with the pointer; verify in `tests/party_frames.lua` that the frame is handed to the game's functions, no buff list is opened, clicks are unchanged and a missing function raises no error.
- [x] 5.2 Guard the tooltip against restricted values; verify in `tests/party_frames.lua` that a secret name or a restricted identity shows none, that a refresh meeting one hides the frame's tooltip and no other, that an error of the game's function is caught and hides it, and that `UpdateTooltip` stays the guarded function.

## 6. Radial entry

- [x] 6.1 Draw the entry's icon 38 wide; verify in `tests/minimap_radial_entry.lua`.
- [x] 6.2 Show the radial's disabled art on the entry in combat; verify start and end of combat, a page change, and no error when the radial lacks the place's geometry.

## 7. Documentation and integration

- [x] 7.1 Update `DEVELOPMENT.md`, `ARCHITECTURE.md`, the module READMEs and `.opencode/skills/wow-controller-style` where they describe the list, wheels, words, party frames or the shared rules; verify each statement against the specs of this change. Widen the Purpose of the `screen-placement` and `addon-family` specs to the rules they now hold.
- [x] 7.2 Check every module against the moved rules (switch default, account-wide, no reload, missing parts, on screen); verify each by naming the test that covers it, and add the test where none does.
- [x] 7.3 Run `powershell -NoProfile -File tools/check.ps1` and `openspec validate match-blizzard-style --strict`; verify both exit 0.

## 8. World tooltip card

- [x] 8.1 Draw the card as design A: plate, round ringed portrait with the level's ring, gold line, name at 16 and details at 14, no diamond; verify in `tests/world_tooltips.lua` the art by name, units and objects, each missing atlas, and that the fallback, fade, placement and screen fit behave as before.
- [x] 8.2 Put a unit's name white on the reaction strip and the level in the difficulty colors; verify friendly, hostile and tapped units, and that secret or missing answers leave the strip untinted and the level gold without an error.
- [x] 8.3 Update the module's README and `tools/forever-source.ps1`; verify the script exits 0.
- [x] 8.4 Color the level as the target frame does: by difficulty only for a unit the player can attack, else gold; verify attackable, friendly and neutral units, a friendly player, and that secret or missing answers leave it gold without an error.
