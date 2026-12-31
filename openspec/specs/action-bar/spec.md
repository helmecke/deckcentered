# action-bar Specification

## Purpose

Keep the icons on the game's gamepad action bars readable on a small screen by leaving out the text that the game writes across them.

## Requirements

### Requirement: No macro names on the gamepad bars

The addon SHALL hide the names of macros on the regular slots of the game's four gamepad action bars, on every bar page. The same text of any other action on these slots SHALL be hidden too.

#### Scenario: Macro on a bar
- **WHEN** a macro is in a slot of a gamepad action bar
- **THEN** its icon is shown without its name

#### Scenario: Change the page
- **WHEN** the player turns to another bar page that holds macros
- **THEN** their names are not shown either

#### Scenario: Place a macro
- **WHEN** the player places a macro in a slot while names are hidden
- **THEN** its name is not shown

### Requirement: Everything else stays

The addon SHALL NOT change icons, stack counts, cooldowns, button prompts, what a button does, or the macros themselves. The mouse and keyboard action bars and the panel for editing the gamepad bars SHALL keep showing macro names.

#### Scenario: Stack count
- **WHEN** a slot shows a stack count while names are hidden
- **THEN** the count is still shown

#### Scenario: Mouse and keyboard bars
- **WHEN** the player uses the game's mouse and keyboard action bars
- **THEN** macro names appear on them as without the addon

#### Scenario: Part of the bars is missing
- **WHEN** the client lacks a bar, slot or label that the addon looks for
- **THEN** no error is raised and names on the remaining slots are hidden

### Requirement: Account-wide switch

The addon SHALL require DeckCentered and offer one switch on its own subpage of the DeckCentered settings. Hiding SHALL be on by default. The choice SHALL apply at once, also in combat, and persist account-wide.

#### Scenario: First use
- **WHEN** the addon runs for the first time
- **THEN** macro names are hidden on the gamepad action bars

#### Scenario: Turn it off
- **WHEN** the player turns the switch off
- **THEN** the names appear at once as the game shows them

#### Scenario: Another character
- **WHEN** the player turns the switch off and logs in with another character
- **THEN** it is off there too
