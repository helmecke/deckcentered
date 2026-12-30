# Tasks

Behavior is in [the quick-wheel spec](specs/quick-wheel/spec.md), the approach in [design.md](design.md). A case where nothing may be used asserts that the secure mock records no use at all.

## 1. Rename

- [x] 1.1 Rename `CustomWheel.lua` to `QuickWheel.lua`, `ns.SetCustomWheel` to `ns.SetQuickWheel` and `tests/secure_custom.lua` to `tests/secure_quick.lua`, and update the TOC, `tests/lib/secure_host.lua` and the other tests that load the file; change the labels to Quick wheel and Schnellrad; add the launcher `DeckCenteredQuickWheel` and keep `DeckCenteredCustomWheelLauncher` and the binding ID, each with a comment saying why; verify in `tests/secure_quick.lua` that both launchers and an assigned key open the wheel and close it again, in and out of combat, and that no English or German label contains "Custom", "Benutzerrad" or "Benutzerdefiniert"
- [x] 1.2 Rename the wheel in `README.md`, `DEVELOPMENT.md`, `ARCHITECTURE.md` and the example addons' TOC notes, and give the new macro line beside the statement that the old one still works; verify with a search that "Custom wheel" and "Custom" as the wheel's name remain only in the archive, in this change and where the kept names are explained

## 2. Pages and page macros

- [x] 2.1 In `Wheel.lua` and `WheelRing.lua`, add the internal group options for fixed slots with gaps, an empty text and a page key, and test a page for emptiness without `#`; verify in `tests/secure_quick.lua` that entries in slots 1, 3 and 8 are drawn and picked there while the other slots stay empty and pick nothing, that an empty page shows its own text, and in `tests/controller_wheel.lua` and `tests/secure_wheel.lua` that public specs with holes are still rejected
- [x] 2.2 In `SecureWheel.lua`, store each key's first and last page, clear those of removed groups, and let a launcher with a `start` key open, turn or close as design.md states; verify in and out of combat: each macro opens its page, the shoulders reach the others, another page's macro turns the page and drops the aim without a pick, the shown content's macro closes from its first and its second page, a page macro replaces another open wheel, and the launchers of registered wheels behave as before
- [x] 2.3 In `QuickWheel.lua`, create the three page launchers, publish the addon window page only while a window is registered and explain a missing page in chat in both languages; verify that a missing page's macro opens nothing, leaves an open wheel unchanged and prints the matching message, and that windows stay in alphabetical order
- [x] 2.4 Document the page macros in `README.md` and the internal group options in `DEVELOPMENT.md`; verify that every documented `/click` target exists by name in the tests

## 3. Items

- [x] 3.1 Add `QuickWheelItems.lua` to the TOC with the kinds, ranking and quest item rules from design.md, and add the MIT notices of Controller Companion and Easy Controller as packaged files in `tools/packages.ps1`; verify in a new `tests/quick_wheel_items.lua`: every kind lands in its slot; level, usability, buff food and conjured items rank as specified; a potion of neither kind is left out and one of both counts as health; a healthstone comes before a mana gem; usable, hand-in and quest-starting items are told apart; a quest log special item is included; no item is on both pages; ten quest items make two pages; secret and missing answers cause no error; and German resource words are recognized
- [x] 3.2 Publish the item pages from `QuickWheel.lua` and refresh them as design.md states; verify in `tests/secure_quick.lua`: a pick uses exactly the shown item once, in and out of combat, food in combat included; loot outside combat shows at the next opening; a bag change with the wheel open keeps page, items and aim and shows after closing; a window callback picked while a refresh waits runs the picked entry; loot in combat shows after the fight; a fight starting right after a bag change has the new items; several bag events in one frame cause one read; and an item without loaded data appears once it arrives
- [x] 3.3 Describe the two item pages in `README.md`, with the eight slots, what "best" means and the update rule in combat, and add the source lineage of the adapted code to `DEVELOPMENT.md`; verify the text against the spec and that the packaged notices match the installed licenses

## 4. Count and cooldown

