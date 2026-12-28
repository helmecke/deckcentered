# Spec Delta

## Purpose

Give controller players classic portrait party frames under the Gamepad UI, in a row or a column, while Blizzard's D-pad party targeting keeps working.

## ADDED Requirements

### Requirement: Family module with opt-out

The frames SHALL ship as "DeckCentered: Party Frames", which requires DeckCentered. The feature SHALL be on by default and have one account-wide switch in the DeckCentered settings.

#### Scenario: First use
- **WHEN** a player with the Gamepad UI on installs the module and joins a party
- **THEN** the classic party frames appear without any setup

#### Scenario: Opt out
- **WHEN** the player turns the switch off outside combat
- **THEN** Blizzard's party frames behave as without the module, also after a reload and on other characters

### Requirement: Active only under the Gamepad UI

The module SHALL act only while the Gamepad UI is on, the switch is on, Edit Mode is closed and the player is not in a raid. Otherwise it SHALL show no frames of its own and SHALL restore everything it changed on Blizzard's frames to the prior state.

#### Scenario: Gamepad UI off
- **WHEN** the player turns the Gamepad UI off
- **THEN** Blizzard's party frames look and behave as they do without the module

#### Scenario: Edit Mode
- **WHEN** the player opens Edit Mode outside combat and closes it again
- **THEN** Blizzard's frames are normal while it is open and the classic frames return afterwards

#### Scenario: Raid
- **WHEN** the player's group becomes a raid
- **THEN** the classic frames are hidden and the raid frames are unchanged

### Requirement: One frame per party member

The module SHALL show one frame for each existing member `party1` to `party4`, and none for the player or any pet. A click SHALL target that member, and a right click SHALL open the member's unit menu.

#### Scenario: Party of three
- **WHEN** the player is in a party with two others
- **THEN** exactly two frames are shown

#### Scenario: Member leaves during combat
- **WHEN** a member leaves during combat
- **THEN** that frame disappears without a blocked action

### Requirement: Core information only

Each frame SHALL use Blizzard's party frame art and show portrait, name, health, power, dead or offline state and whether the member is the current target. It SHALL show no aura icons. Values the game keeps secret SHALL NOT cause errors.

#### Scenario: Health changes in combat
- **WHEN** a member's health or power changes in combat
- **THEN** their bar follows it without a Lua error

#### Scenario: Dead or offline
- **WHEN** a member dies or disconnects
- **THEN** their frame says so

#### Scenario: Target a member
- **WHEN** the player's target becomes a member
- **THEN** only that member's frame is marked as targeted

### Requirement: Horizontal and vertical layouts

The default layout SHALL be a row, with the shown frames centered near the bottom of the screen. The player SHALL be able to switch to a column that starts at the bottom left and grows upward.

#### Scenario: Default row
- **WHEN** two members are shown in the default layout outside combat
- **THEN** the two frames together are centered horizontally

#### Scenario: Column
- **WHEN** the player turns the vertical layout on
- **THEN** the frames stack upward from the bottom left in party order

### Requirement: Offsets per layout

Each layout SHALL have its own account-wide X and Y offset, editable in the DeckCentered settings and resettable to the default. A position that does not fit the screen SHALL be fitted without overwriting the saved offset.

#### Scenario: Independent offsets
- **WHEN** the player moves the row and then switches to the column
- **THEN** the column keeps its own offsets

### Requirement: Restricted changes wait for the end of combat

Changes that the game restricts in combat, including positions, layout, activation and restoration, SHALL wait until combat ends and then apply the latest state. Until then, gaps and an off-center row are acceptable.

#### Scenario: Roster changes during combat
- **WHEN** a middle member leaves during combat
- **THEN** a gap may remain, and the row is centered again after combat

#### Scenario: Setting changed during combat
- **WHEN** the player switches the layout during combat
- **THEN** it changes when combat ends and no blocked action occurs

### Requirement: D-pad targeting stays Blizzard's

Blizzard's party targeting SHALL keep working with its own buttons and prompts. Its cursor SHALL point at the new frame of the selected member, and at Blizzard's player frame when the player is selected. It SHALL never point at another unit's frame. Pets SHALL NOT be selectable.

#### Scenario: Row
- **WHEN** the player navigates left or right in the row
- **THEN** the cursor moves between neighboring members and targets the one it points at

#### Scenario: Column
- **WHEN** the player navigates up or down in the column
- **THEN** the cursor moves between neighboring members

#### Scenario: Roster or order changes
- **WHEN** Blizzard reassigns its compact buttons to other units, also during combat
- **THEN** the cursor still points at the frame of the unit that would be targeted

### Requirement: No invisible leftovers

While active, Blizzard's compact party frame SHALL be invisible, including its highlight and ready-check marks, and SHALL NOT take the mouse. The controller prompts of party targeting SHALL stay visible.

#### Scenario: Mouse over the old position
- **WHEN** the pointer is where Blizzard's compact frame would be
- **THEN** no invisible frame reacts to it

#### Scenario: Targeting mode
- **WHEN** the player opens party targeting
- **THEN** Blizzard's prompts are visible

### Requirement: Safe fallback

If the Blizzard frames or targeting functions the module needs are missing, it SHALL change nothing and leave Blizzard's party frames as they are.

#### Scenario: Missing targeting function
- **WHEN** the cursor anchoring function does not exist
- **THEN** no classic frame is shown, Blizzard's frames stay unchanged and no error is raised
