# addon-drawer Specification

## Purpose

Let controller players open the addons of the game's addon drawer, so that addon icons no longer have to sit around the minimap.

## Requirements

### Requirement: Radial entry

While the game's controller interface is active, the addon SHALL show an entry named "Addons" with an icon on the page of the game's gamepad radial that holds Calendar and Clock. It SHALL use the last free place, which is directly below Clock when nothing else has taken it. The entry SHALL look and be aimed at like the radial's own entries.

#### Scenario: Turn to the page
- **WHEN** the player opens the radial and turns to the page with Calendar and Clock
- **THEN** Addons is shown below Clock

#### Scenario: Side by side
- **WHEN** the entry is shown beside the radial's own entries that have a plain icon
- **THEN** its icon is as large as theirs

#### Scenario: Another page
- **WHEN** the radial shows any other page
- **THEN** the entry is not shown

#### Scenario: Questie Gamepad is installed
- **WHEN** Questie Gamepad shows its own entry in the first free place
- **THEN** both entries are shown in different places and each opens only its own target

#### Scenario: No room
- **WHEN** fewer than two places of the page are free
- **THEN** the entry is not shown and the radial works as without the addon

### Requirement: Open the addon list

Aiming at the entry and letting the stick return to center SHALL close the radial and open the addon list with its first addon selected. Canceling the selection SHALL open nothing. The game's own drawer SHALL stay closed.

#### Scenario: Pick the entry
- **WHEN** the player aims at Addons outside combat and lets the stick return to center
- **THEN** the radial closes and the list opens once

#### Scenario: Cancel
- **WHEN** the player aims at Addons and cancels the selection
- **THEN** the radial stays open and no list opens

### Requirement: The list shows the drawer's addons

The list SHALL show the same addons as the game's drawer at that moment, with the same names, icons and order. When they do not fit on the screen, the list SHALL scroll with the selection.

#### Scenario: Compare with the drawer
- **WHEN** the player opens the list and later the game's drawer with the mouse
- **THEN** both show the same addons in the same order

#### Scenario: Many addons
- **WHEN** more addons are in the drawer than fit on the screen
- **THEN** the player reaches every one of them with the D-pad and the selected one is always visible

### Requirement: Look of the list

The list SHALL look like the game's drawer menu under the controller interface: the menu background and row size, name on the left, icon on the right, the row highlight, the controller pointer at the selected row, and the button hints for Select and Close below. It SHALL open where the game's drawer opens and SHALL stay on the screen.

#### Scenario: Side by side
- **WHEN** the player compares the list with the game's own drawer menu
- **THEN** background, font, row height, icon place and highlight are the same

### Requirement: Use the list with the controller

While the list is open, D-pad up and down SHALL move the selection, A SHALL open the selected addon and B SHALL close the list. It takes these buttons as `controller-input` says. Other controls, such as moving and turning, SHALL keep working. The mouse SHALL be able to pick a row as well.

#### Scenario: Move and open
- **WHEN** the player presses D-pad down and then A
- **THEN** the second addon opens and no action bar slot is used

#### Scenario: Close
- **WHEN** the player presses B
- **THEN** the list closes, nothing opens, and D-pad, A and B do in the game what they did before

#### Scenario: Interact afterwards
- **WHEN** the player has closed the list, with B or by opening an addon and closing it, and interacts with a character
- **THEN** the interaction works without a reload and the game reports no blocked action

### Requirement: The list gives way

Where `controller-input` has a list give the controller way, this list SHALL close by itself, without opening anything. It SHALL NOT open while one of those reasons holds.

#### Scenario: Combat starts
- **WHEN** combat starts while the list is open
- **THEN** the list closes and D-pad, A and B act in the game at once

#### Scenario: Radial opened
- **WHEN** the player opens the radial while the list is open
- **THEN** the list closes and the radial works as without the addon

### Requirement: Entry in combat

In combat the entry SHALL be shown greyed out, with the game's radial art for a disabled place, and picking it SHALL do nothing. It SHALL follow the start and end of combat while the radial is open.

#### Scenario: Pick in combat
- **WHEN** the player picks Addons in combat
- **THEN** the radial stays open, no list opens and nothing opens after the fight

#### Scenario: Combat ends
- **WHEN** combat ends while the page is shown
- **THEN** the entry is no longer greyed out, has no disabled art and can be picked

### Requirement: No entry without a drawer

The entry SHALL be shown only while the game's drawer button is visible.

#### Scenario: Nothing in the drawer
- **WHEN** no addon is in the drawer, so that the game does not show its button
- **THEN** the radial has no Addons entry

