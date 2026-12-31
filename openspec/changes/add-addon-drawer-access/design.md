# Design

## Context

See [proposal.md](proposal.md) for motivation and [the addon-drawer spec](specs/addon-drawer/spec.md) for behavior.

Read on 2026-12-30 in Gethe's Forever source for 1.60.1 (71619), commit `2b3f09328`:

- The drawer is `AddonCompartmentFrame`, a `DropdownButton` under `MinimapCluster`. `OpenMenu()` regenerates and opens its list. The game's radial opens the tracking menu with the same method. Menus bring their own controller navigation and the Select and Close prompts.
- Its entries are in `registeredAddons`. The game fills it at `PLAYER_ENTERING_WORLD` from the TOC field `AddonCompartmentFunc`, using the addon's title as text; addons add more with `RegisterAddon`. There is no function to remove one. `UpdateDisplay` shows the count and hides the button at zero or when a game rule forbids addons.
- The menu has the tag `MENU_ADDON_COMPARTMENT`. `Menu.ModifyMenu(tag, callback)` runs after each generation with proxies of the entries. A pick calls the entry's `responder(data, inputData, menu)`, and `inputData.buttonName` is the mouse button.
- A controller's select reaches the entry as a click with `LeftButton`, so the button name does not tell it from the mouse.
- `GamepadRadial.mainMenuPages[3]` holds Clock, Calendar and PvP in places 1, 2 and 5. A place without a handler hides its segment and does nothing when picked.

Read in the installed addons:

- `LibDBIcon-1.0` keeps its buttons in `objects`, fires `LibDBIcon_IconCreated` and shares one instance between addons. `AddButtonToCompartment` writes `showInCompartment` into the owning addon's saved settings, and `RemoveButtonFromCompartment` clears it.
- Questie and Spoken put themselves in the drawer by default. From there a left click opens their settings and a right click their short menu. Questie tells the two places apart by the frame it is given: a left click on its minimap icon opens My Journey instead. Spoken places that menu at its minimap button.
- Forever Dungeon Journal and NaowhForever have a TOC entry and an icon as well. Forever Dungeon Journal's right click opens its settings, and it can build its own button named `LibDBIcon10_ForeverDungeonJournal` without the library.
- Questie Gamepad draws its radial entry over the first free place, out of combat only, and warns in its code that entries written into the game's tables taint them. It is GPL-3.0 and this project is MIT, so it is evidence only. So is ControllerForever, whose license forbids copying.

Our own `NativeWheelSettings.lua` (added in `42f1667`, removed in `224a737`) already drew an entry on this page in the same way. No in-game result for it is recorded in the commits and design read here. From the user's screenshots we know the drawer open with the controller prompts, and the radial page with Questie Gamepad's entry.

### Trial in the game

The user tried the first version, commit `9fcf07e`, on 2026-12-30. The Addons entry opened the game's drawer and the drawer had the focus, but D-pad, A and B did nothing in it. Opening the main radial closed it, and the game reported a blocked action. The error text was not recorded, because the `!WowAddons` recorder was switched off. The exact cause is therefore unproven. It fits what Spoken notes in `UI/Layout.lua`: a game menu opened by addon code breaks the controller's focus handling until a `/reload`.

So addon code must not open a game menu or join the game's focus handling. Our old `SettingsInput.lua` already said so. It moved through a window of our own with temporary override bindings, which is the way taken now.

The user tried the list, commit `a28e264`, on 2026-12-31 and reported that everything works. The trial asked for opening it from the radial, moving with the D-pad, opening an addon with A, closing with B and talking to a character afterwards.

## Goals / Non-Goals

**Goals:**

- Never make an addon unreachable: hide only what the drawer verifiably opens.
- Leave no trace: no writes to the game's radial tables or to other addons' saved settings.

**Non-Goals:**

- No general way to add radial entries, and no list API for other authors: the core's list is for DeckCentered modules.
- No recognition of icons by picture, position or click behavior.

## Decisions

### Decisions of the user

Made during intent grounding on 2026-12-30.

