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
- Questie and Spoken put themselves in the drawer by default. From there a left click opens their settings and a right click their short menu. Spoken places that menu at its minimap button.
- Forever Dungeon Journal and NaowhForever have a TOC entry and an icon as well. Forever Dungeon Journal's right click opens its settings, and it can build its own button named `LibDBIcon10_ForeverDungeonJournal` without the library.
- Questie Gamepad draws its radial entry over the first free place, out of combat only, and warns in its code that entries written into the game's tables taint them. It is GPL-3.0 and this project is MIT, so it is evidence only. So is ControllerForever, whose license forbids copying.

Our own `NativeWheelSettings.lua` (added in `42f1667`, removed in `224a737`) already drew an entry on this page in the same way. No in-game result for it is recorded in the commits and design read here. Nothing above was observed in the client by us, apart from the user's screenshots: they show the drawer open with the controller prompts, and the radial page with Questie Gamepad's entry.

## Goals / Non-Goals

**Goals:**

- Never make an addon unreachable: hide only what the drawer verifiably opens.
- Leave no trace: no writes to the game's radial tables or to other addons' saved settings.

**Non-Goals:**

- No public API and no general way to add radial entries.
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
| U7 | The whole plan was confirmed: part of DeckCentered: Minimap, two switches on by default, the entry just below Clock and greyed out in combat, the game's own buttons kept, and the mouse as before. | Presented as a summary with these points. | |

### Decisions of the agent

**Three files in `DeckCentered_Minimap`.** `RadialEntry.lua` draws and watches the entry, `Drawer.lua` opens the drawer and handles its picks, and `Icons.lua` hides icons and adds missing entries. `DeckCentered_Minimap.lua` starts them and registers the switches. The preferences are `drawerAccess` and `hideIcons` in `DeckMinimapDB`, both true unless saved as false. The drawer parts start even when the ring cannot be drawn.

**An own picture over a free place.** `RadialEntry.lua` restores the last version of `NativeWheelSettings.lua`: it listens to `Gamepad.ShowMainMenu` and `Gamepad.HideMainMenu`, runs an `OnUpdate` only while the radial is shown, and places its frame at the last free segment, leaving the first to Questie Gamepad. It reads `currentIndex` and `lastDistanceSq` to notice the pick. Writing an entry into `mainMenuPages` would be shorter, but the game would then run its own entries on that page after reading an addon's value, with the risk of blocked actions.

**Changes to the restored code.** It opens the drawer instead of the settings. The core's private checks (`ns.AnySurfaceOpen`, `ns.NativeInputBlocked`) are not available to a module, so it checks the controller interface, combat and open menus itself. In combat it stays visible, desaturated, and ignores picks; the old entry disappeared.

**Closing the radial.** A `SecureHandlerBaseTemplate` frame hides it, as before, outside combat only. The drawer opens one frame later, and only if the radial is hidden, its binding group is inactive and combat has not started. Otherwise nothing opens and nothing is retried.

**Right click for the controller only.** `Menu.ModifyMenu` replaces the responder of each entry with one that calls the original, passing a copy of `inputData` with `RightButton` when the press came from the controller. That is the case when the controller interface is active, the button is `LeftButton` and no mouse button is involved. The module notes `GLOBAL_MOUSE_DOWN` and clears the note one frame after `GLOBAL_MOUSE_UP`. The game's own menu code listens to the same event to notice the mouse. The callback is registered once and checks the switch on every pick.

**Matching icons and entries.** An icon counts as reachable if one of these holds:

1. The library itself put it in the drawer (`compartmentData`).
2. Its name equals the folder name or title of an addon with a drawer entry from the TOC, or the text of a registered entry. Names are compared without color codes, spaces and case. This also applies to a self-built button that is a child of `Minimap`, by its global name without the `LibDBIcon10_` prefix or a `MinimapButton` suffix.
3. This module added an entry for it.

Only equal names count. Prefixes or similar names could hide a button that the drawer does not open. A self-built button that this misses stays, as U4 asks.

**Adding entries ourselves.** For a library icon that is neither reachable nor switched off (`db.hide`), the module calls `RegisterAddon` with a table of its own: name, icon, and a click that calls the data object's `OnClick` with the menu and the button, as the library does. `AddButtonToCompartment` was rejected because it changes the other addon's saved settings. If the library adds the icon later, our entry is removed. Removal takes our own table out of `registeredAddons` and calls `UpdateDisplay`, as the library does.

