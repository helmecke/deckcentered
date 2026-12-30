# Proposal

## Why

The game collects addons in a drawer at the minimap, the small number button below the calendar, but no controller control opens it. Addon icons around the minimap cannot be reached by controller either and cover a small map. With the drawer reachable, those icons are no longer needed there.

## What Changes

- Add an **Addons** entry to the game's gamepad radial, on the page with Calendar and Clock, which opens the addon drawer. It is greyed out in combat.
- In the drawer, let the controller's select button open an addon's menu, as a right click does. Mouse clicks stay as they are.
- Take the addon icons that the drawer can open off the minimap. Icons made with the common icon library are added to the drawer if they are missing there.
- Keep every other button: self-built ones without a drawer entry and the game's own.
- Add two account-wide switches to the **DeckCentered: Minimap** subpage, both on by default: one for the radial entry and the controller's select button, one for the icons.

Out of scope: a key binding or macro for the drawer, an entry in the Quick wheel, an entry for DeckCentered's own settings in the radial or the drawer, guessed drawer entries for self-built buttons, a second controller button in the drawer, and changes to the look of the drawer.

## Capabilities

### New Capabilities

- `addon-drawer`: how a controller player opens the game's addon drawer and an addon's menu in it, and which addon icons leave the minimap for it.

### Modified Capabilities

None. `settings-navigation` rules out a radial entry for DeckCentered's settings; this entry opens the game's drawer and leaves that rule in force.

## Impact

- `DeckCentered_Minimap` gains files for the radial entry, the drawer and the icons, two more preferences in `DeckMinimapDB`, and documentation.
- The radial entry adapts `NativeWheelSettings.lua` and its test, our own code from commit `224a737~1`.
- Reads private state of the game's radial and adds entries to the game's addon drawer. The game's radial tables, other addons' saved settings and the player's bindings are not written.
- Addons that collect or restyle minimap icons themselves, such as ControllerForever's Addon Drawer, do the same job. Players should use only one of them.
