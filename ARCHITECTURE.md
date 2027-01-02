# DeckCentered architecture

## Status and goal

DeckCentered is a controller-first extension of the native
World of Warcraft Forever interface. It should work well on a Steam Deck while
remaining usable with a mouse and keyboard.

The goal is a family of addons with a consistent settings interface. Addons of
other authors can explicitly register their own settings with DeckCentered
without giving up control of their functionality or data.

## The family

Each family addon has its own root folder: the core in `DeckCentered/` and its
modules in `DeckCentered_<Module>/`, titled "DeckCentered: <Module>" and
grouped under DeckCentered in the AddOns list. Modules require the core, so they
need no code for its absence, and may use what it offers our own addons, such as
`DeckCentered.ScreenPlacement`. [Tooltip](DeckCentered_Tooltip/README.md),
[Action Bar](DeckCentered_ActionBar/README.md),
[Five Second Rule](DeckCentered_FiveSecondRule/README.md),
[Minimap](DeckCentered_Minimap/README.md),
[Party](DeckCentered_Party/README.md),
[Party Frames](DeckCentered_PartyFrames/README.md) and
[Questie](DeckCentered_Questie/README.md) are the current modules. The addons in
`examples/` demonstrate the contracts for other authors and work without the
core.

## Core and modules

The core provides shared capabilities as actual modules need them: registration,
settings presentation, controller focus and navigation, and common UI controls.
It does not depend on specific feature modules.

WoW owns HUD editing. DeckCentered has no Edit Mode controller module, and
its settings input yields while the native editor is open.

Feature modules own their behavior and can be individually enabled or disabled
where practical. They use sensible defaults, respect the player's Classic or
Enhanced preset, and build on native behavior where possible. Dependencies
between modules must be explicit; unrelated modules should remain independent.
Disabling a module should undo its changes where the game permits it. If a
change requires a reload or cannot be safely undone, the UI should say so.

Internal modules and external extensions should use the same public mechanisms
where practical. The core may still have private implementation details.
Develop common infrastructure from real needs rather than building a general
framework before its first consumers exist.

