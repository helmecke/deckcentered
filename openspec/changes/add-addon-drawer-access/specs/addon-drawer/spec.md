# Spec Delta

## Purpose

Let controller players open the game's addon drawer and the addons' menus in it, so that addon icons no longer have to sit around the minimap.

## ADDED Requirements

### Requirement: Radial entry

While the game's controller interface is active, the addon SHALL show an entry named "Addons" with an icon on the page of the game's gamepad radial that holds Calendar and Clock. It SHALL use the last free place, which is directly below Clock when nothing else has taken it. The entry SHALL look and be aimed at like the radial's own entries.

#### Scenario: Turn to the page
- **WHEN** the player opens the radial and turns to the page with Calendar and Clock
- **THEN** Addons is shown below Clock

#### Scenario: Another page
- **WHEN** the radial shows any other page
- **THEN** the entry is not shown

#### Scenario: Questie Gamepad is installed
- **WHEN** Questie Gamepad shows its own entry in the first free place
- **THEN** both entries are shown in different places and each opens only its own target

#### Scenario: No room
- **WHEN** fewer than two places of the page are free
- **THEN** the entry is not shown and the radial works as without the addon

### Requirement: Open the drawer

Aiming at the entry and letting the stick return to center SHALL close the radial and open the game's addon drawer with controller focus in its list. Canceling the selection SHALL open nothing.

#### Scenario: Pick the entry
- **WHEN** the player aims at Addons outside combat and lets the stick return to center
- **THEN** the radial closes and the drawer opens once

#### Scenario: Cancel
- **WHEN** the player aims at Addons and cancels the selection
- **THEN** the radial stays open and the drawer stays closed

### Requirement: Entry in combat

In combat the entry SHALL be shown greyed out and picking it SHALL do nothing. It SHALL follow the start and end of combat while the radial is open.

#### Scenario: Pick in combat
- **WHEN** the player picks Addons in combat
- **THEN** the radial stays open, the drawer stays closed and nothing opens after the fight

#### Scenario: Combat ends
- **WHEN** combat ends while the page is shown
- **THEN** the entry is no longer greyed out and can be picked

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

### Requirement: Select opens the addon's menu

In the addon drawer, the controller's select button SHALL act as a right click on the addon. What a right click does is up to that addon. Mouse clicks SHALL keep their meaning, also while the controller interface is active.

#### Scenario: Addon with a menu
- **WHEN** the player selects Questie or Spoken in the drawer with the controller
- **THEN** that addon's short menu opens

#### Scenario: Addon without a menu
- **WHEN** the player selects an addon whose right click does something else
- **THEN** that action happens, such as Forever Dungeon Journal opening its settings

#### Scenario: Mouse
- **WHEN** the player left-clicks an addon in the drawer with the mouse
- **THEN** the addon receives a left click

#### Scenario: Other menus
- **WHEN** the player selects something in any other menu of the game with the controller
- **THEN** the addon changes nothing about it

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

The DeckCentered: Minimap subpage SHALL offer one switch for the controller access, meaning the radial entry and the select button's right click, and one for hiding icons. Both SHALL be on by default, independent of each other and of the experience ring, apply without a reload and persist account-wide.

#### Scenario: First use
- **WHEN** the addon runs with these switches for the first time
- **THEN** the radial entry is available and the icons are hidden

#### Scenario: Controller access off
- **WHEN** the player turns the controller access off
- **THEN** the radial has no Addons entry and the drawer handles every click as the game does
- **AND** the icons stay hidden

#### Scenario: Another character
- **WHEN** the player turns a switch off and logs in with another character
- **THEN** it is off there too
