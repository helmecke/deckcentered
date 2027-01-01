# Spec Delta

## MODIFIED Requirements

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

### Requirement: Entry in combat

In combat the entry SHALL be shown greyed out, with the game's radial art for a disabled place, and picking it SHALL do nothing. It SHALL follow the start and end of combat while the radial is open.

#### Scenario: Pick in combat
- **WHEN** the player picks Addons in combat
- **THEN** the radial stays open, no list opens and nothing opens after the fight

#### Scenario: Combat ends
- **WHEN** combat ends while the page is shown
- **THEN** the entry is no longer greyed out, has no disabled art and can be picked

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