Temporary controller input outside the secure ring has two private modules.
[BindingOwner](DeckCentered/BindingOwner.lua) is the only place that takes override
bindings; it releases them safely around combat and on conflicts.
[InputState](DeckCentered/InputState.lua) decides when input is blocked and lets the
two wheel paths, the [list](DeckCentered/List.lua) and
[window sessions](DeckCentered/WindowInput.lua) cancel one another. A window
session, for DeckCentered modules only, holds those keys for as long as a
module's window is open and may have them, scrolls it with the right stick
through the wheel's stick capture, and shares the list's
[footer](DeckCentered/Footer.lua). On the scrollbar the module names it shows the
game's right stick icon, on a frame of its own, so that no module draws it and no
game or foreign frame is reparented. It marks its window with the
game's [glow](DeckCentered/Glow.lua), and the list shows the one the game's
menus have. Hints and unit states read the game's own words where it has them.
Its
[behavior](DEVELOPMENT.md#a-windows-controller-input) is described with the
list's. The settings take no input of their own.

## Wheels in and out of combat

Ordinary addon code may not take bindings, cast or target during a fight, so
there are two input paths sharing one renderer and validation.
[Wheel](DeckCentered/Wheel.lua) serves `OpenWheel`: it polls the stick, runs Lua callbacks
and closes when combat begins. [SecureWheel](DeckCentered/SecureWheel.lua) serves
registered wheels and the Quick wheel: a protected ring whose contents are written
before a fight and which restricted snippets open, page and pick from, in and
out of combat.

The shared renderer, [WheelRing](DeckCentered/WheelRing.lua), also gives every
wheel the radial's look and sounds: its disabled art under a disabled entry, and
its sounds for appearing, disappearing, paging and aiming, which one switch
turns off.

Picking by letting go of the stick needs the game to send stick directions as
keys. The secure path therefore switches `GamePadStickAxisButtons` on while its
wheel is open and restores the player's value afterwards. It is the only game
setting DeckCentered changes. Snippets cannot see other UI, so a wheel that
loses its input in combat stays shown but invisible and unable to pick. A page
macro turns a Quick wheel's page all the same, and its `PostClick` then draws
and arms it again if its input is free.

## Party casting

[DeckCentered_Party](DeckCentered_Party/DeckCentered_Party.lua) is a module in its own
package. DeckCentered owns the party wheel: registration, the even
shares, the drawing and the pick. The module owns when a press opens it: the
list of party spells, the switch and the hook on Blizzard's buttons. The two
meet only in the public
[party wheel contract](DEVELOPMENT.md#party-wheels).

The hook is the one place where an addon here touches Blizzard's own buttons.
`SecureHandlerWrapScript` puts a restricted snippet before the click of each of
the 28 pageable gamepad action buttons, once, outside combat. The snippet reads
the slot at the moment of the press, so bar pages and modifier layers keep
working. It stops the press only when it opens or closes the wheel, and lets
that press's release through to Blizzard's handler with no action; every other
press reaches Blizzard unchanged. On the buttons it writes three attributes of
its own, no Lua field, and it changes no binding, bar content or game setting. The
wrap cannot be removed; turning the module off makes the snippet pass presses
through, and removing the addon takes effect at the next reload.

ControllerForever's **Open on a Friendly Spell** option hooks the same presses.
Use one of the two.

## Party frames

[DeckCentered_PartyFrames](DeckCentered_PartyFrames/DeckCentered_PartyFrames.lua)
shows four secure unit buttons, `party1` to `party4`, while the Gamepad UI is on.
One `Update` turns the feature on or off from the switch, the interface style,
Edit Mode, the group type and whether targeting can be kept. It waits in combat
and while party targeting is open: Blizzard builds the navigation grid and reads
hover mode when targeting opens and places the cursor on selection, so a change
in between would leave old navigation behind. A hook on
`GroupTargeting:OnGroupTargetingChanged` runs it again after targeting closes.

[Targeting](DeckCentered_PartyFrames/Targeting.lua) relies on Blizzard internals
of Forever 1.60.1 and changes them reversibly:

- `CompactPartyFrame` stays shown, because Blizzard's D-pad targeting selects its
  buttons. It gets alpha 0, its `selectionHighlight` and `readyCheckIcon` too, and
  its buttons take no mouse. Nothing is hidden, reparented or unregistered. The
  controller prompt legends are its children and disappear with it; their
  bindings are untouched.
- Each compact button gets a custom smart navigation cursor anchor on an
  invisible helper frame. Targeting uses grid navigation, one column per exact x,
  so the helpers' places fix the axis: you, the members as shown, then pets. A
  hook on `CompactUnitFrame_SetUnit` moves them, also in combat.
- The smart navigation pointer gets alpha 0 while you or a pet is selected.

[Auras](DeckCentered_PartyFrames/Auras.lua) gives each button two
`CustomAuraContainerTemplate`s, buffs and debuffs, children of the button that
are not protected, so that each line can be anchored on its own. In the column
the debuff container rests on the buff container. The debuff container has two
groups that flow as one line: removable debuffs, then one short debuff cast by a
player, which stands for Weakened Soul because spell ID filters do not apply to
a teammate's debuffs. That group, like the buffs, is off while the client does
not see the member. The filters are kept there. The game's secure code selects, sorts and draws
the auras, including secret ones in combat; addon code reads no aura data and
sets up each icon only in `initializeFrame`, after which the game denies access
while auras are secret. The containers are anchored in the layout step, so they
wait exactly as long as the frames; the icons' switch only shows or hides them.
`UpdateAllAuras` runs on `GROUP_ROSTER_UPDATE` and `PARTY_MEMBER_ENABLE`,
because a unit token changing hands raises no `UNIT_AURA`. The row is fitted to
the screen with `Auras.ROOM` above and below the frames.

[Heals](DeckCentered_PartyFrames/Heals.lua) shows incoming heals with two
`StatusBar`s per button, children of the health bar, both anchored to the end of
the health fill and cut by the health mask: all heals below, the player's own
above. Two more bars start at the end of all heals and draw the absorb shield:
the shield color, and over it the tiled stripes, on a bar of its own so that no
shield draws none. The glow for more shield than missing health is a texture on
that bar, at the health bar's right end. One heal prediction calculator fills all
four, clamped to the missing health, the shield after incoming heals. Health,
heals and shields may be secret, so the results only pass into `SetValue` and,
for the glow, `SetAlphaFromBoolean`; a dead or offline member gets zeros. The bars' geometry is secret through their anchor:
only the shield bars chain to the fill of all heals, nothing else is anchored to
them, and no clip frame is used. Every unit event,
`UNIT_HEAL_PREDICTION`, `UNIT_HEAL_ABSORB_AMOUNT_CHANGED` and
`UNIT_ABSORB_AMOUNT_CHANGED` too, refreshes the whole frame. The switch only
shows or hides the bars. Without the calculator, the prediction call or the clamp
enum, no bars are made and none of the three events is registered; without the
shield amount, its clamp or the setter only the shield parts are left out. A missing color global is replaced by a color of the module's own.

Without the anchor functions the frames are used only if Blizzard's own buttons
already form the wanted line, with no cursor. With hover targeting, or a missing
frame or function, Blizzard's frames are left alone.

[Status](DeckCentered_PartyFrames/Status.lua) fades a button and draws its
marks. The range answers are secret: they pass through
`C_CurveUtil.EvaluateColorValueFromBoolean` into the button's `SetAlpha`, which
is not protected, and nothing reads that alpha back. The other answers are
checked with `issecretvalue` before any use, and a secret one shows nothing.
Each button has one unprotected child frame for the slot and the aggro badge,
which ignores the button's alpha and hides with the button. It hears the events
itself and repaints only that button, without reading payloads. The ready check
answer is the only stored state, kept for ten seconds after the check. Each part
is set up, and its events registered, only when its calls exist.

[Roles](DeckCentered_PartyFrames/Roles.lua) draws the leader and role icons on a
second unprotected child frame per button, which fades with the button and is
shown or hidden by the status marks switch. A secret answer shows nothing. The
portrait is chosen in the main file as Blizzard's `UnitFramePortrait_Update`
does: a class icon for another human player while
`ReplaceOtherPlayerPortraits` is on, under Blizzard's circle mask.
`CVAR_UPDATE` for it, `PORTRAITS_UPDATED`, `PARTY_LEADER_CHANGED` and
`PLAYER_ROLES_ASSIGNED` refresh every frame at once, also in combat.

The tooltip under the pointer is the game's: the buttons call
`UnitFrame_OnEnter` and `UnitFrame_OnLeave`. The game's builder does not expect
addon code to meet restricted values, so none is built while the member's
identity is restricted, an error of the builder is caught and hides the tooltip,
and the button's `UpdateTooltip`, which the game calls to refresh, stays this
guarded function.

## World tooltips

[DeckCentered_Tooltip](DeckCentered_Tooltip/WorldTooltip.lua) changes only the
anchors of the game's `GameTooltip`. World units and objects are the tooltips
whose getter is `GetWorldCursor`; the game anchors them and then calls
`ProcessInfo`, so a post-hook there moves them before a frame is drawn. A screen
point as anchor keeps the place while the content changes, and the game's
clamping keeps the tooltip on the screen. `SetOwner` ends the move, so other
tooltips are anchored as without the module, and a post-hook on `FadeOut` keeps
a dismissed world tooltip from fading at the game's place. No function is
replaced and nothing of Edit Mode is written.

## Minimap experience ring

[DeckCentered_Minimap](DeckCentered_Minimap/DeckCentered_Minimap.lua) reads
experience and decides what to show. The game's own
`GameRulesUtil.CanShowExperienceBar()` says whether there is experience to earn,
so ring and bar agree; a zero maximum, a secret value or experience banked at a
trial limit shows no ring either.
[Ring](DeckCentered_Minimap/Ring.lua) draws it as a child of `Minimap` in the
`BACKGROUND` strata, below the frame art and the minimap's buttons: a track and
three radial status bars over one picture from
[ring-art.lua](tools/ring-art.lua). One `OnUpdate` runs the slide and the level
up sweep and removes itself.

[GameBar](DeckCentered_Minimap/GameBar.lua) relies on Blizzard internals of
Forever 1.60.1 and changes them reversibly, driven only by the ring's `OnShow`
and `OnHide` and by Edit Mode:

- the experience bar frame of both tracking bar containers gets alpha 0, and
  it and its `ExhaustionTick` take no mouse;
- only while a container's `shownBarIndex` is experience, its `BarFrameTexture`
  and tick marks get alpha 0 too.

Each value goes back to what was found. The containers themselves keep their
alpha, place and size, because the game's fades and the bottom bars' layout
depend on them. Hooks on each container's `ApplyPendingBarToShow` and
`UpdateDividers` apply this again after the game changes bars or tick marks.
A container's `FadeInAnimation` ends by writing full alpha on everything in it,
past `SetAlpha`, so hooks on its `OnFinished` and `OnStop` apply it again too.
The hooks stay for the session and do nothing while the bar is not hidden. Mouse
input of a protected bar waits for the end of a fight. With a missing part the
bar is left alone, and with a missing part of the ring nothing is drawn or
hidden.

ControllerForever's **XP Ring** draws in the same place and hides the same bar.
Use one of the two.

## Minimap addon drawer

The same module lets controller players open the addons of
`AddonCompartmentFrame` and takes addon icons off the minimap. It does not open
the game's drawer: in a trial on 2026-12-30 a menu opened by addon code took no
controller input, and the game then reported a blocked action.
[Drawer](DeckCentered_Minimap/Drawer.lua) copies the drawer's entries, sorts the
copy as the game does and hands them to the core's
[list](DeckCentered/List.lua). Picking a row does a left click on the library
icon that carries the entry's name or its addon's folder, else on the entry.

[List](DeckCentered/List.lua) is a window of the core's own, drawn after the
drawer menu: the client's default menu style, 20 high rows, the SmartNavigation
pointer and the footer's two prompts. It never opens a game menu and leaves
`SmartNavigation`, `FrameControlsManager` and prompted binding footers alone.
Its D-pad, A and B are override bindings of
[BindingOwner](DeckCentered/BindingOwner.lua). After A or B they stay bound until
every held one is released, and only then does the addon run, so no release
reaches the game.

[RadialEntry](DeckCentered_Minimap/RadialEntry.lua) draws its own frame over the
last free place of the radial's third page and reads `currentIndex` and
`lastDistanceSq` to notice the pick. It writes nothing into the radial's tables,
which would taint the game's own entries. A secure handler hides the radial,
outside combat only, and the list opens a frame later. In combat the entry gets
the radial's disabled art, placed by the geometry of the radial's own segment.

[Icons](DeckCentered_Minimap/Icons.lua) hides a minimap button only when the
drawer verifiably opens the same addon: its name equals an entry's text or the
folder of an addon with a TOC entry (without color codes, spaces and case), which
covers the library's own entries, or the module added the entry itself.
Self-built buttons count only as `Button` children of `Minimap` named
`LibDBIcon10_<name>` or `<name>MinimapButton`. Added entries are the module's own
tables, because the library's `AddButtonToCompartment` writes into the other
addon's saved settings. Hooks on each button's `Show`, `Hide`, `SetShown` and
`OnShow` keep it hidden and record what its addon wants, which is what comes
back. Passes run a frame after the world is entered, a new icon, a change of the
drawer's entries or `ADDON_LOADED`, and when the minimap gains a child. Nothing
is hidden while the drawer does not show.

## My Journey by controller

[DeckCentered_Questie](DeckCentered_Questie/DeckCentered_Questie.lua) gives
Questie's My Journey window one window session of the core. It acts only through
the window's own controls, with their `OnClick`, `OnEnter` and `OnLeave`, so
that the rules, sounds and saved data stay Questie's.
[Controls](DeckCentered_Questie/Controls.lua) reads the visible controls anew on
every press, because Questie refreshes the window and reuses its rows, and knows
a list entry by what its row shows. The note window and the question before
deleting a note open above My Journey and are read by the same session.

History's filter is a menu of the game's, which addon code cannot open usefully,
so [Filter](DeckCentered_Questie/Filter.lua) asks the dropdown's generator for
its choices and the core's list shows them.
[Map](DeckCentered_Questie/Map.lua) hides the window once a map opened after a
press on it, and shows it again when the map closes. It only watches the map.
[Hints](DeckCentered_Questie/Hints.lua) draws the button icons at the tabs and
the search field itself, because the game's tab indicators would activate its
own bindings. [Header](DeckCentered_Questie/Header.lua) makes room for them: it
moves the anchors of Questie's search field and tab bar once while the
controller interface is active, and back again.

Nothing of this is a public interface of Questie's. The window is checked for
its side tabs, list and details at its first opening and stays with the mouse if
one is missing. The [module's README](DeckCentered_Questie/README.md) lists the
names relied on.

## Five second rule

[DeckCentered_FiveSecondRule](DeckCentered_FiveSecondRule/DeckCentered_FiveSecondRule.lua)
needs the game's own player frame. It lays a `StatusBar` of its own, with an
unseen fill, over `PlayerFrame_GetManaBar()` and anchors the cast bar's marker
to the fill's moving edge. The bar is a child of the mana bar, so it moves and
hides with the frame; the mana bar, its own `Spark` and its settings are not
touched. `SetTimerDuration` with a duration object animates the fill, so no Lua
runs per frame, and one timer ends it.

A completed cast of the player starts it when `C_Spell.GetSpellPowerCost` names a
mana cost above zero; a secret mana cost counts. No amount of mana is read. The
five seconds run whatever the bar shows, and the marker is visible while
`UnitPowerType("player")` is mana and `PlayerFrame.unit` is the player. Post-hooks
on `PlayerFrame_ToVehicleArt` and `PlayerFrame_ToPlayerArt` follow the frame's
unit into and out of a vehicle without depending on the order of events. With a
missing part nothing is created.

## Macro names

[DeckCentered_ActionBar](DeckCentered_ActionBar/DeckCentered_ActionBar.lua) gives
the `Name` label of the 28 pageable gamepad action buttons alpha 0 and puts the
alpha it found back when switched off. The game rewrites the label's text with
every button update but leaves its alpha alone, so there is no hook and no event
to follow. It writes nothing on the buttons themselves, and labels are not
protected, so the switch also works in combat.

## Extension interface

The first public prototype is `DeckCentered:RegisterSettings(spec)`.
See [DeckClock](examples/DeckClock/DeckClock.lua) for the independent consumer.
`DeckCentered:OpenWheel(spec)`, `DeckCentered:RegisterWheel(spec)` and
`DeckCentered:RegisterWindow(spec)` are the experimental v1
[wheel and window contracts](DEVELOPMENT.md#controller-wheels-v1).
DeckCentered owns presentation and temporary input; addons own callbacks and
windows. The Quick wheel is a built-in wheel built from the opted-in windows. Module
lifecycle and general-purpose action registration remain future options.

Two integration cases should be possible:

- **Family module:** depends on DeckCentered and can use its public
  capabilities.
- **Independent addon:** remains usable without DeckCentered and optionally
   registers settings or windows with it, or uses its wheel. The addon owns its behavior and data; integration
  must not be required for its normal operation.

Registration is opt-in. DeckCentered does not discover, modify, or coordinate
other addons without their explicit participation. Optional integrations must
account for both load orders and late-loaded addons.

Extensions should be isolated from one another where practical. In particular,
an error in an extension's settings callbacks should not make unrelated
settings inaccessible. WoW runtime restrictions may limit isolation.

## Settings pages

The options live in Blizzard's Settings panel: a DeckCentered entry under
AddOns with a short introduction and one subpage per registered provider. The
core is the first of them: its **Quick wheel** subpage holds the item pages'
switches and the one for the wheels' sounds.
Blizzard's panel owns layout, input, scrolling, search and tooltips.

- [SettingsRegistry](DeckCentered/SettingsRegistry.lua) validates a whole
  registration and turns each item into control descriptions: toggle, dropdown,
  slider or button with `get`, `set`, `default`, `parent` and `enabled`. It
  protects the provider's callbacks, maps slider values to positions among their
  steps and keeps the accepted providers in `ns.providers`.
- [SettingsPages](DeckCentered/SettingsPages.lua) is the only file that calls
  `Settings`. `ns.CreateSettingsPages` creates the main page and a subpage per
  provider with proxy settings and native controls, and later providers get
  theirs through `ns.ProviderAdded`. After a write it calls `NotifyUpdate` on
  the page's settings, on a checkbox only for a change since before the write,
  because checkboxes sound.
  This runs one frame later, so that refused values, reset insets and
  dependencies several levels deep show. `ns.OpenSettings` opens the page unless
  the player is in combat or the API is missing.
- [SettingsPages.xml](DeckCentered/SettingsPages.xml) holds the introduction's
  template, `DeckCenteredSettingsIntroTemplate`.
- [DeckCentered](DeckCentered/DeckCentered.lua) creates the pages at the core's
  `ADDON_LOADED` and serves `/dc`. Before that it registers the Quick wheel's
  switches, saved in `DeckCenteredDB.quickWheel`, and has the wheel republished.

The native calls were checked against
[Forever's FrameXML](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_Settings_Shared);
[tests/lib/settings_mock.lua](tests/lib/settings_mock.lua) reproduces the
behavior the presenter depends on.

Modules and participating addons describe their settings declaratively. They
keep their own storage and provide getter and setter callbacks, so a
participating addon does not have to move its data into DeckCentered. Custom
controls and additional field types need concrete use cases before they become
part of the interface.

## Packaging and implementation

DeckCentered remains usable on its own. Larger features are packaged as
separately installable modules when that improves choice or maintenance;
separate packages are not required for every feature.

Implement incrementally:

1. Identify a concrete feature and its settings and controller requirements.
2. Introduce the smallest shared mechanism that serves it.
3. Add a second real consumer, including an external extension when practical,
   and refine the registration seam from both use cases.
4. Document and test the public interface before treating it as stable.

Reference addons can inform the design, but copying code requires checking the
relevant license and preserving any required attribution.