| # | Decision | Condition or reason | Supersedes |
| --- | --- | --- | --- |
| U1 | Make the game's addon drawer reachable by controller, hide addon icons on the minimap and use the drawer for the addons' menus. | First request. | |
| U2 | The way in is an entry in the game's own radial. | Chosen over the recommended Quick wheel entry, an own key binding with macro, and both. | |
| U3 | A on an addon opens its menu, as a right click. | Chosen over keeping the left click and over a second button for the menu. The user was told that some addons do not react and that Forever Dungeon Journal opens its settings. | |
| U4 | Only icons that the drawer can open leave the minimap. | Library icons are added to the drawer; self-built buttons without an entry stay. | "All addon icons" in U1 |
| U5 | The entry goes on the radial's page with Calendar and Clock. | The user found it fitting there. | |
| U6 | Reuse our earlier radial entry. | The user pointed to it. It was removed on 2026-12-29 as a way to the settings; that removal stands. | Writing the entry anew |
| U7 | The whole plan was confirmed on 2026-12-30: part of DeckCentered: Minimap, two switches on by default, the entry just below Clock and greyed out in combat, the game's own buttons kept, and the mouse as before. | Presented as a summary with these points. | |
| U8 | Addons opens a list of our own with D-pad, A and B. It should look as much like the game as possible. | 2026-12-31, after the trial. Chosen over the recommended DeckCentered wheel. | Opening the game's drawer in U1 |
| U9 | Picking an addon does what a left click does: it opens the addon itself. | 2026-12-31. The option named My Journey for Questie, the settings for Spoken and the journal for Forever Dungeon Journal. Questie's short menu is a game menu and would probably be stuck as the drawer was. | U3 |

### Decisions of the agent

**Three files in `DeckCentered_Minimap`.** `RadialEntry.lua` draws and watches the entry, `Drawer.lua` turns the drawer's entries into a list and opens it, and `Icons.lua` hides icons and adds missing entries. `DeckCentered_Minimap.lua` starts them and registers the switches. The preferences are `drawerAccess` and `hideIcons` in `DeckMinimapDB`, both true unless saved as false. The drawer parts start even when the ring cannot be drawn.

**An own picture over a free place.** `RadialEntry.lua` restores the last version of `NativeWheelSettings.lua`: it listens to `Gamepad.ShowMainMenu` and `Gamepad.HideMainMenu`, runs an `OnUpdate` only while the radial is shown, and places its frame at the last free segment, leaving the first to Questie Gamepad. It reads `currentIndex` and `lastDistanceSq` to notice the pick. Writing an entry into `mainMenuPages` would be shorter, but the game would then run its own entries on that page after reading an addon's value, with the risk of blocked actions.

**Changes to the restored code.** It opens the addon list instead of the settings. The core's private checks (`ns.AnySurfaceOpen`, `ns.NativeInputBlocked`) are not available to a module, so it checks the controller interface, combat and open menus itself. In combat it stays visible, desaturated, and ignores picks; the old entry disappeared.

**Closing the radial.** A `SecureHandlerBaseTemplate` frame hides it, as before, outside combat only. The list opens one frame later, and only if the radial is hidden, its binding group is inactive and combat has not started. Otherwise nothing opens and nothing is retried.

**The list belongs to the core.** `DeckCentered/List.lua` offers `DeckCentered:OpenList(spec)` with rows of text, icon, `activate`, `enter` and `leave`, and an anchor. It returns true, or false and a reason, as `OpenWheel` does. It needs `BindingOwner.lua`, the input checks and `ClaimInput`, which are private to the core, and it must not be open together with a wheel. A copy of those parts in the module was rejected.

**Input as in the old settings window.** The list binds D-pad up, D-pad down, A and B with `NewBindingOwner`, waiting for keys that are still held. The secure state driver clears the bindings when combat starts. It never calls `SmartNavigation`, `FrameControlsManager`, a prompted binding footer or `Menu`, and registers no frame with them. If another override owns one of the keys, the list does not open.

**No press reaches the game.** A key that the list handles on its way down stays bound until it is released; only then are the bindings cleared. Combat is the exception, since the state driver acts at once.

**The game's look without its machinery.** The background comes from the game's default menu style: `MenuVariants.GetDefaultMenuMixin()` gives the mixin, whose `Generate` and `GetInset` run on our own frame with `AttachTexture` standing for `CreateTexture`. So the list follows the style that the client itself uses. Rows are 20 units high with the menu's font, name on the left and a 16 unit icon on the right, and the highlight is `UI-QuestTitleHighlight`. The pointer is the atlas `gamepad-largecursor`. The hints use the footer's atlases, `ACTION_LABEL_SELECT`, `FRAME_ACTION_CLOSE` and the active controller's button icons. Opening, picking and closing play the menu's sounds. The implementation takes sizes and offsets from the source and names the files it read. If a part is missing, the list reports it at opening and does not open half drawn.

