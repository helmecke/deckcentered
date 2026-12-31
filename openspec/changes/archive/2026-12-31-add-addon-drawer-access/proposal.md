# Proposal

## Why

The game collects addons in a drawer at the minimap, the small number button below the calendar, but no controller control opens it. Addon icons around the minimap cannot be reached by controller either and cover a small map. With the same addons in a list the controller can use, those icons are no longer needed there.

The first version opened the drawer itself. In the player's trial on 2026-12-30 it took no controller input, and the game reported a blocked action afterwards.

## What Changes

- Add an **Addons** entry to the game's gamepad radial, on the page with Calendar and Clock, which opens a list of the addons in the drawer. It is greyed out in combat.
- Make that list a window of DeckCentered's own that looks like the game's drawer menu and is used with the D-pad, A and B. A opens the addon, as a left click on its minimap icon does, or on its drawer entry if it has no such icon.
- Leave the game's drawer as it is, for the mouse.
- Take the addon icons that the drawer can open off the minimap. Icons made with the common icon library are added to the drawer if they are missing there.
- Keep every other button: self-built ones without a drawer entry and the game's own.
- Add two account-wide switches to the **DeckCentered: Minimap** subpage, both on by default: one for the radial entry and its list, one for the icons.

Out of scope: a key binding or macro for the list, an entry in the Quick wheel, an entry for DeckCentered's own settings in the radial or the drawer, guessed drawer entries for self-built buttons, the addons' right-click menus in the list, and changes to the game's drawer.

## Capabilities

### New Capabilities

- `addon-drawer`: how a controller player opens the addons of the game's addon drawer, and which addon icons leave the minimap for it.

### Modified Capabilities

None. `settings-navigation` rules out a radial entry for DeckCentered's settings; this entry opens a list of addons and leaves that rule in force.

## Impact

- `DeckCentered` gains a controller list that its modules can open, next to the wheel.
- `DeckCentered_Minimap` gains files for the radial entry, the drawer and the icons, two more preferences in `DeckMinimapDB`, and documentation.
- The radial entry adapts `NativeWheelSettings.lua` and its test, and the list `SettingsInput.lua` and its test, our own code from commit `224a737~1`.
- Reads private state of the game's radial and adds entries to the game's addon drawer. The game's radial tables, other addons' saved settings and the player's bindings are not written.
- Addons that collect or restyle minimap icons themselves, such as ControllerForever's Addon Drawer, do the same job. Players should use only one of them.
