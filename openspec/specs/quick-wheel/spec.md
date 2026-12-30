# quick-wheel Specification

## Purpose

Give controller players one built-in wheel for the consumables, usable quest items, worn items with a use and addon windows they need often, reachable in and out of combat and openable on the page they want.

## Requirements

### Requirement: Quick wheel name

DeckCentered SHALL ship one built-in combat-safe wheel named "Quick wheel", in German "Schnellrad". Everything the player sees SHALL use that name, including the key binding, the settings and chat messages, and nothing SHALL call it "Custom".

#### Scenario: Look for the wheel
- **WHEN** the player looks at the key bindings, the settings or a chat message about the wheel in English or German
- **THEN** the wheel is called Quick wheel or Schnellrad

### Requirement: Page order

The Quick wheel SHALL rank consumables, quest items, equipment and addon windows in this order and open on the first one shown. Each further content shown SHALL be placed alternately after and before those placed so far, the second after. A content's pages SHALL stay together in reading order; paging SHALL wrap around. The equipment page exists only while something worn has a use, the window page only while a window is registered; empty item pages stay.

#### Scenario: Everything shown
- **WHEN** something worn has a use, a window is registered and the player opens the wheel
- **THEN** it opens on consumables with the second of four page dots lit
- **AND** the right shoulder turns to quest items and the left one to equipment

#### Scenario: Wrap around
- **WHEN** the player presses the left shoulder twice after opening the wheel with everything shown
- **THEN** it shows the addon windows

#### Scenario: Consumables switched off
- **WHEN** the consumables page is switched off, something worn has a use and a window is registered
- **THEN** the order is addon windows, quest items, equipment and the wheel opens on quest items

#### Scenario: Two quest item pages
- **WHEN** the quest items fill two pages and everything else is shown
- **THEN** the order is equipment, consumables, quest items 1/2, quest items 2/2, addon windows

#### Scenario: A content appears or disappears
- **WHEN** a content appears or disappears and the player opens the wheel again outside combat
- **THEN** the pages are placed anew by what is shown then

#### Scenario: No addon windows
- **WHEN** no addon has registered a window and the player opens the wheel
- **THEN** it has a consumables page and a quest item page and no addon window page

#### Scenario: No quest items
- **WHEN** the player carries no usable quest item and turns to the quest item page
- **THEN** the page says that there are no usable quest items and offers no action

#### Scenario: Nothing to show
- **WHEN** every item page is switched off or absent, no window is registered and the player opens the wheel
- **THEN** the wheel opens empty with a message and offers no action

### Requirement: One consumable per kind

The consumables page SHALL be a single page with one slot per kind, clockwise from the top: food, drink, health potion, mana potion, bandage, healthstone or mana gem, elixir or flask, scroll. Each kind SHALL always keep its slot, and the slot of a kind the player does not carry SHALL stay empty.

#### Scenario: Some kinds are missing
- **WHEN** the player carries only food, a health potion and a scroll
- **THEN** those three are in the first, third and eighth slot and the other five slots are empty

#### Scenario: A potion of neither kind
- **WHEN** the player's only potion restores neither health nor mana
- **THEN** both potion slots stay empty

#### Scenario: Healthstone and mana gem
- **WHEN** the player carries both a healthstone and a mana gem
- **THEN** the shared slot shows the healthstone

### Requirement: Consumables filed as other items

Healing and mana potions, rations, water and elixirs SHALL get their slots also where the game files them as other consumables (agent decision after review).

#### Scenario: A combat healing potion
- **WHEN** the player's only healing potion is a Combat Healing Potion
- **THEN** the health potion slot shows it

### Requirement: What a kind takes

Food SHALL be only what restores health, and a drink what restores mana alone. What restores both SHALL keep the slot of its own Food or Drink spell, otherwise food, whether it is eaten, drunk or used at once; potions stay potions. Mentioning or costing health SHALL NOT count as restoring it. These are agent decisions after review.

#### Scenario: Alcohol and tea
- **WHEN** the player carries bread, a bourbon, a Thistle Tea and a tea that restores only mana
- **THEN** the food slot shows the bread, the drink slot the mana tea, and neither the bourbon nor the Thistle Tea is offered

