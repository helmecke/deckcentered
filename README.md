# DeckCentered

DeckCentered adds a shared addon wheel to World of Warcraft Forever and a place
for the options of its modules in the game's own Settings.

It is the core of a small family. Each module has its own folder, requires
DeckCentered and appears under it in the AddOns list:

- [DeckCentered: Action Bar](DeckCentered_ActionBar/README.md): gamepad action bars without macro names.
- [DeckCentered: Five Second Rule](DeckCentered_FiveSecondRule/README.md): the pause in Spirit regeneration on the mana bar.
- [DeckCentered: Minimap](DeckCentered_Minimap/README.md): experience as a ring around the minimap, and an addon list for controllers.
- [DeckCentered: Party](DeckCentered_Party/README.md): cast friendly spells on party members.
- [DeckCentered: Party Frames](DeckCentered_PartyFrames/README.md): classic party frames under the Gamepad UI.
- [DeckCentered: Questie](DeckCentered_Questie/README.md): Questie's My Journey window by controller.
- [DeckCentered: Tooltip](DeckCentered_Tooltip/README.md): choose where world tooltips appear.

## What it does

- Gives the Quick wheel, each module and each participating addon their own settings subpage under **AddOns > DeckCentered**, built from the game's own checkboxes, dropdowns and sliders.
- Puts the best consumable of each kind and your usable quest items on the **Quick wheel**, also in combat, followed by the windows of opted-in addons in alphabetical order.
- Lets addons register their own wheels that work in combat and can cast, use items, run macros or target party members.
- With the optional [DeckCentered: Party](DeckCentered_Party/README.md), casts a friendly spell from your gamepad bars on a party member with one press and one flick.

## How to use the addon

1. Install the `DeckCentered` folder as `.../_forever_/Interface/AddOns/DeckCentered/` and enable it in the AddOns list.
2. Outside combat, type `/dc`, or open the game menu, choose **Options** and select **DeckCentered** under **AddOns**. The main page introduces the addon. The **Quick wheel** subpage below it switches the wheel's item pages and sounds, and each installed module has its own subpage beside it.
3. Change options with the game's usual mouse or controller controls. A greyed out option has no effect at the moment, usually because the option it is indented under is off. Its value is kept.
4. The **Defaults** button of a subpage restores the options that have a default.

In combat `/dc` opens nothing and says so in chat. Closing Settings returns you
to the game menu.

**Removed shortcuts:** DeckCentered no longer has its own settings window. The
Menu double tap and the **DeckCentered** entry in Blizzard's gamepad wheel are
gone with it; use `/dc` or the path above.

### Use the Quick wheel

The Quick wheel (German: **Schnellrad**) opens where WoW shows its main gamepad radial, with room for the
wheel on smaller displays. With more than one page, the current page's title shows
where Blizzard's menu says "Main Menu", with page dots and shoulder prompts below
it as there. The wheel shows no aim or close hints: aim and
release to pick, **B** to cancel.

1. In WoW's Keybindings, under AddOns, assign **DeckCentered: Open Quick wheel** to a controller button or keyboard key. It starts unbound.
2. With a controller connected, press your binding to open the Quick wheel, in or out of combat. It opens on consumables, in the middle of its pages.
3. Use the shoulders to page. Aim with the right stick and let it return to center to use the highlighted item or open the highlighted window. Use **B** or press the launcher again to cancel. Release of the launcher alone does nothing.

Avoid assigning the launcher to a shoulder you want to use for paging: the
launcher takes precedence on that binding. Keyboard and mouse do not select
wheel entries.

#### The pages

The wheel opens on the first of consumables, quest items, equipment and addon
windows that it shows. The others lie after and before it in turn, so that no
page is far either way: with all four that is equipment, **consumables**, quest
items, addon windows. With consumables switched off it is addon windows,
**quest items**, equipment. More than one page of quest items or windows stays
together, and the shoulders wrap around at both ends.

