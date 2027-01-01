# addon-family Specification

## Purpose

Let players recognize the DeckCentered core and its modules as one family, know which addons need the core, and rely on their switches and their behavior with missing parts being the same everywhere.

## Requirements

### Requirement: Recognizable family

The core and its modules SHALL appear in the game's AddOns list under one DeckCentered group, each with an icon from the game's art. Module titles SHALL read "DeckCentered: <Module>", and the DeckCentered settings SHALL name a module's subpage by <Module> alone. The settings SHALL show the DeckCentered entry expanded, with its subpages visible.

#### Scenario: Look at the AddOns list
- **WHEN** DeckCentered, DeckCentered_Party and DeckCentered_Tooltip are installed
- **THEN** the modules "DeckCentered: Party" and "DeckCentered: Tooltip" are listed under DeckCentered

#### Scenario: Focus a module setting
- **WHEN** the player looks for a module's switch in the DeckCentered settings
- **THEN** it is on the subpage that carries the module's name without the "DeckCentered: " prefix

### Requirement: Modules require the core

Each module SHALL declare DeckCentered as a required dependency and SHALL keep its saved preferences under the same SavedVariables names, slash commands and provider IDs as before the rename.

#### Scenario: Core disabled
- **WHEN** the player disables DeckCentered
- **THEN** the game does not load the modules

### Requirement: Examples stay optional

The example addons SHALL remain usable without DeckCentered, and their titles and group SHALL mark them as DeckCentered examples.

#### Scenario: Example without the core
- **WHEN** an example addon is enabled and DeckCentered is not
- **THEN** the example loads and works on its own

### Requirement: Switches

Each module SHALL offer a switch for its improvement on its subpage of the DeckCentered settings. Every switch for an improvement of a module or the core SHALL be on by default and persist account-wide. A change SHALL apply without a reload; what the game restricts in combat SHALL apply when the fight ends.

#### Scenario: First use
- **WHEN** a module or a new switch runs for the first time
- **THEN** its improvement is on

#### Scenario: Another character
- **WHEN** the player turns a switch off and logs in with another character
- **THEN** it is off there too

### Requirement: Missing parts

Where the client or another addon lacks a part that the core or a module draws from or changes, what needs that part SHALL be left as without DeckCentered, unless a capability states what is shown instead. The rest SHALL keep working and no error SHALL be raised.

#### Scenario: A game update removes a part
- **WHEN** the client lacks a frame, picture, sound, word or function that one feature needs
- **THEN** no Lua error occurs and every other feature works