- [x] 4.1 In `WheelRing.lua` and `SecureWheel.lua`, draw count and cooldown for bag items and refresh them on render and on the two bag events while the wheel is drawn; verify in `tests/secure_quick.lua`, in and out of combat: count with charges, a running and a finished cooldown, 0 and grey after the last use with the slot kept, a secret or failing answer omits only that detail and the item stays pickable, and neither detail is left over on a window page, a registered wheel or a party wheel
- [x] 4.2 Extend `tests/wheel_budget.lua` for an open item page; verify that an idle wheel reads no count or cooldown per frame, that one bag event reads each shown item once, and that a closed wheel reads none

## 5. Settings

- [x] 5.1 Register the Quick wheel subpage with both switches, saved in `DeckCenteredDB.quickWheel` and default on; verify in `tests/settings_pages.lua` that the core alone has this one subpage and Defaults switches both on, and in `tests/secure_quick.lua` that switching a page off removes it, moves the first page, makes its macro explain itself and applies after the fight when changed in combat, and that both pages off without windows opens an empty wheel with a message
- [x] 5.2 Update the settings statements in `README.md` and `ARCHITECTURE.md`, including that the core alone now has a subpage; verify that no text still says it has none

## 6. Integration

- [x] 6.1 Run `powershell -NoProfile -File tools/check.ps1`, `openspec validate add-quick-wheel --strict` and `.openchamber/copy-to-forever.ps1 -WhatIf`; verify that the first two pass and that the preview lists the new files and removes only `CustomWheel.lua`

## 7. Fixes after review

The decisions are in the spec and design.md, marked as agent decisions after review.

- [x] 7.1 Give the food and drink slots by what an item restores; verify in `tests/quick_wheel_items.lua` with real items in English and German: alcohol, Thistle Tea and Deviate Fish get no slot, mana teas go to drink, items restoring both keep their spell's slot, Scorpid Surprise is food, and a potion or item that only mentions health does not count
- [x] 7.2 Recognize the potions, rations, water and elixirs of the "other" subclass and the German drinks named in the review; verify with real items in both languages
- [x] 7.3 Rank items that work only in a battleground or certain zones below the others, and crafted bandages by strength; verify with real items
- [x] 7.4 Read the items again when a tooltip they were read from arrives; verify that a late tooltip fills its slot and other tooltips cause no read
- [x] 7.5 Draw a Quick wheel hidden in combat again when a page macro turns its page; verify in `tests/secure_quick.lua` the first press for another page, the release for its own page, and that a taken input keeps it hidden
- [x] 7.6 Correct the README's sentence about a wheel without windows and close the test gaps: every healthstone and mana gem ID, the reagent bag, an ignored public `itemID` and the retry interval
- [x] 7.7 Rank buff drinks below plain drinks; verify with real items in both languages, the buffs that do not say Well Fed included
- [x] 7.8 Give the food slot to what restores health and mana at once; verify with real items in both languages, Whipper Root Tuber included
- [x] 7.9 Rank usability before the battleground and zone limit; verify with an unusable crafted and a usable battleground bandage
- [x] 7.10 Ignore `TOOLTIP_DATA_UPDATE` without an ID and read at most once per item for a changed text; verify with an event after every read, an unchanged and an ever changing tooltip
- [x] 7.11 Look watched quests up by ID for their special item without expanding headers; verify with a watched quest the log does not list by index
- [x] 7.12 Cover every ID list entry and the First Aid name check, and remove the redundant `UpdateShield()` call

## 8. Header as Blizzard's

- [x] 8.1 Show the page's title in the place of "Main Menu", nothing else in the band, and the dots where Blizzard's are; verify title, position, color and page turns, and that one-page and party wheels stay bare
- [x] 8.2 Draw the shoulder prompts in Blizzard's size and place; verify both atlas canvases and the spacing

## 9. Worn items with a use

- [x] 9.1 Read the worn items with a use into the equipment page and keep trinkets and worn items off the bag pages; verify slots, order, names still loading, restricted answers and more than eight
- [x] 9.2 Pick by inventory slot, with its macro, switch, chat reasons and refresh on gear changes; verify picks in and out of combat, two identical trinkets and each reason
- [x] 9.3 Draw what each slot holds now, with its cooldown; verify a swap during combat, an emptied slot and restricted cooldowns
- [x] 9.4 Bring README in step
- [x] 9.5 Keep every equippable item off the bag pages; verify with quest items and consumables that can and cannot be equipped, also ones the log names