**Consumables** is one page with a fixed direction for each kind, clockwise from
the top: food, drink, health potion, mana potion, bandage, healthstone or mana
gem, elixir or flask, scroll. A kind you do not carry leaves its slot empty.

Food is what restores health by eating, a drink what restores mana. What
restores both keeps the slot of its own food or drink, and otherwise counts as
food. Alcohol, Thistle Tea, Deviate Fish and the like restore neither and get no
slot. Potions, rations, water and elixirs count also where the game files them as
other consumables.

Each slot holds the best item of its kind that your level allows. An item the
game reports as unusable ranks below the others. Among usable ones, an item that
works only in a battleground or in certain zones ranks below those that work
everywhere, and food or drink that also gives a buff ranks below plain. Then the
higher item level wins; bandages of one level go by the First Aid skill they ask
for, and between otherwise equal items a conjured one comes first. A healthstone
comes before a mana gem. A potion counts only if it says it restores health or mana; one
that restores both counts as a health potion.

**Quest items** lists, by name, the quest items in your bags that have a use and
the items a quest in your log offers for use. A quest under a collapsed header of
your log may be missed, unless you watch it. Items that only start a quest or
are only handed in do not appear. More than eight continue on further pages, and
an item listed here is not also among the consumables.

**Equipment** (German: **Ausrüstung**) is there while something you wear has a
use. The upper trinket always has the first direction and the lower one the
second; a trinket without a use leaves its direction empty. Other worn items
with a use follow. Picking one uses what is in that inventory slot and never
equips anything, also after you swapped weapons in a fight: the wheel draws what
the slot holds then, greyed if that has no use. Worn items show their cooldown.
Gear you are not wearing shows nowhere on the wheel, even for a quest, so that a
pick never equips it; put it on and it is here.

**Addon windows** is there once an addon has registered one. Windows appear
automatically when their addons opt in, and a greyed entry is disabled by its
addon.

The wheel shows what is in your bags when you open it outside combat. While it
is open its items keep their slots, and changes show after you close it. In a
fight the pages stay as they were; loot shows once the fight ends. Picking an
item uses it under the game's own rules, so the game refuses food and drink in
a fight as usual.

The **Quick wheel** subpage (`/dc`) has a switch each for the consumables, quest
item and equipment pages, and **Wheel sounds** for all wheels of DeckCentered and
its addons, which sound like the game's radial. All start on and apply to all
your characters. A page
switched off leaves the wheel, and its macro says so in chat; a change made
during a fight applies when it ends. With no item page and no addon window, the
wheel opens empty.

Each item from your bags shows how many you carry, counting charges, and any running cooldown,
and both stay current while the wheel is open. An item that runs out keeps its
slot, greyed with the count 0, until the wheel reads your bags again.

#### In combat

The Quick wheel, and wheels that addons register for combat, stay open when a fight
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

Once that dialog is gone, a page macro for another page than the hidden Quick
wheel's shows it there again. The macro for its own page releases it, and the
next press shows it.

#### The stick setting

While the Quick wheel or an addon's combat wheel is open, DeckCentered switches the game's
`GamePadStickAxisButtons` setting on, so that letting go of the stick can pick,
and restores your value when the wheel closes. If the game exits or reloads
first, it is restored at the next login. DeckCentered changes no other game
setting.

#### Launch from a controller action-bar slot

If a controller button already triggers a native crossbar slot, such as D-pad
Right, create a macro in WoW with this single line:

```text
/click DeckCenteredQuickWheel Macro
```

A macro made before the wheel was renamed, with
`/click DeckCenteredCustomWheelLauncher Macro`, keeps working.

Place the macro in the desired crossbar slot. Press its controller button in
gameplay to open the Quick wheel, then press it again to cancel. Releasing the controller
button does nothing. A controller is still required to select an entry.
DeckCentered leaves your macros, action bars, and keybindings for you to manage.

#### Start on a certain page

That macro, like your binding, opens the Quick wheel on its start page. To start
on a certain content, make a macro with one of these lines instead:

