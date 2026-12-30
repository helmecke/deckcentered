# Proposal

## Why

The Custom wheel lists only windows that other addons register, so for most players it opens empty, and its name says nothing about it. On a controller, consumables and usable quest items are slow to reach, especially in combat. One wheel with both, opened on the page the player wants, makes it useful without any setup.

## What Changes

- The Custom wheel is renamed **Quick wheel** (German: **Schnellrad**) in everything the player sees.
- Page 1 shows the best consumable of each of eight kinds from the bags, each kind always in the same slot.
- Page 2 shows the quest items the player can use, continuing on further pages after eight.
- Registered addon windows follow on their own page, which exists only when an addon has registered one.
- Items on the wheel show their count and cooldown, also in combat.
- Each page gets a macro target that opens the wheel there. With the wheel open, another page's macro turns to that page, and the shown page's macro closes the wheel. The shoulders still reach every page.
- A **Quick wheel** settings subpage has one switch each for the consumables and quest item pages, both on by default.
- The player's existing macro and assigned key keep working and open the wheel on its first page.

Not included: a page for chat messages (the design leaves room for it), player-chosen items, and changes to the party wheel or to wheels that addons register themselves.

## Capabilities

### New Capabilities

- `quick-wheel`: the built-in wheel's pages, contents, item details, launchers, page macros and settings.

### Modified Capabilities

- `controller-wheel`: the requirements about the Custom wheel's contents and launchers move to `quick-wheel`; the shared rules name the Quick wheel; a launcher may name the page it opens; item counts and cooldowns stay current in combat.
- `settings-navigation`: the core has a subpage of its own for the Quick wheel.

## Impact

- **Core code:** `CustomWheel.lua` (becomes `QuickWheel.lua`), a new file that reads the bags, `SecureWheel.lua`, `Wheel.lua`, `WheelRing.lua`, `Locales.lua`, `DeckCentered.lua` and the TOC.
- **Public contracts:** `OpenWheel`, `RegisterWheel`, `UpdateWheel`, `RegisterWindow` and `SetWindowDisabled` keep their behavior.
- **Saved data:** two new switches in `DeckCenteredDB`.
- **Packaging:** the MIT notices of Controller Companion and Easy Controller, whose item classification is adapted.
- **Documentation:** `README.md`, `DEVELOPMENT.md`, `ARCHITECTURE.md` and the notes of the example addons.
