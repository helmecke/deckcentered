# settings-navigation Specification

## Purpose

Let players find and change every DeckCentered option in the game's own Settings panel, by controller or mouse, with one subpage per provider.

## Requirements

### Requirement: Native settings pages

DeckCentered SHALL have one entry in the AddOns list of the game's Settings panel. Its main page SHALL show only a short introduction. The core's Quick wheel options and each registered provider SHALL have their own subpage, named after the wheel or the provider, with its options in registration order.

#### Scenario: Core alone
- **WHEN** the player opens the DeckCentered entry and no other addon has registered
- **THEN** the page explains what DeckCentered is, and the only subpage is the Quick wheel's

#### Scenario: Several providers
- **WHEN** Party Frames and Tooltip have registered
- **THEN** each has its own subpage under DeckCentered containing only its own options

#### Scenario: Late registration
- **WHEN** a provider registers after the player has already opened Settings
- **THEN** its subpage becomes available without a reload

### Requirement: Opening the settings

`/dc` SHALL open the Settings panel at the DeckCentered page. During combat it SHALL open nothing and tell the player in chat that settings are available after combat. DeckCentered SHALL NOT open its settings through a Menu gesture or an entry in Blizzard's gamepad wheel.

#### Scenario: Outside combat
- **WHEN** the player enters `/dc` outside combat
- **THEN** the Settings panel opens at the DeckCentered page

#### Scenario: During combat
- **WHEN** the player enters `/dc` during combat
- **THEN** a chat message explains why nothing opened, and the settings do not open later on their own

#### Scenario: Menu pressed twice
- **WHEN** the player presses Menu twice in quick succession
- **THEN** both presses reach WoW and DeckCentered does nothing

### Requirement: Native controls

Options SHALL use the Settings panel's own controls, so that its mouse, controller, search and tooltip behavior applies. DeckCentered SHALL NOT take controller input of its own for its settings.

#### Scenario: Controls by kind of option
- **WHEN** a subpage has a switch, a choice, a number and a reset
- **THEN** they appear as a checkbox, a dropdown, a slider and a button

#### Scenario: Value changed elsewhere
- **WHEN** a provider's preference changes outside the Settings panel, such as through `/deckclock`
- **THEN** the control shows the current value the next time the page is opened

### Requirement: Options without effect

An option that currently has no effect because of another option SHALL stay visible but be unchangeable and greyed out the way the Settings panel greys out its own options; a reset button is greyed out while its row label stays bright. A dependent option SHALL be indented as the Settings panel indents it: one level, however long the chain of dependencies. Its saved value SHALL be kept.

#### Scenario: Main switch off
- **WHEN** the player switches the party frames off
- **THEN** the aura switch, the layout and both positions are greyed out at once
- **AND** switching the frames on again makes them changeable with their former values

#### Scenario: Unselected layout
- **WHEN** the party frames are on and the layout is Row
- **THEN** the row position can be changed and the column position is greyed out
- **AND** choosing Column reverses this at once

### Requirement: Restoring defaults

The Settings panel's Defaults function SHALL restore every DeckCentered option with a known default and leave the others unchanged.

#### Scenario: Restore a subpage
- **WHEN** the player restores the defaults of the Tooltip subpage
- **THEN** placing world tooltips is switched on and returns to its default anchor and distances

#### Scenario: Provider without defaults
- **WHEN** the player restores defaults and a provider registered a switch without a default
- **THEN** that switch keeps its value