| Macro | Starts on |
| --- | --- |
| `/click DeckCenteredQuickWheelConsumables Macro` | Consumables |
| `/click DeckCenteredQuickWheelQuestItems Macro` | Quest items |
| `/click DeckCenteredQuickWheelEquipment Macro` | Equipment |
| `/click DeckCenteredQuickWheelAddonWindows Macro` | Addon windows |

The shoulders still reach every page. With the Quick wheel open on something
else, such a macro turns to its page without picking; on its own page it closes
the wheel. If the page does not exist, because it is switched off or no addon has
registered a window, the macro opens nothing and says why in chat.

To try the examples, install `examples/DeckWheelExample`, `examples/DeckNotes`
and `examples/DeckStatus` as separate folders under `Interface/AddOns` and
restart WoW. With only DeckCentered and Deck Wheel Example enabled, the Quick
wheel has no addon window page, and that page's macro says that no addon windows
are registered. `/deckwheel` opens its own
two-group wheel, with ten entries split across the first two pages. The example
also registers a combat wheel: assign **Deck Wheel Example: combat wheel** in
Keybindings, or use `/click DeckCenteredWheel_DeckWheelExample Macro`. Enable
Deck Notes and Deck Status and check that the Quick wheel lists both in that order.
With DeckCentered disabled, `/decknotes` and `/deckstatus` still open their
own windows, and `/deckwheel 1` runs a standalone example action.

## Cast on party members with DeckCentered: Party

