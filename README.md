# DeckCentered

DeckCentered adds a shared addon wheel and a controller-friendly settings window to World of Warcraft Forever.

It is the core of a small family. Each module has its own folder, requires
DeckCentered and appears under it in the AddOns list:

- [DeckCentered: Party](DeckCentered_Party/README.md): cast friendly spells on party members.
- [DeckCentered: Party Frames](DeckCentered_PartyFrames/README.md): classic party frames under the Gamepad UI.
- [DeckCentered: Tooltip](DeckCentered_Tooltip/README.md): a readable card for world tooltips.

## What it does

- Opens the same settings window from Blizzard’s gamepad wheel, with a Menu double tap, `/dc` or the AddOns settings page.
- Starts closed with a General side tab. Participating addons contribute switches to Display or Extensions. Each switch shows its source when focused.
- Lets you change the General switches and close the window with the controller even when no extensions are installed.
- Opens opted-in addon windows from one alphabetized **Custom** controller wheel, also in combat.
- Lets addons register their own wheels that work in combat and can cast, use items, run macros or target party members.
- With the optional [DeckCentered: Party](DeckCentered_Party/README.md), casts a friendly spell from your gamepad bars on a party member with one press and one flick.

## How to use the addon

1. Install the `DeckCentered` folder as `.../_forever_/Interface/AddOns/DeckCentered/` and enable it in the AddOns list.
2. In gamepad mode during normal gameplay, press Menu twice within 350 ms. Release it between presses. You can also type `/dc` or select **Open DeckCentered** under **Settings > AddOns > DeckCentered**.
3. Under **General**, **Double-tap Menu to open settings** is on by default for all characters on your account. If you turn it off, either launcher in step 2 lets you turn it back on.
4. Follow the controller hints or click a switch. Shoulder buttons switch between right-side tabs when more than one is available. Use the D-pad or mouse wheel for longer lists. Close with Back, Blizzard's X or Escape.

### What happens to the game menu?

Open Blizzard’s gamepad wheel, go to the right-hand page and aim at
**DeckCentered**. Let the stick return to center to open settings.
The shortcut is available outside combat when the page has room. Turn it
off in `/dc` → **General** → **Settings shortcut in gamepad wheel**.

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
wheel on smaller displays. Its title, page dots and shoulder prompts show only
when there is more than one page. The wheel shows no aim or close hints: aim and
release to pick, **B** to cancel.

1. In WoW's Keybindings, under AddOns, assign **DeckCentered: Open Custom wheel** to a controller button or keyboard key. It starts unbound.
2. With a controller connected, press your binding to open Custom, in or out of combat. Windows appear automatically when their addons opt in. A greyed entry is disabled by its addon.
3. Use the shoulders to page. Aim with the right stick and let it return to center to open the highlighted window. Use **B** or press the launcher again to cancel. Release of the launcher alone does nothing.

Avoid assigning the launcher to a shoulder you want to use for paging: the
launcher takes precedence on that binding. Keyboard and mouse do not select
wheel entries.

#### In combat

Custom, and wheels that addons register for combat, stay open when a fight
starts. While one is open in a fight, the first press of Menu only closes it;
the next opens Blizzard's wheel. A window that cannot open in combat may show
an error.

A dialog, menu or Blizzard's wheel that appears during a fight leaves the wheel
invisible and unable to pick. B, the launcher or Menu then returns its buttons,
as does the end of the fight. If you were holding or aiming the stick when it
appeared, B and Menu do nothing until the stick has rested in the center for a
moment. A change of controller mapping that moves or removes the right stick
during a fight does the same until the fight ends. A launcher pressed in combat while such a dialog
is already open does the same: nothing shows, and one press of B returns the
buttons. If you hold a shoulder or Menu while a wheel opens, wait a moment after
letting go before pressing it again.

#### The stick setting

While Custom or an addon's combat wheel is open, DeckCentered switches the game's
`GamePadStickAxisButtons` setting on, so that letting go of the stick can pick,
and restores your value when the wheel closes. If the game exits or reloads
first, it is restored at the next login. DeckCentered changes no other game
setting.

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
two-group wheel, with ten entries split across the first two pages. The example
also registers a combat wheel: assign **Deck Wheel Example: combat wheel** in
Keybindings, or use `/click DeckCenteredWheel_DeckWheelExample Macro`. Enable
Deck Notes and Deck Status and check that Custom lists both in that order.
With DeckCentered disabled, `/decknotes` and `/deckstatus` still open their
own windows, and `/deckwheel 1` runs a standalone example action.

## Cast on party members with DeckCentered: Party

Install `DeckCentered_Party` as a separate `Interface/AddOns/DeckCentered_Party` folder
beside DeckCentered. In a party, pressing a spell on Blizzard's gamepad action
bars that can go on a party member, such as a heal, buff, dispel or
resurrection, opens a wheel of the party instead of casting. Aim with the right
stick and let go to cast it on that member; your target stays. The same press
again, or **B**, cancels, and another friendly spell switches to that one.

Solo, in a raid, with a party member or their pet already targeted, or with an
enemy targeted for a spell that can also harm, the press casts as usual. It is
on by default for all characters; turn it off in `/dc` → **Extensions**.

Do not combine it with ControllerForever's **Open on a Friendly Spell** option:
both react to the same presses. See [the module's README](DeckCentered_Party/README.md).

## Classic party frames with DeckCentered: Party Frames

Install `DeckCentered_PartyFrames` as a separate
`Interface/AddOns/DeckCentered_PartyFrames` folder beside DeckCentered. With the
Gamepad UI on, the other party members get Blizzard's portrait frames instead of
the raid-style ones, in a row near the bottom or, if you choose, a column at the
bottom left. Each frame also shows your own buffs and the debuffs you can remove
on that member. Frames and icons are on by default for all characters; their
switches, the layout and each layout's position are in `/dc` → **Extensions**.

Party targeting with the D-pad still reaches yourself and pets, though they get
no frame. See [the module's README](DeckCentered_PartyFrames/README.md) for its
limits.

## Read world tooltips with DeckCentered: Tooltip

Install `DeckCentered_Tooltip` as a separate
`Interface/AddOns/DeckCentered_Tooltip` folder beside DeckCentered. Inspecting a
unit or object in the world shows a card near the top of the screen. Its switch
and position are in `/dc` → **Display**.

## Updating from DeckParty or DeckTooltip

The modules were renamed. With the game closed, delete the old `DeckParty` and
`DeckTooltip` folders from `Interface/AddOns`. To keep your settings, copy
`DeckParty.lua` to `DeckCentered_Party.lua` and `DeckTooltip.lua` to
`DeckCentered_Tooltip.lua` in
`_forever_/WTF/Account/<account>/SavedVariables/`.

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
The manifest targets Forever interface `16001`.

## For addon authors

Use the [experimental v1 provider contract](DEVELOPMENT.md#settings-providers-v1)
to add switches or screen placement to `/dc` while keeping your addon's own preferences and behavior.
[DeckClock](examples/DeckClock/DeckClock.lua) is a working example.
Use the [wheel and window contracts](DEVELOPMENT.md#controller-wheels-v1) for
an addon-owned controller wheel or to opt a window into Custom.
See the [development guide](DEVELOPMENT.md) for build checks and in-game tests,
and [Architecture](ARCHITECTURE.md) for design decisions.

## License

[MIT](LICENSE). Parts of the wheel and tooltip code derive from ImprovedForever; see [its notice](DeckCentered/IMPROVEDFOREVER-MIT.txt).