#### Scenario: Used at once
- **WHEN** the player's only item for the food slot is Night Dragon's Breath, which restores health and mana at once
- **THEN** the food slot shows it

#### Scenario: A potion that only mentions health
- **WHEN** the player carries a Dreamless Sleep Potion and a healing potion
- **THEN** the health potion slot shows the healing potion

### Requirement: Best consumable

Each slot SHALL show the best item of its kind among those whose required level the character meets; one of too high a level SHALL NOT appear. The first difference decides, in this order:

1. a healthstone before a mana gem
2. one the game reports as usable
3. one that works everywhere, before a battleground or zone item
4. one without a buff, among food and drinks
5. the higher item level
6. for bandages, the higher First Aid skill
7. a conjured one

#### Scenario: Several foods
- **WHEN** a level 30 character carries plain foods that require level 15, 25 and 35
- **THEN** the food slot shows the one that requires level 25

#### Scenario: Conjured and bought
- **WHEN** the player carries a conjured and a bought drink of the same item level
- **THEN** the drink slot shows the conjured one

#### Scenario: Buff food and drink
- **WHEN** the player carries plain food and buff food, and a plain drink and a buff tea
- **THEN** the food slot shows the plain food and the drink slot the plain drink

#### Scenario: An unusable bandage in a battleground
- **WHEN** the game reports the player's Heavy Runecloth Bandage as unusable and a Warsong Gulch Silk Bandage as usable
- **THEN** the bandage slot shows the Warsong Gulch bandage

### Requirement: Limited items and bandages

Items that work only in a battleground or in certain zones SHALL rank below every usable item of their kind that works everywhere, so that they show only when nothing usable else fills the slot. Bandages of the same item level SHALL rank by their strength. Both are agent decisions after review, placed in the one order under Best consumable.

#### Scenario: A battleground bandage
- **WHEN** the player carries a Heavy Mageweave Bandage and a Warsong Gulch Silk Bandage
- **THEN** the bandage slot shows the Heavy Mageweave Bandage
- **AND** with only the Warsong Gulch bandage, it shows that one

#### Scenario: Crafted bandages
- **WHEN** the player carries several crafted bandages of the same item level
- **THEN** the bandage slot shows the strongest

### Requirement: Usable quest items

The quest item pages SHALL show, by name, each quest item in the bags that has a use, and each carried item that a quest in the log offers for use, unless it can be equipped, also a watched quest under a collapsed header where the game answers for it. Items that only start a quest or are only handed in SHALL NOT appear. More than eight items SHALL continue on further quest item pages. An item shown here SHALL NOT also appear among the consumables.

#### Scenario: Mixed quest items
- **WHEN** the bags hold a quest item with a use, one that is only handed in and one that only starts a quest
- **THEN** the page shows only the first

#### Scenario: More than eight
- **WHEN** the player carries ten usable quest items
- **THEN** eight are on the first quest item page and two on the second

### Requirement: Equipment page

An equipment page, in German "Ausrüstung", SHALL hold every worn item that has a use, and SHALL exist only while there is one. The upper trinket SHALL take the first slot and the lower the second, each left empty without a use. Other worn items SHALL follow from the third slot in the order of their inventory slots. These are user decisions. An item that can be equipped SHALL NOT be among the consumables or quest items, also one a quest offers for use (lead decision).

#### Scenario: One usable trinket
- **WHEN** the lower trinket and the worn belt have a use and the upper trinket has none
- **THEN** the first slot is empty, the second holds the trinket and the third the belt

#### Scenario: Nothing worn has a use
- **WHEN** no worn item has a use
- **THEN** the wheel has no equipment page

#### Scenario: Equippable items in the bags
- **WHEN** an unworn trinket and an unworn quest weapon, each with a use, are in the bags, also ones a quest offers for use
- **THEN** no page of the wheel shows it

#### Scenario: More than eight
- **WHEN** more than eight worn items have a use
- **THEN** the page shows those of the first eight slots and no error occurs

### Requirement: A worn pick uses what it shows

