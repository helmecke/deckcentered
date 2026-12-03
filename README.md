# DeckCentered

DeckCentered adds controller controls to World of Warcraft Forever's native Edit Mode and a small settings window.

## What it does

- Opens one centered DeckCentered window from `/dc` or the AddOns settings page.
- Starts closed with a General side tab and no settings yet.
- Keeps the General tab selected; it does not capture gamepad input while there is only one tab.
- In native Edit Mode with the gamepad interface active, LB/RB select eligible frames, the D-pad moves the selected frame, and LT/RT adjust its native size slider when available.
- These Edit Mode controls are always enabled when their safety conditions permit; they are not a setting.
- The player cast bar cannot be moved with the D-pad because the native movement path also changes its lock setting. Frames without a supported native size slider cannot be resized with the triggers.
- Y is not bound: no safe native operation was established that restores only the selected frame's position at Edit Mode entry without also reverting settings or other frames. Use native Edit Mode controls and Save Changes.
- Controls are suspended in combat and when Edit Mode is locked, hidden, dragging, or a native menu or supported dialog is open. They use temporary overrides, not saved bindings. Known menu, selection, and drag transitions update bindings immediately; a periodic check also catches other state changes.

## How to use the addon

1. Install the folder as `.../_forever_/Interface/AddOns/DeckCentered/` and enable it in the AddOns list.
2. Type `/dc` or select **Open DeckCentered** under **Settings > AddOns > DeckCentered**.
3. Use the General tab on the right-side rail. Close with Blizzard's X or Escape.
4. Open the game's normal Edit Mode to adjust the HUD with the controller.

## Questions

Native Edit Mode owns layouts, selection, and saving. The DeckCentered window does not currently provide its own controller focus or navigation; use the mouse for its controls. Multi-tab navigation is not active. Its manifest targets Forever interface `16001`.
