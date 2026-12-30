## MODIFIED Requirements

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

### Requirement: Page switches

The settings SHALL offer one switch each for the consumables page, the quest item page and the equipment page. All SHALL be on by default and be saved for all characters. A change outside combat SHALL apply at the next opening of the wheel, and a change that arrives during combat after the fight.

#### Scenario: Switch off a page
- **WHEN** the player switches the consumables page off and opens the wheel
- **THEN** the wheel opens on quest items, its start page then, and has no consumables page

#### Scenario: Another character
- **WHEN** the player switches a page off and logs in with another character
- **THEN** the page is off there too
