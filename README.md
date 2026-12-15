# DeckCentered

DeckCentered adds controller controls to World of Warcraft Forever's native Edit Mode and a small settings window.

## What it does

- Opens one centered DeckCentered window from `/dc` or the AddOns settings page.
- Starts closed with a General side tab. Participating addons contribute switches to Display or Extensions. Each switch shows its source when focused.
- Keeps the window mouse-only when General is the only tab.
- In native Edit Mode with the gamepad interface active, LB/RB select eligible frames, the D-pad moves the selected frame, and LT/RT adjust its native size slider when available.
- These Edit Mode controls are always enabled when their safety conditions permit; they are not a setting.
- The player cast bar cannot be moved with the D-pad because the native movement path also changes its lock setting. Frames without a supported native size slider cannot be resized with the triggers.
- Y is not bound: no safe native operation was established that restores only the selected frame's position at Edit Mode entry without also reverting settings or other frames. Use native Edit Mode controls and Save Changes.
- Controls are suspended in combat and when Edit Mode is locked, hidden, dragging, or a native menu or supported dialog is open. They use temporary overrides, not saved bindings. Known menu, selection, and drag transitions update bindings immediately; a periodic check also catches other state changes.

## How to use the addon

1. Install the folder as `.../_forever_/Interface/AddOns/DeckCentered/` and enable it in the AddOns list.
2. Type `/dc` or select **Open DeckCentered** under **Settings > AddOns > DeckCentered**.
3. Use the right-side tabs. With multiple tabs, follow the controller hints or click a tab and a switch. Use the mouse wheel for longer lists. Close with Blizzard's X or Escape.
4. Open the game's normal Edit Mode to adjust the HUD with the controller.

## Try the optional clock

Install `examples/DeckClock` as a separate `Interface/AddOns/DeckClock` folder.
Restart the client after adding a folder. With both addons enabled:

1. Open `/dc` outside combat in gamepad mode. Switch to Display. Press D-pad down to highlight **12-hour format** (2/2), confirm to change the format, then press up to highlight **Show clock** (1/2). Confirm to change visibility.
2. Close the window and check that normal controller input resumes. Use `/reload` and check that the clock kept its visibility.
3. With the window closed, type `/deckclock`. Reopen `/dc` and check that the switch matches the clock.
4. With only DeckClock enabled, `/deckclock` should still work. With only DeckCentered enabled, `/dc` should show General alone.

## Questions

In Forever, opening `/dc`, switching tabs with LB/RB, closing and returning to
normal input, `/deckclock` and persistence after `/reload` have been confirmed.
D-pad navigation and activation have also been confirmed with both clock switches.
The revised settings window yields to native gamepad focus instead of joining
Blizzard's focus stack. The blocked interaction did not recur in the first
in-game retest after this change.
Native Edit Mode owns layouts, selection and saving.
The manifest targets Forever interface `16001`. For the extension contract and
design rationale, see [Architecture](ARCHITECTURE.md).
