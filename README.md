# DeckCentered

DeckCentered adds controller controls to World of Warcraft Forever's native Edit Mode, a shared addon wheel and a small settings window.

## What it does

- Opens the same settings window with a Menu double tap, `/dc` or the AddOns settings page.
- Starts closed with a General side tab. Participating addons contribute switches to Display or Extensions. Each switch shows its source when focused.
- Lets you change the General switch and close the window with the controller even when no extensions are installed.
- Opens opted-in addon windows from one alphabetized **Custom** controller wheel.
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

### Use the Custom wheel

Custom opens where WoW shows its main gamepad radial, with room for the
wheel and its prompts on smaller displays.

1. In WoW's Keybindings, under AddOns, assign **DeckCentered: Open Custom wheel** to a controller button or keyboard key. It starts unbound.
2. With a controller connected and out of combat, press your binding to open Custom. Windows appear automatically when their addons opt in.
3. Use the shoulders to page. Aim with the right stick and let it return to center to open the highlighted window. Use **B** or press the launcher again to cancel. Release of the launcher alone does nothing.

Avoid assigning the launcher to a shoulder you want to use for paging: the
launcher takes precedence on that binding. Keyboard and mouse do not select
wheel entries.

#### Launch from a controller action-bar slot

If a controller button already triggers a native crossbar slot, such as D-pad
Right, create a macro in WoW with this single line:

```text
/click DeckCenteredCustomWheelLauncher Macro
```

Place the macro in the desired crossbar slot. Press its controller button in
gameplay to open Custom, then press it again to cancel. Releasing the controller
button does nothing. A controller is still required to select an entry.
DeckCentered leaves your macros, action bars, and keybindings for you to manage.

To try the examples, install `examples/DeckWheelExample`, `examples/DeckNotes`
and `examples/DeckStatus` as separate folders under `Interface/AddOns` and
restart WoW. With only DeckCentered and Deck Wheel Example enabled, Custom
reports that no addon windows are registered. `/deckwheel` opens its own
two-group wheel, with ten entries split across the first two pages. Enable
Deck Notes and Deck Status and check that Custom lists both in that order.
With DeckCentered disabled, `/decknotes` and `/deckstatus` still open their
own windows, and `/deckwheel 1` runs a standalone example action.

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
Use the [wheel and window contracts](DEVELOPMENT.md#controller-wheels-v1) for
an addon-owned controller wheel or to opt a window into Custom.
See the [development guide](DEVELOPMENT.md) for build checks and in-game tests,
and [Architecture](ARCHITECTURE.md) for design decisions.