**Place.** The list's top right corner is at the drawer button, as `menuPoint` sets it for the game's drawer, and it is clamped to the screen. At most as many rows as fit are shown; further ones scroll by row.

**Same entries, same call.** `Drawer.lua` reads `registeredAddons` when the list opens, copies it and sorts the copy as the game does. It writes nothing back. If a library icon has the entry's name, compared as below, picking calls that icon's `dataObject.OnClick` with the icon button and `LeftButton`. That gives My Journey for Questie, which U9 names, and a frame that stays in place. Otherwise picking calls the entry's `func` with the entry, `{ buttonName = "LeftButton" }` and the list's frame in place of the menu. `funcOnEnter` and `funcOnLeave` run with the row as the selection moves, so an addon's tooltip appears as in the drawer. The list closes and its bindings are gone before the addon is called, so that a window it opens can take the controller. An error in an addon goes to the game's error handler and leaves the list closed.

**`Menu.ModifyMenu` and the mouse watch are removed.** With the list, nothing in the game's drawer needs a change.

**Matching icons and entries.** An icon counts as reachable if one of these holds:

1. The library itself put it in the drawer (`compartmentData`).
2. Its name equals the folder name or title of an addon with a drawer entry from the TOC, or the text of a registered entry. Names are compared without color codes, spaces and case. This also applies to a self-built button that is a child of `Minimap`, by its global name without the `LibDBIcon10_` prefix or a `MinimapButton` suffix.
3. This module added an entry for it.

Only equal names count. Prefixes or similar names could hide a button that the drawer does not open. A self-built button that this misses stays, as U4 asks.

**Adding entries ourselves.** For a library icon that is neither reachable nor switched off (`db.hide`), the module calls `RegisterAddon` with a table of its own: name, icon, and a click that calls the data object's `OnClick` with the menu and the button, as the library does. `AddButtonToCompartment` was rejected because it changes the other addon's saved settings. If the library adds the icon later, our entry is removed. Removal takes our own table out of `registeredAddons` and calls `UpdateDisplay`, as the library does.

**Hiding.** Icons are hidden with `Hide`, and one `OnShow` hook per button hides them again when their addon shows them. A hidden button keeps its place, so Spoken's menu can still open there. To restore, `Refresh(name)` lets the library decide from its own settings; a self-built button is shown again only if it was shown before or its addon tried to show it meanwhile. If a button turns out to be protected, changes wait for the end of combat.

**When to look.** One frame after `PLAYER_ENTERING_WORLD`, when the game has read the TOC entries; on `LibDBIcon_IconCreated`; after `RegisterAddon`, through `hooksecurefunc`; and after `ADDON_LOADED`, for self-built buttons of addons loaded on demand. Several triggers in one frame lead to one pass.

**Everything checked up front.** Without the drawer, its list and `RegisterAddon`, nothing is hidden and no entry is drawn. Without the radial's fields or a part of the list only the entry is missing. Without the library only TOC entries and self-built buttons are considered.

### Corrections made while implementing

Read on 2026-12-30 in the same source and installed addons; where these differ from the text above, they hold.

- **The entry's highlight.** The game greys its segment highlight over a place without an entry, so `RadialEntry.lua` sets the highlight's desaturation while the entry is aimed at: colored, or grey in combat.
- **Only a drawer that is visible.** Icons are hidden only while `AddonCompartmentFrame:IsVisible()`, checked after adding entries. This covers the game rule and an addon that hides the drawer button or keeps it shown under a hidden frame, as EllesmereUIMinimap does by default.
- **The library's entries are matched by name.** They carry the icon's name, so `compartmentData` is not asked: it stays set when someone else takes the entry out of the list.
- **Triggers.** The hook is on `UpdateDisplay`, not `RegisterAddon`: the library's `RemoveButtonFromCompartment` only calls the former, and without a pass the icon would be neither on the minimap nor in the drawer. The drawer's `OnShow` and `OnHide`, `PLAYER_REGEN_ENABLED` and a one-second check of `Minimap:GetNumChildren()` add passes; the last finds a self-built button made later without any event.
- **What an addon wants.** `Show`, `Hide` and `SetShown` are hooked besides `OnShow`, because hiding a hidden button runs no script. Naowh Forever switches a module's icon off with the library's `Hide` without saving `db.hide`, so an icon counts as switched off with either. The library's `Refresh` runs on restore only when the addon wants the button shown.
- **Self-built names.** A button counts only when its name carries the `LibDBIcon10_` prefix or the `MinimapButton` suffix; a bare equal name is not taken.

