# settings-navigation Specification

## Purpose

Provide a single controller- and mouse-accessible window organized by what the player wants to adjust.

## Requirements

### Requirement: Categories and source attribution

DeckCentered SHALL open the same window through `/dc` and the AddOns settings launcher. It SHALL keep General on the right-side tab rail and only show additional tabs with content.

#### Scenario: No extensions
- **WHEN** the player opens the window without registered settings
- **THEN** General is the only tab and the window takes no controller bindings

#### Scenario: Shared categories
- **WHEN** providers contribute `display` settings and settings with unrecognized categories
- **THEN** Display contains the former and Extensions contains the latter
- **AND** the focused setting identifies its provider

### Requirement: Navigable switches

The window SHALL support shoulder-button tab selection, vertical D-pad movement, confirmation of the highlighted switch, controller close and mouse access.

#### Scenario: Change one setting
- **WHEN** the player switches to Display, moves down to 12-hour format and confirms
- **THEN** the highlighted switch changes the format without changing clock visibility
- **AND** moving up highlights Show clock

#### Scenario: Longer lists
- **WHEN** a player moves past the last visible row using the D-pad or mouse wheel
- **THEN** the window brings the next row into view and the player can activate it

### Requirement: Local input ownership

DeckCentered SHALL use temporary input only while its multi-tab window is eligible in gamepad mode. It SHALL yield to native UI focus, dialogs, combat and competing bindings without modifying saved bindings or joining the native focus stack.

#### Scenario: Interruption
- **WHEN** a native window takes focus or combat begins
- **THEN** settings stop accepting controller actions and hide their active prompts

#### Scenario: Return to gameplay
- **WHEN** the player closes the settings window
- **THEN** the window releases its temporary controls and normal gameplay input resumes
