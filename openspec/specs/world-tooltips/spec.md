# world-tooltips Specification

## Purpose

Let a Steam Deck player have the game's world inspection tooltip where it reads well, without changing it or how units and objects are inspected.

## Requirements

### Requirement: Follow native world inspection

The addon SHALL place the game's tooltip of world units and objects, following the game's mouse and controller inspection, wherever the game would have put it. Every other tooltip, that of loot lying in the world among them, SHALL stay where the game puts it.

#### Scenario: Inspect a world subject
- **WHEN** mouse hover or controller inspection produces the game's tooltip for a world unit or object
- **THEN** it appears at the chosen place without changing the player's target or input bindings

#### Scenario: Inspection ends with a target still selected
- **WHEN** the world tooltip is dismissed while a target is still selected
- **THEN** it goes as the game's does and the selected target does not keep it

#### Scenario: World inspection gives way to a UI tooltip
- **WHEN** the shared tooltip is used for a unit frame, party frame, item, spell, menu or other part of the interface
- **THEN** that tooltip appears where the game puts it

### Requirement: Top-center placement

The addon SHALL default to a top-center anchor with an inset below the default top HUD. It SHALL honor account-wide overrides of anchor and insets and apply a change at once, without changing a saved position to fit the screen.

#### Scenario: First use
- **WHEN** the addon runs with DeckCentered and no saved settings
- **THEN** placing is on and world tooltips appear at the top-center default

#### Scenario: Display changes with a saved inset
- **WHEN** a resolution or UI scale change reduces the space available at the saved position
- **THEN** the tooltip stays on the screen and the saved setting is kept

### Requirement: DeckCentered controls

The addon SHALL require DeckCentered and offer its opt-out and placement controls on its own subpage of the DeckCentered settings, using its own saved values. It SHALL have no settings entry outside DeckCentered.

#### Scenario: Adjust and reset placement
- **WHEN** the player changes an anchor or inset on the Tooltip subpage
- **THEN** the addon applies and saves the placement
- **AND** resetting placement restores the top-center default

#### Scenario: Look for a separate page
- **WHEN** the player opens Options → AddOns
- **THEN** the tooltip page appears only under DeckCentered

### Requirement: The game's own tooltip

The addon SHALL leave the tooltip of a world unit or object as the game shows it, its text, lines, size and fade, and change only where it appears. It SHALL appear there from its first frame, keep that place when its content changes and while it fades, and be on the screen at every anchor (`screen-placement`).

#### Scenario: Content changes
- **WHEN** the game adds or changes lines of the shown world tooltip
- **THEN** it grows or shrinks at the chosen anchor and does not move to the game's place

#### Scenario: Look away from a subject
- **WHEN** inspection ends and the game fades its world tooltip
- **THEN** it fades as the game's does, at the chosen place

#### Scenario: The client keeps something back
- **WHEN** the game keeps from addons what kind of tooltip it shows, or lacks a part needed to move it
- **THEN** the tooltip stays where the game puts it and no error occurs

### Requirement: Account-wide switch

The player SHALL be able to switch the placing off (`addon-family`) without removing the package or changing other addons' settings. While it is off, the game places its world tooltip, as set in its Edit Mode.

#### Scenario: Switch off while a world tooltip shows
- **WHEN** the player turns the switch off while a world tooltip shows
- **THEN** it returns to the game's place, and the switch stays off after a reload