What a slot of the equipment page shows SHALL be what a pick of it uses, and a pick SHALL NOT equip anything, also after gear changed in combat. Such a slot SHALL follow its inventory slot while the wheel is open. An empty inventory slot or an item without a use SHALL show greyed. Two identical trinkets SHALL each use their own. These are lead decisions.

#### Scenario: A weapon swapped in combat
- **WHEN** the player swaps a weapon with a use for another during combat
- **THEN** its slot shows the new weapon, greyed if that has no use
- **AND** a pick uses what is worn there, and the old weapon stays in the bags

#### Scenario: Two identical trinkets
- **WHEN** both trinket slots hold the same item and the player picks the second
- **THEN** the lower trinket is used

### Requirement: Use a picked item

Picking an item SHALL use exactly that item once, in and out of combat, under the game's own rules for range, target and cooldown. The wheel SHALL NOT grey out or block food and drink because of combat.

#### Scenario: Use a potion in combat
- **WHEN** the player aims at a health potion in combat and lets the stick return to center
- **THEN** the wheel closes and the game attempts to use that potion once

#### Scenario: Food in combat
- **WHEN** the player picks food in combat
- **THEN** the wheel closes and the game itself refuses it

### Requirement: Item changes

Outside combat, the wheel SHALL show the current bag contents each time it opens. While it is open, its items SHALL keep their slots; changes SHALL apply after it closes. Changes during combat SHALL apply when the fight ends.

#### Scenario: Loot outside combat
- **WHEN** the player loots a better potion outside combat and then opens the wheel
- **THEN** the better potion is in the health potion slot

#### Scenario: Bags change while the wheel is open
- **WHEN** an item arrives in the bags while the wheel is open outside combat
- **THEN** the wheel stays open with the same page, items and aim, and shows the change at its next opening

#### Scenario: Change gear
- **WHEN** the player equips a trinket with a use outside combat and then opens the wheel
- **THEN** the equipment page holds it

#### Scenario: Loot during combat
- **WHEN** the player loots a usable quest item during combat
- **THEN** it appears on the wheel after the fight

### Requirement: Count and cooldown

Each bag item on the wheel SHALL show how many the player carries, counting charges, and any running cooldown. A worn item SHALL show its cooldown and no count. Both SHALL stay current while the wheel is open, in and out of combat. An item that has run out SHALL keep its slot, show 0 and appear greyed. If the game withholds a detail, the wheel SHALL omit it and keep the item pickable.

#### Scenario: Potion on cooldown
- **WHEN** the player opens the wheel while a carried potion is on cooldown
- **THEN** its icon shows its count and the running cooldown

#### Scenario: Last one used in combat
- **WHEN** the player uses their last bandage in combat and opens the wheel again during that fight
- **THEN** the bandage keeps its slot, greyed, with the count 0

#### Scenario: The game withholds a cooldown
- **WHEN** the game does not reveal an item's cooldown during combat
- **THEN** the icon shows no cooldown, no error occurs and the item can still be picked

#### Scenario: A worn trinket on cooldown
- **WHEN** the player opens the equipment page while a trinket is on cooldown
- **THEN** its icon shows the running cooldown and no count

#### Scenario: Other entries
- **WHEN** a page shows addon windows
- **THEN** their icons show neither count nor cooldown

### Requirement: Addon window page

A public registry SHALL accept opt-in window entries with a unique ID, display title, icon and open callback. The Quick wheel SHALL list all registered windows, and only those, alphabetically by title on the addon window page.

#### Scenario: Two addons opt in
- **WHEN** two independent addons register windows in reverse alphabetical order and the player opens the addon window page
- **THEN** both windows appear once in alphabetical order
- **AND** selecting one opens just that addon's registered window

### Requirement: Key binding

DeckCentered SHALL offer the Quick wheel as a WoW key binding that starts unbound and accepts a keyboard or controller control. Pressing it in eligible gameplay SHALL open the wheel on its start page without waiting for release; pressing it again SHALL close the wheel. It SHALL NOT add keyboard or mouse selection. A key the player assigned before the rename SHALL keep working.

#### Scenario: Assign either type of control
- **WHEN** the player assigns a keyboard key or controller button and presses it with a controller available for selection
- **THEN** the wheel opens on the press and selection remains controller-only

