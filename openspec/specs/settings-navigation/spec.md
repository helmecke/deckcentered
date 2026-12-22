# settings-navigation Specification

## Purpose

Provide a single controller- and mouse-accessible window organized by what the player wants to adjust.

## Requirements

### Requirement: Categories and source attribution

DeckCentered SHALL open the same window through `/dc`, the AddOns settings launcher and an eligible Menu double tap. It SHALL keep General on the right-side tab rail and only show additional tabs with content.

#### Scenario: Native gamepad wheel shortcut
- **WHEN** the player aims at DeckCentered Settings on the native wheel's right-hand page and releases the stick outside combat
- **THEN** DeckCentered opens the same settings window after the native wheel dismisses and releases its bindings
- **AND** the shortcut uses an empty wedge, leaving the first available wedge free for Questie Forever Gamepad
- **AND** the account-wide shortcut is enabled by default and can be disabled in General

#### Scenario: No spare wedge
- **WHEN** the right-hand page has fewer than two empty wedges
- **THEN** DeckCentered leaves the page alone and its other settings launchers remain available

#### Scenario: No extensions
- **WHEN** the player opens the window without registered extension settings
- **THEN** General is the only tab and the player can operate the built-in gesture switch and close the window with the controller
- **AND** there are no tab-switch prompts or tab-switch bindings

#### Scenario: Shared categories
- **WHEN** providers contribute `display` settings and settings with unrecognized categories
- **THEN** Display contains the former and Extensions contains the latter
- **AND** the focused setting identifies its provider

### Requirement: Navigable settings

The window SHALL support shoulder-button tab selection, vertical D-pad movement, confirmation of the highlighted setting, controller close and mouse access.

#### Scenario: Change one setting
- **WHEN** the player switches to Display, moves down to 12-hour format and confirms
- **THEN** the highlighted switch changes the format without changing clock visibility
- **AND** moving up highlights Show clock

#### Scenario: Longer lists
- **WHEN** a player moves past the last visible row using the D-pad or mouse wheel
- **THEN** the window brings the next row into view and the player can activate it

### Requirement: Settings window fits when opened

When opening from a closed state, DeckCentered SHALL center the settings window and fit it to the available UI area, reserving room for the right-side tabs.

#### Scenario: Reopen after dragging
- **WHEN** the player moves the settings window, closes it and opens it again
- **THEN** the window opens centered

#### Scenario: Limited vertical space
- **WHEN** the window opens with too little space for its usual number of rows
- **THEN** it displays fewer rows while keeping category tabs accessible
- **AND** if no row fits, mouse or controller input cannot activate a hidden setting

### Requirement: Local input ownership

DeckCentered SHALL use temporary navigation input only while its visible settings window has usable settings and is eligible in gamepad mode. It SHALL yield to native UI focus, dialogs, combat and competing bindings without modifying saved bindings or joining the native focus stack. Observing Menu presses SHALL NOT require taking ownership of the Menu binding.

#### Scenario: Interruption
- **WHEN** a native window takes focus or combat begins
- **THEN** settings stop accepting controller actions and hide their active prompts

#### Scenario: Return to gameplay
- **WHEN** the player closes the settings window
- **THEN** the window releases its temporary controls and normal gameplay input resumes

#### Scenario: Extension loads while General is open
- **WHEN** a provider adds the first additional category to an eligible open window
- **THEN** shoulder-button tab navigation and its prompts become available without reopening the window

### Requirement: Menu double tap opens settings

In gamepad mode with the gesture enabled, DeckCentered SHALL open the existing `/dc` window once for two distinct Menu presses separated by a release and at most 350 ms from first press to second press, starting in normal gameplay. It SHALL preserve the immediate native response to a single press.

#### Scenario: Successful handoff
- **WHEN** the player presses Menu twice within the interval from normal gameplay
- **THEN** the first press reaches WoW immediately, even if its menu briefly appears
- **AND** after the second press the existing settings window is usable without a competing native menu

#### Scenario: Single press, hold or late second press
- **WHEN** the player presses Menu once, holds it through repeated input or waits longer than 350 ms between presses
- **THEN** DeckCentered does not open and WoW handles the input normally

#### Scenario: Already open
- **WHEN** the player double taps Menu while DeckCentered is visible
- **THEN** the gesture neither closes nor reopens DeckCentered and does not change the selected tab or row

### Requirement: Reject interrupted or ineligible gestures

DeckCentered SHALL reject gestures begun in combat, a dialog, Edit Mode or an already focused native UI. It SHALL cancel pending gestures on interruption and SHALL NOT replay them when the blocker clears. Only the native menu transition caused by the first press is eligible for the handoff.

#### Scenario: Menu already open
- **WHEN** a double tap begins with a native menu already focused
- **THEN** DeckCentered does not open or dismiss the menu on the player's behalf

#### Scenario: Interruption before opening
- **WHEN** combat begins, a dialog or Edit Mode opens, unrelated UI takes focus, the controller disconnects or gamepad mode ends between the first press and the handoff
- **THEN** the pending gesture is discarded even if gameplay resumes immediately
- **AND** opening settings by gesture requires two fresh presses

#### Scenario: Native focus cannot be released safely
- **WHEN** the native menu retains focus after the second press and no safe handoff is available
- **THEN** DeckCentered leaves native focus intact and does not open later

### Requirement: Account-wide gesture preference

DeckCentered SHALL enable the gesture by default and provide an account-wide toggle under General. Disabling it SHALL cancel any pending gesture and leave `/dc` and the AddOns launcher available. DeckCentered SHALL NOT change another addon's settings or saved key bindings.

#### Scenario: New account preference
- **WHEN** no gesture preference has been saved
- **THEN** the General switch is on and the gesture is available in normal gameplay

#### Scenario: Opt out and restore
- **WHEN** the player disables the switch and reloads or switches characters
- **THEN** double tapping Menu no longer opens DeckCentered
- **AND** either existing launcher lets the player enable the gesture again
