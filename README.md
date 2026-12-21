# DeckCentered

DeckCentered adds controller controls to World of Warcraft Forever's native Edit Mode and a small settings window.

## What it does

- Opens the same settings window with a Menu double tap, `/dc` or the AddOns settings page.
- Starts closed with a General side tab. Participating addons contribute switches to Display or Extensions. Each switch shows its source when focused.
- Lets you change the General switch and close the window with the controller even when no extensions are installed.
- In native Edit Mode with the gamepad interface active, LB/RB select eligible frames, the D-pad moves the selected frame, and LT/RT adjust its native size slider when available.
- These Edit Mode controls are always enabled when their safety conditions permit; they are not a setting.
- The player cast bar cannot be moved with the D-pad because the native movement path also changes its lock setting. Frames without a supported native size slider cannot be resized with the triggers.
- Y is not bound: no safe native operation was established that restores only the selected frame's position at Edit Mode entry without also reverting settings or other frames. Use native Edit Mode controls and Save Changes.
- Controls are suspended in combat and when Edit Mode is locked, hidden, dragging, or a native menu or supported dialog is open. They use temporary overrides, not saved bindings. Known menu, selection, and drag transitions update bindings immediately; a periodic check also catches other state changes.

## How to use the addon

1. Install the folder as `.../_forever_/Interface/AddOns/DeckCentered/` and enable it in the AddOns list.
2. In gamepad mode during normal gameplay, press Menu twice within 350 ms. Release it between presses. You can also type `/dc` or select **Open DeckCentered** under **Settings > AddOns > DeckCentered**.
3. Under **General**, **Double-tap Menu to open settings** is on by default for all characters on your account. If you turn it off, either launcher in step 2 lets you turn it back on.
4. Follow the controller hints or click a switch. Shoulder buttons switch between right-side tabs when more than one is available. Use the D-pad or mouse wheel for longer lists. Close with Back, Blizzard's X or Escape.
5. Open the game's normal Edit Mode to adjust the HUD with the controller.

### What happens to the game menu?

A single press reaches WoW immediately, so the radial may appear briefly.
Holding Menu counts as one press. A double tap leaves an open DeckCentered
window on its current tab and row.

Combat, dialogs, Edit Mode, another window taking focus or a controller
disconnect cancel the gesture. If the menu was already open or WoW keeps
focus, return to gameplay and try two fresh presses.

If you use DeckKit, open `/deckkit` → **Controls** → **Menu** and turn off
its double-tap switch to avoid opening both addons.

## Try the optional clock

Install `examples/DeckClock` as a separate `Interface/AddOns/DeckClock` folder.
Restart the client after adding a folder. With both addons enabled:

1. Open `/dc` outside combat in gamepad mode. Switch to Display. Use the D-pad and confirm to change **12-hour format** and **Show clock**.
2. Show the clock, then confirm **Clock — Anchor** to cycle its position. Try the horizontal and vertical insets at a corner. An inset has no effect on a centered axis. **Clock — Reset placement** returns the fixed-size clock to top center, 8 px down.
3. With the window closed, type `/deckclock`. Reopen `/dc` and check that the switch matches the clock.
4. Choose a nondefault clock position. Close and reopen `/dc`: navigation should still work and the settings window should reopen centered after dragging it. Use `/reload`, reopen Display and check that visibility, format and placement were saved.
5. With only DeckClock enabled, the chosen placement and `/deckclock` should still work. With only DeckCentered enabled, `/dc` should show General alone.

## Questions

In Forever, opening `/dc`, switching tabs with LB/RB, closing and returning to
normal input, `/deckclock` and persistence after `/reload` have been confirmed.
D-pad navigation and activation have also been confirmed with both clock switches.
The revised settings window yields to native gamepad focus instead of joining
Blizzard's focus stack. The blocked interaction did not recur in the first
in-game retest after this change.
Native Edit Mode owns layouts, selection and saving.
The manifest targets Forever interface `16001`.

## For addon authors

Use the [experimental v1 provider contract](DEVELOPMENT.md#settings-providers-v1)
to add switches or screen placement to `/dc` while keeping your addon's own preferences and behavior.
[DeckClock](examples/DeckClock/DeckClock.lua) is a working example.
See the [development guide](DEVELOPMENT.md) for build checks and in-game tests,
and [Architecture](ARCHITECTURE.md) for design decisions.