Install `DeckCentered_Party` as a separate `Interface/AddOns/DeckCentered_Party` folder
beside DeckCentered. In a party, pressing a spell on Blizzard's gamepad action
bars that can go on a party member, such as a heal, buff, dispel or
resurrection, opens a wheel of the party instead of casting. Aim with the right
stick and let go to cast it on that member; your target stays. Members the spell
cannot reach are greyed out, and letting go on one casts nothing, with
[an exception in combat](DeckCentered_Party/README.md#what-it-does). The same press
again, or **B**, cancels, and another friendly spell switches to that one.

Solo, in a raid, with a party member or their pet already targeted, or with an
enemy targeted for a spell that can also harm, the press casts as usual. It is
on by default for all characters; turn it off on the **Party**
subpage (`/dc`).

Do not combine it with ControllerForever's **Open on a Friendly Spell** option:
both react to the same presses. See [the module's README](DeckCentered_Party/README.md).

## Classic party frames with DeckCentered: Party Frames

Install `DeckCentered_PartyFrames` as a separate
`Interface/AddOns/DeckCentered_PartyFrames` folder beside DeckCentered. With the
Gamepad UI on, the other party members get Blizzard's portrait frames instead of
the raid-style ones, in a row near the bottom or, if you choose, a column at the
bottom left. Each frame's health bar also shows the incoming heals the game
reports, yours first, then any absorb shield, and the frame shows your own buffs and the debuffs you can
remove on that member, and Weakened Soul or now and then another short debuff a player cast. A frame is faded while its member is out of range or in
another phase, and marks on the portrait show ready check answers, an incoming
resurrection or summon and whether an enemy is attacking the member. Icons show
the group leader and each member's role, and the game's option **Replace Player
Frame Portraits** turns the portraits into class icons. All of this
is on by default for all characters; the switches, the layout and each layout's
position are on the **Party Frames** subpage.

Party targeting with the D-pad still reaches yourself and pets, though they get
no frame. See [the module's README](DeckCentered_PartyFrames/README.md) for its
limits.

## Place world tooltips with DeckCentered: Tooltip

Install `DeckCentered_Tooltip` as a separate
`Interface/AddOns/DeckCentered_Tooltip` folder beside DeckCentered. The game's
own tooltip of a unit or object in the world then appears near the top of the
screen, or wherever you set it. Its switch and position are on the **Tooltip**
subpage. See [the module's README](DeckCentered_Tooltip/README.md).

## Experience ring and addon list with DeckCentered: Minimap

Install `DeckCentered_Minimap` as a separate
`Interface/AddOns/DeckCentered_Minimap` folder beside DeckCentered. A thin gold
ring around the minimap shows your experience and rested experience, and takes
the place of the game's experience bar; a tracked reputation keeps its bar.
There is no ring at the maximum level or with experience gain off.

With a controller, **Addons** below Clock on the gamepad radial opens a list of
the addons in the game's addon drawer: the D-pad moves, **A** opens the addon as
a left click does and **B** closes the list. Addon icons that the drawer can open
leave the minimap. All of it is on by default for all characters; the
**Minimap** subpage (`/dc`) has a switch each for the ring, the
addon list and the icons.

Do not combine it with ControllerForever's **XP Ring**: both draw in the same
place and hide the same bar. The same goes for other addons that collect minimap
icons. See [the module's README](DeckCentered_Minimap/README.md).

## The five second rule with DeckCentered: Five Second Rule

Install `DeckCentered_FiveSecondRule` as a separate
`Interface/AddOns/DeckCentered_FiveSecondRule` folder beside DeckCentered. After
a spell that costs mana, the cast bar's marker crosses the mana bar of the game's
player frame in the five seconds during which Spirit regenerates no mana. It
needs that frame: with another addon's player frame in its place there is no
marker. It is on by default for all characters; turn it off on the
**Five Second Rule** subpage (`/dc`). See
[the module's README](DeckCentered_FiveSecondRule/README.md).

## Hide macro names with DeckCentered: Action Bar

Install `DeckCentered_ActionBar` as a separate
`Interface/AddOns/DeckCentered_ActionBar` folder beside DeckCentered. The names
that the game writes across macro icons disappear from the gamepad action bars;
the mouse and keyboard bars keep theirs. It is on by default for all characters;
turn it off on the **Action Bar** subpage (`/dc`). See
[the module's README](DeckCentered_ActionBar/README.md).

## Updating from DeckParty or DeckTooltip

The modules were renamed. With the game closed, delete the old `DeckParty` and
`DeckTooltip` folders from `Interface/AddOns`. To keep your settings, copy
`DeckParty.lua` to `DeckCentered_Party.lua` and `DeckTooltip.lua` to
`DeckCentered_Tooltip.lua` in
`_forever_/WTF/Account/<account>/SavedVariables/`.

## Try the optional clock

Install `examples/DeckClock` as a separate `Interface/AddOns/DeckClock` folder.
Restart the client after adding a folder. With both addons enabled:

1. Type `/dc` outside combat and select the **DeckClock** subpage. Switch **Show clock** and **12-hour format**.
2. With the clock shown, choose another **Clock — Anchor** and move the insets. An inset is greyed out on a centered axis. **Clock — Reset placement** returns the clock to top center, 8 px down.
3. Close Settings, type `/deckclock`, reopen the subpage and check that the switch matches the clock.
4. Use `/reload` and check that visibility, format and placement were saved.
5. With only DeckClock enabled, the chosen placement and `/deckclock` still work. With only DeckCentered enabled, its only subpage is **Quick wheel**.

## Questions

In Forever, `/deckclock` and persistence after `/reload` have been confirmed.
The settings subpages are new and have not yet been tried in the game: they are
checked against Forever's interface source and simulated tests.
The manifest targets Forever interface `16001`.

## For addon authors

Use the [experimental v1 provider contract](DEVELOPMENT.md#settings-providers-v1)
to add switches, choices, sliders or screen placement to a settings subpage
while keeping your addon's own preferences and behavior.
[DeckClock](examples/DeckClock/DeckClock.lua) is a working example.
Use the [wheel and window contracts](DEVELOPMENT.md#controller-wheels-v1) for
an addon-owned controller wheel or to opt a window into the Quick wheel.
See the [development guide](DEVELOPMENT.md) for build checks and in-game tests,
and [Architecture](ARCHITECTURE.md) for design decisions.

## License

[MIT](LICENSE). Parts of the wheel code derive from ImprovedForever; see [its notice](DeckCentered/IMPROVEDFOREVER-MIT.txt).