### Requirement: The radial's own entries stay

The addon SHALL NOT add to, remove from or reorder the game's own radial entries, and they SHALL keep working as without the addon.

#### Scenario: Use Clock or PvP
- **WHEN** the player picks Clock, Calendar or PvP while the Addons entry is shown
- **THEN** the game does what it does without the addon

### Requirement: Select opens the addon

Selecting an addon in the list SHALL close the list and do what a left click on that addon's minimap icon does, also while the icon is hidden. For an addon without an icon of the common icon library it SHALL do what a left click on its entry in the game's drawer does. What that is, is up to the addon.

#### Scenario: Icon and drawer entry differ
- **WHEN** the player selects Questie, whose icon opens My Journey and whose drawer entry opens its settings
- **THEN** My Journey opens

#### Scenario: Addon without a library icon
- **WHEN** the player selects an addon that has only a drawer entry
- **THEN** that entry receives a left click

#### Scenario: Addon with an error
- **WHEN** the selected addon raises an error
- **THEN** the list is closed and D-pad, A and B act in the game again

### Requirement: The game's drawer stays

The addon SHALL NOT open the game's drawer or change what a click in it does.

#### Scenario: Mouse in the drawer
- **WHEN** the player clicks an addon in the game's drawer with the left or right mouse button
- **THEN** the addon receives that click as without this addon

### Requirement: Icons leave the minimap

Every addon icon on the minimap that has an entry in the drawer SHALL be hidden, also one that appears or is shown again later. This SHALL apply to controller and mouse players alike. The drawer button and the game's own minimap buttons SHALL stay.

#### Scenario: Log in
- **WHEN** the player logs in with Questie and Spoken enabled
- **THEN** neither icon is on the minimap and both are in the drawer

#### Scenario: Icon created later
- **WHEN** an addon creates or shows its icon after login
- **THEN** the icon does not stay on the minimap and the addon is in the drawer

#### Scenario: The game's buttons
- **WHEN** icons are hidden
- **THEN** tracking, mail, calendar, the clock and the drawer button are still visible and usable

### Requirement: Missing icons join the drawer

An icon of the common icon library that has no entry in the drawer SHALL get one there with the addon's name and icon. Clicks on it SHALL do what clicks on the icon do. An addon SHALL NOT appear twice because of this. An icon that the player has switched off in its own addon SHALL NOT be added.

#### Scenario: Addon not in the drawer
- **WHEN** an addon has a library icon on the minimap but no drawer entry
- **THEN** the drawer lists it once, and right-clicking it does what right-clicking the icon does

#### Scenario: Addon already in the drawer
- **WHEN** an addon has a library icon and registered itself in the drawer
- **THEN** the drawer lists it once

#### Scenario: Icon switched off by the player
- **WHEN** the player has switched off an addon's minimap icon in that addon and it is not in the drawer
- **THEN** it is neither on the minimap nor added to the drawer

### Requirement: Unreachable icons stay

A minimap button that cannot be matched with certainty to an entry in the drawer SHALL stay on the minimap. If the drawer is missing or the game has switched it off, no icon SHALL be hidden.

#### Scenario: Self-built button
- **WHEN** an addon places a button of its own on the minimap and has no drawer entry
- **THEN** the button stays visible and usable

#### Scenario: No drawer
- **WHEN** the client has no addon drawer or does not allow it
- **THEN** all addon icons stay on the minimap

### Requirement: Other addons' settings stay

The addon SHALL NOT change the saved settings of other addons. When icons are no longer hidden, each SHALL be back as its own addon wants it, and entries that this addon added to the drawer SHALL be gone.

#### Scenario: Turn hiding off
- **WHEN** the player turns the icon switch off
- **THEN** the icons are back without a reload, except those switched off in their own addon
- **AND** the drawer lists only what is there without this addon

#### Scenario: Remove the addon
- **WHEN** the player disables DeckCentered: Minimap and reloads
- **THEN** icons and drawer are as they were before its first use

### Requirement: Drawer switches

The Minimap subpage SHALL offer one switch for the controller access, meaning the radial entry and its list, and one for hiding icons (`addon-family`). They SHALL be independent of each other and of the experience ring.

#### Scenario: First use
- **WHEN** the addon runs with these switches for the first time
- **THEN** the radial entry is available and the icons are hidden

#### Scenario: Controller access off
- **WHEN** the player turns the controller access off
- **THEN** the radial has no Addons entry
- **AND** the icons stay hidden

#### Scenario: Another character
- **WHEN** the player turns a switch off and logs in with another character
- **THEN** it is off there too