#### Scenario: No player assignment
- **WHEN** the player has not assigned the binding
- **THEN** no keyboard or controller control is reserved for the wheel by default

#### Scenario: Key assigned to the Custom wheel
- **WHEN** a player who had assigned a key to the Custom wheel updates DeckCentered and presses it
- **THEN** the Quick wheel opens

### Requirement: Wheel macro

DeckCentered SHALL offer a click target for a player-created macro in a native gamepad crossbar slot that opens the wheel on its start page and closes an open one, under the same rules for controller, combat and focus as the key binding. The macro target of the Custom wheel SHALL keep working the same way. DeckCentered SHALL NOT create or modify any macro, action-bar slot or saved binding.

#### Scenario: Activate and release a crossbar slot
- **WHEN** the player activates the slot with the macro during eligible gameplay, in or out of combat
- **THEN** the wheel opens once
- **AND** releasing the control neither closes the wheel nor activates an entry
- **AND** a later press of the macro or the key binding closes the open wheel

#### Scenario: Launch is ineligible
- **WHEN** the slot is activated while another UI owns input or without a usable controller
- **THEN** no usable wheel opens and the request is not replayed later

#### Scenario: Macro from before the rename
- **WHEN** the player activates a macro made for the Custom wheel
- **THEN** the Quick wheel opens on its start page

### Requirement: Page macros

DeckCentered SHALL offer one macro click target each for the consumables, quest items, equipment and addon windows, in and out of combat. It SHALL open the wheel on the first page of that content, and the shoulders SHALL still reach every page. With the wheel open on other content it SHALL turn to its page without a pick; with the wheel open on its own content it SHALL close the wheel. A target SHALL keep its meaning when pages are added, switched off or reordered.

#### Scenario: Start on quest items
- **WHEN** the player activates the quest item macro with the wheel closed, in or out of combat
- **THEN** the wheel opens on the first quest item page and the left shoulder turns to consumables

#### Scenario: Switch while open
- **WHEN** the wheel shows consumables with an entry aimed and the player activates the quest item macro
- **THEN** the wheel stays open, shows quest items with no aim and uses nothing

#### Scenario: Close from its own page
- **WHEN** the wheel shows the first or a further quest item page and the player activates the quest item macro
- **THEN** the wheel closes without a pick

#### Scenario: Another wheel is open
- **WHEN** a different DeckCentered wheel is open and the player activates the consumables macro
- **THEN** that wheel closes without a pick and the Quick wheel opens on consumables

#### Scenario: The Quick wheel was hidden in combat
- **WHEN** the Quick wheel became invisible in combat because another UI had the input, that UI has closed, and the player activates a page macro
- **THEN** a macro for another page than the hidden one shows the wheel on its page
- **AND** a macro for the hidden page releases the hidden wheel, so that its next activation shows it (agent decision after review: the game does not let the wheel open again in that press)

### Requirement: Macro of a missing page

A page macro whose page does not exist, because it is switched off, nothing worn has a use or no window is registered, SHALL open nothing, leave an open wheel unchanged and tell the player why in chat.

#### Scenario: Page switched off
- **WHEN** the quest item page is switched off and the player activates its macro
- **THEN** no wheel opens and a chat message says that the page is switched off

#### Scenario: Nothing worn to use
- **WHEN** the equipment page is switched on, no worn item has a use and the player activates its macro
- **THEN** no wheel opens and a chat message says that nothing worn has a use

#### Scenario: No windows registered
- **WHEN** no window is registered and the player activates the addon window macro
- **THEN** no wheel opens and a chat message says that no addon windows are registered

### Requirement: Page switches

The settings SHALL offer one switch each for the consumables page, the quest item page and the equipment page. All SHALL be on by default and be saved for all characters. A change outside combat SHALL apply at the next opening of the wheel, and a change that arrives during combat after the fight.

#### Scenario: Switch off a page
- **WHEN** the player switches the consumables page off and opens the wheel
- **THEN** the wheel opens on quest items, its start page then, and has no consumables page

#### Scenario: Another character
- **WHEN** the player switches a page off and logs in with another character
- **THEN** the page is off there too