## Risks / Trade-offs

- [An addon's icon name matches neither its own drawer entry nor its folder or title] → The icon gets a second entry. None of the installed addons does this, and only equal names can be trusted.

- [The entry or the closing of the radial behaves differently in the client] → The entry worked in the trial. Whether closing the radial from addon code had a part in the blocked action is not known; Questie Gamepad closes it in the same way. The next trial runs with the error recorder on, so that a blocked action names its source.
- [The list's bindings or its look differ in the client] → The bindings are those of the wheel and the old settings window. The look is compared in the game next to the real drawer.
- [A client update renames the radial's private fields] → The entry disappears, and `tools/forever-source.ps1` reports the missing text.
- [An addon opens a game menu on a left click] → It would be stuck as in the trial. None of Questie, Spoken and Forever Dungeon Journal does so on a left click. The README names the limit; addons cannot be told apart beforehand.
- [An addon's window has no controller support] → It opens, but needs the mouse. That is up to the addon.
- [Icons that show a state, such as Questie's warning badge, are no longer seen] → Accepted with U1. The README names it.
- [Another addon collects or restyles the same icons] → Documented as a conflict; the switch turns hiding off.
- [Two addons share a name after normalizing] → Unlikely; both would then have to differ only in spaces, case or color.

## Assumptions

- Hiding and showing library buttons is allowed in combat, as they are ordinary buttons.
- The labels are "Addons" in both languages for the entry, and English and German for the switches.

### Corrections made while building the list

Read on 2026-12-31 in the same source (commit `2b3f09328`); where these differ
from the text above, they hold. Files read for the look:
`Blizzard_Menu` (`Blizzard_Menu.toc`, `Menu.lua`, `Camelot/Menu.xml`,
`MenuTemplates.lua`, `Compositor.lua`, `MenuVariants.lua`,
`Mainline/MenuVariants.lua`, `Mainline/MenuTemplates.lua`, `DropdownButton.lua`
and `.xml`), `Blizzard_Minimap` (`Mainline` and `Camelot/AddonCompartment.lua`
and `.xml`), `Blizzard_GamepadSharedUtility`
(`PromptedBindings/PromptedBindingFooter.lua`,
`InputPrompts/InputPrompts.lua` and `.xml`,
`InputPrompts/InputLegendPromptGroup.lua`),
`Blizzard_GamepadSmartNavigation` (`SmartNavigation.lua` and `.xml`) and
`Blizzard_SharedXML/Shared/InputIcons/InputIconTexture.lua` and `.xml`.

- **Pointer.** The game's pointer is `gamepad-largecursor-white` at 0.8 scale,
  tinted with `GAMEPAD_SMARTNAV_CURSOR_COLOR` and bobbing 4 units, not
  `gamepad-largecursor`. Its 32 unit frame ends at the row's left edge.
- **Place.** The drawer's menu has its `TOPRIGHT` at the button's `BOTTOMLEFT`
  (`menuRelativePoint` keeps its default), so the list does too. The list is
  clamped together with the pointer and the hints.
- **Sizes.** A row is as wide as the widest text, 16 more with an icon and the 15
  by which the icon reaches further left than the text, at least 50, plus the
  style's padding of 20; insets come from the style. The hints are 44 high, with
  24 unit button icons, 4 before the label and 15 between the two.
- **Selection.** It goes round at both ends, as SmartNavigation does. Held D-pad
  buttons do not repeat. The mouse wheel moves it, so that the mouse reaches the
  rows of a long list.
- **Release.** The keys stay bound until none of the bound ones is held, not only
  the one pressed, so that a D-pad button held while pressing A does not fall
  through either. `BindingOwner.lua` is unchanged; the list polls `IsKeyDown`.
- **A missing part.** `DeckCentered:CanUseList()` tells the radial entry, which is
  then not drawn. `OpenList` returns the reason; nothing is printed.
- **Wheels.** A wheel that opens cancels the list, and an open wheel refuses it;
  `SecureWheel.lua` gained `SecureWheelShown` for that.
- **Tooltip arguments.** The game calls `funcOnEnter` and `funcOnLeave` with the
  row and the menu's element description (`Menu.lua`, `HandleOnEnter`), and
  LibDBIcon's entries read the description's `text`. The list passes the entry
  itself as the second argument.
- **Not copied.** The golden glow that the game can draw around a focused frame
  belongs to its focus handling; the list has none.

