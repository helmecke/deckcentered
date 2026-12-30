## Why

The Quick wheel opens on consumables at one end of its page row, so the last pages take several presses in one direction. The user's words: "I don't like page ordering we should start with consumable but it should be in the middle so page switches only take few switches in either direction, new wheel should alternate after before". "New wheel" means each further page.

## What Changes

- The wheel still starts on consumables, which now sits in the middle of the page row. Further contents go alternately after and before it in the existing priority: quest items after, equipment before, addon windows after. With everything shown: Equipment, Consumables, Quest items, Addon windows.
- Only contents that are shown count; the first shown one by priority is the start page.
- The general macro, the macro from before the rename and the key binding open the start page. Content macros keep meaning their content's first page.
- Paging still wraps around. Wheels that addons open or register, and party wheels, keep their order and open on page 1.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `quick-wheel`: the order of the pages and which page the key binding and the macros open.
- `controller-wheel`: which page a newly opened wheel shows.

## Impact

- `DeckCentered/QuickWheel.lua`, `DeckCentered/Wheel.lua`, `DeckCentered/SecureWheel.lua`; tests in `tests/secure_quick.lua`.
- `README.md` and `DEVELOPMENT.md`.
- No new public option, no setting.