**Hiding.** Icons are hidden with `Hide`, and one `OnShow` hook per button hides them again when their addon shows them. A hidden button keeps its place, so Spoken's menu can still open there. To restore, `Refresh(name)` lets the library decide from its own settings; a self-built button is shown again only if it was shown before or its addon tried to show it meanwhile. If a button turns out to be protected, changes wait for the end of combat.

**When to look.** One frame after `PLAYER_ENTERING_WORLD`, when the game has read the TOC entries; on `LibDBIcon_IconCreated`; after `RegisterAddon`, through `hooksecurefunc`; and after `ADDON_LOADED`, for self-built buttons of addons loaded on demand. Several triggers in one frame lead to one pass.

**Everything checked up front.** Without the drawer, its list and `RegisterAddon`, nothing is hidden and no entry is drawn. Without the radial's fields only the entry is missing, and without `Menu.ModifyMenu` only the right click. Without the library only TOC entries and self-built buttons are considered.

### Corrections made while implementing

Read on 2026-12-30 in the same source and installed addons; where these differ from the text above, they hold.

- **The entry's highlight.** The game greys its segment highlight over a place without an entry, so `RadialEntry.lua` sets the highlight's desaturation while the entry is aimed at: colored, or grey in combat.
- **Only a drawer that is visible.** Icons are hidden only while `AddonCompartmentFrame:IsVisible()`, checked after adding entries. This covers the game rule and an addon that hides the drawer button or keeps it shown under a hidden frame, as EllesmereUIMinimap does by default.
- **The library's entries are matched by name.** They carry the icon's name, so `compartmentData` is not asked: it stays set when someone else takes the entry out of the list.
- **Switch off.** With `drawerAccess` off the generated menu is not touched at all.
- **Triggers.** The hook is on `UpdateDisplay`, not `RegisterAddon`: the library's `RemoveButtonFromCompartment` only calls the former, and without a pass the icon would be neither on the minimap nor in the drawer. The drawer's `OnShow` and `OnHide`, `PLAYER_REGEN_ENABLED` and a one-second check of `Minimap:GetNumChildren()` add passes; the last finds a self-built button made later without any event.
- **What an addon wants.** `Show`, `Hide` and `SetShown` are hooked besides `OnShow`, because hiding a hidden button runs no script. Naowh Forever switches a module's icon off with the library's `Hide` without saving `db.hide`, so an icon counts as switched off with either. The library's `Refresh` runs on restore only when the addon wants the button shown.
- **Self-built names.** A button counts only when its name carries the `LibDBIcon10_` prefix or the `MinimapButton` suffix; a bare equal name is not taken.

## Risks / Trade-offs

- [An addon's icon name matches neither its own drawer entry nor its folder or title] → The icon gets a second entry. None of the installed addons does this, and only equal names can be trusted.

- [The entry, the closing of the radial or the focus in the drawer behave differently in the client] → The approach matches our earlier entry and Questie Gamepad's. The final reply lists what to look at in the game.
- [Opening the drawer from addon code taints its menu] → Its entries are addon code anyway, and the game already calls them insecurely. The entry is not available in combat. This does not cover the gamepad's focus manager: the installed Spoken (`UI/Layout.lua`) reports that a game menu opened by addon code blocks the controller's interact target until a `/reload`. Not verified by us and not decidable from the source; it has to be tried in the game before release. If it happens, the way the drawer is opened needs a decision of the user.
- [A client update renames the radial's private fields] → The entry disappears, and `tools/forever-source.ps1` reports the missing text.
- [An addon ignores a right click, so A does nothing] → Accepted in U3. The README says so, and the switch restores the game's handling.
- [Icons that show a state, such as Questie's warning badge, are no longer seen] → Accepted with U1. The README names it.
- [Another addon collects or restyles the same icons] → Documented as a conflict; the switch turns hiding off.
- [Two addons share a name after normalizing] → Unlikely; both would then have to differ only in spaces, case or color.

## Assumptions

- `GLOBAL_MOUSE_DOWN` does not fire for the controller's select button, which the game sends as a binding click.
- Hiding and showing library buttons is allowed in combat, as they are ordinary buttons.
- The labels are "Addons" in both languages for the entry, and English and German for the switches.
