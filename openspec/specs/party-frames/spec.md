# party-frames Specification

## Purpose

Give controller players classic portrait party frames under the Gamepad UI, in a row or a column, while Blizzard's D-pad party targeting keeps working.

## Requirements

### Requirement: Family module with opt-out

The frames SHALL ship as "DeckCentered: Party Frames", which requires DeckCentered. The feature SHALL be on by default and have an account-wide switch in the DeckCentered settings.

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

Each frame SHALL use Blizzard's party frame art and show portrait, name, health, power, dead or offline state and whether the member is the current target. The only auras it SHALL show are those named under "Aura selection". Values the game keeps secret SHALL NOT cause errors.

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

The same changes SHALL wait while Blizzard's party targeting is open, because it keeps its navigation order, cursor position and hover mode from when it opened. They SHALL apply once it has closed and combat has ended.

#### Scenario: Roster changes during combat
- **WHEN** a middle member leaves during combat
- **THEN** a gap may remain, and the row is centered again after combat

#### Scenario: Setting changed during combat
- **WHEN** the player switches the layout during combat
- **THEN** it changes when combat ends and no blocked action occurs

#### Scenario: Setting changed during party targeting
- **WHEN** the player switches the layout or turns the module off while party targeting is open, also in a fight that ends before targeting closes
- **THEN** frames, navigation axis and cursor stay as they were until targeting closes, and the change applies then

#### Scenario: Hover option turned off during party targeting
- **WHEN** party targeting was opened with the hover option on and the option is turned off before it closes
- **THEN** Blizzard's frames stay until targeting closes, and the classic frames are evaluated again then

### Requirement: D-pad targeting keeps every choice

While the classic frames are active, Blizzard's party targeting SHALL reach every unit it reaches without the module, including the player and navigable pets, and SHALL allow returning to each. Not showing a frame for a unit SHALL NOT remove it. No pet or player frame SHALL be added.

#### Scenario: Return to yourself
- **WHEN** the player moves from themselves to a member and back with the D-pad
- **THEN** the player is targeted again

#### Scenario: Navigable pet
- **WHEN** Blizzard's targeting offers a pet without the module
- **THEN** it can still be selected and left again with the D-pad

### Requirement: Navigation follows the layout axis

In the row, only D-pad left and right SHALL move the selection. In the column, only up and down SHALL. Members SHALL be passed in the order they are shown.

#### Scenario: Row
- **WHEN** the player presses left or right, then up or down
- **THEN** left and right move between neighbors and up and down leave the selection unchanged

#### Scenario: Column
- **WHEN** the player presses up or down, then left or right
- **THEN** up and down move between neighbors and left and right leave the selection unchanged

#### Scenario: Roster or order changes
- **WHEN** Blizzard reassigns its targeting buttons to other units, also during combat
- **THEN** selection still follows the shown order and targets the selected unit

### Requirement: Accurate targeting feedback

The current target mark SHALL be sufficient feedback; a cursor preview is not required. A cursor or highlight that is shown SHALL mark the selected unit's own visible frame, and SHALL otherwise be hidden.

#### Scenario: Cursor on a member
- **WHEN** a cursor is shown while a member with a classic frame is selected
- **THEN** it points at that member's frame

#### Scenario: Unit without a classic frame
- **WHEN** the player or a pet is selected
- **THEN** no cursor points at another or empty frame

### Requirement: No invisible leftovers

While active, Blizzard's compact party frame SHALL be invisible, including its highlight and ready-check marks and the controller prompt legend attached to it, and SHALL NOT take the mouse. The controller bindings that legend names SHALL keep working.

#### Scenario: Mouse over the old position
- **WHEN** the pointer is where Blizzard's compact frame would be
- **THEN** no invisible frame reacts to it

#### Scenario: Targeting mode
- **WHEN** the classic frames show, with party targeting closed or open
- **THEN** no prompt legend of Blizzard's party frame is visible, and LB and D-pad targeting work as without the module

#### Scenario: Prompts without the classic frames
- **WHEN** the module restores Blizzard's party frames
- **THEN** their prompt legend shows as without the module

### Requirement: Fallback to native frames

If the module cannot keep every targeting choice, the layout axis and accurate feedback, it SHALL show no classic frames and leave Blizzard's frames as without the module. A missing cursor anchor alone SHALL NOT cause this when target-only navigation is still correct.

#### Scenario: Anchors missing, native arrangement fits
- **WHEN** cursor anchoring is unavailable and Blizzard's hidden buttons already form one line along the chosen axis in the shown order
- **THEN** the classic frames are used without a cursor preview

#### Scenario: Navigation cannot be preserved
- **WHEN** neither anchoring nor Blizzard's own arrangement gives correct navigation
- **THEN** no classic frame is shown, Blizzard's frames stay unchanged and no error is raised

### Requirement: Aura selection

Each member frame SHALL show icons only for debuffs on that member that the game reports the player can remove, and for buffs on that member that the game reports as cast by the player. Buffs of any duration count, permanent ones included. No other aura, and no aura of the player or a pet, SHALL be shown.

#### Scenario: Removable and other debuffs
- **WHEN** a member has a debuff the player can remove and one the player cannot
- **THEN** only the removable one is shown, bordered in the color of its dispel type

#### Scenario: Own and foreign buffs
- **WHEN** a member has a buff the player cast and one somebody else cast
- **THEN** only the player's buff is shown

#### Scenario: Long buff
- **WHEN** the player's only buff on a member lasts an hour or has no end
- **THEN** it is shown

### Requirement: Limited aura icons

A frame SHALL show at most five buffs and five debuffs. Buffs that run out sooner SHALL come before longer and permanent ones. An icon SHALL show the aura's picture, its remaining time as a sweep and its stacks when there are several.

#### Scenario: More buffs than room
- **WHEN** the player has six buffs on a member, one of them permanent
- **THEN** five are shown and the permanent one is left out

### Requirement: Auras follow the member in combat

The icons SHALL follow auras being applied, changed and removed, and members joining, leaving or changing place, during combat as well as outside, without a Lua error or blocked action.

#### Scenario: Debuff during a fight
- **WHEN** a member gains a removable debuff in combat and it is then removed
- **THEN** its icon appears and disappears with it

#### Scenario: Roster change
- **WHEN** another character takes a frame's place in the party
- **THEN** the frame shows only that character's auras

### Requirement: Aura icons leave input alone

Aura icons SHALL take no mouse input, show no tooltip and change nothing about clicks on the frames or D-pad party targeting.

#### Scenario: Pointer over an icon
- **WHEN** the pointer is over or clicks an aura icon
- **THEN** the icon does not react and whatever lies under it receives the input

### Requirement: Aura icon placement

In the row the icons SHALL sit above their frame, in the column beside its right edge. Icons of one frame SHALL NOT cover another frame or another frame's icons. At the default offsets the buff line SHALL stay clear of the game's action bars and player and target frames.

#### Scenario: Full row
- **WHEN** four members each have five buffs and five debuffs in the row
- **THEN** no icon covers any party frame or another icon

#### Scenario: Layout switch
- **WHEN** the player switches between row and column outside combat
- **THEN** the icons move to the new layout's side with their frames

### Requirement: Aura icon opt-out

The DeckCentered settings SHALL offer an account-wide switch for the aura icons, on by default. Turning it off SHALL hide all icons and leave the frames unchanged.

#### Scenario: Switched off
- **WHEN** the player turns the aura switch off, also during combat or open party targeting
- **THEN** the icons disappear without a blocked action and stay off after a reload
