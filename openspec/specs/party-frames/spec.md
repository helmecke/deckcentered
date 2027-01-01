# party-frames Specification

## Purpose

Give controller players classic portrait party frames under the Gamepad UI, in a row or a column, while Blizzard's D-pad party targeting keeps working.

## Requirements

### Requirement: Family module with opt-out

The frames SHALL ship as "DeckCentered: Party Frames", which requires DeckCentered. The feature SHALL have a switch in the DeckCentered settings (`addon-family`).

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

Each frame SHALL use Blizzard's party frame art and show portrait or class icon, name, health, incoming heals, power, dead or offline state, leadership, role, whether the member is the current target, whether they are out of range, their ready check answer, an incoming resurrection or summon and whether an enemy is attacking them. The only auras it SHALL show are those named under "Aura selection". Values the game keeps secret SHALL NOT cause errors.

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

Each layout SHALL have its own account-wide X and Y offset, editable in the DeckCentered settings and resettable to the default. The frames stay on the screen as `screen-placement` says.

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

Each member frame SHALL show icons only for debuffs on that member that the game reports the player can remove, and for buffs on that member that the game reports as cast by the player. Buffs of any duration count, permanent ones included. No other aura, and no aura of the player or a pet, SHALL be shown. While the client does not see a member, the game cannot tell who cast their buffs, so the frame SHALL show none of their buffs.

#### Scenario: Member out of sight
- **WHEN** a member with the player's and somebody else's buffs is in another zone, continent or instance, and later comes back, in or out of combat
- **THEN** no buff is shown while they are away, removable debuffs still are, and the player's buffs return on their own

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

In the row a frame's removable debuffs SHALL sit above it and the player's buffs below it, each line centered on the frame and close to the visible edge of its art. In the column both SHALL sit beside its right edge, the debuff line above the buff line; debuffs without buffs take the lower line. Icons SHALL NOT cover a party frame's visible art or another icon.

#### Scenario: Full row
- **WHEN** four members each have five buffs and five debuffs in the row
- **THEN** the debuffs are above and the buffs below each frame, and no icon covers any party frame's art or another icon

#### Scenario: Only one kind
- **WHEN** a member has only buffs, or only removable debuffs
- **THEN** in the row each keeps its own side of the frame, and in the column the line shown is beside the frame's lower part

#### Scenario: Layout switch
- **WHEN** the player switches between row and column outside combat
- **THEN** the icons move to the new layout's places with their frames

### Requirement: Room for the row's icons

The row SHALL be placed with room for both icon lines on screen, also where the chosen offset alone would leave none, and the saved offset SHALL stay unchanged. At the default offsets the debuff line SHALL stay below the game's player and target frames and the buff line above its bottom action bar.

#### Scenario: Row at the screen edge
- **WHEN** the row's offset would put it at the very bottom or top of the screen
- **THEN** the frames are moved in far enough for their icons to be on screen

#### Scenario: Default place
- **WHEN** the row is at its default offsets with full icon lines
- **THEN** no debuff reaches the player or target frame and no buff reaches the bottom action bar

### Requirement: Aura icon opt-out

The DeckCentered settings SHALL offer a switch for the aura icons (`addon-family`). Turning it off SHALL hide all icons and leave the frames unchanged.

#### Scenario: Switched off
- **WHEN** the player turns the aura switch off, also during combat or open party targeting
- **THEN** the icons disappear without a blocked action and stay off after a reload

### Requirement: Incoming heals on the health bar

A member's health bar SHALL show the incoming heals the game reports for that member, continuing from the current health: the player's own heals first, those of others after them, each in the game's color for it, or a color of the module's own where the game has none. The module SHALL NOT estimate heals the game does not report.

#### Scenario: Own heal and another's
- **WHEN** the game reports a heal by the player and one by someone else for a hurt member
- **THEN** the player's heal follows the current health and the other heal follows the player's, in different colors

#### Scenario: No reported heal
- **WHEN** an effect will heal a member but the game reports no incoming heal for it
- **THEN** the health bar shows none

### Requirement: Incoming heals stay within the bar

Incoming heals SHALL NOT reach past the end of the health bar, and a dead or offline member SHALL show none.

#### Scenario: Overheal
- **WHEN** the reported heals exceed the member's missing health
- **THEN** the heal segments end at the end of the health bar

#### Scenario: Full health
- **WHEN** a heal is reported for a member at full health
- **THEN** no heal segment shows

#### Scenario: Dead or offline member
- **WHEN** a member dies or disconnects while a heal is reported
- **THEN** their health bar shows no heal segment

### Requirement: Incoming heals follow the member

The heal segments SHALL follow reported heals, health, maximum health and the member behind each frame, during combat as well as outside, without a Lua error or blocked action.

#### Scenario: Heal starts and ends in combat
- **WHEN** a heal for a member is reported during combat and later ends or is cancelled
- **THEN** the segment appears and disappears without a Lua error

#### Scenario: Health changes before the heal report
- **WHEN** a member's health changes while a heal is reported, with no new report
- **THEN** the segments stay joined to the current health and within the bar

#### Scenario: Member leaves or changes place
- **WHEN** a frame's member is replaced by another
- **THEN** it shows only the new member's incoming heals

### Requirement: Incoming heal opt-out

The DeckCentered settings SHALL offer a switch for incoming heals (`addon-family`). Turning it off SHALL hide all heal segments and leave everything else on the frames unchanged.

#### Scenario: Switched off
- **WHEN** the player turns the switch off, also during combat or open party targeting
- **THEN** the segments disappear without a blocked action and stay off after a reload

#### Scenario: Switched on again
- **WHEN** the player turns the switch on while a heal is reported
- **THEN** its segment shows at once

### Requirement: Frames work without heal prediction

If the game does not offer the heal prediction the module relies on, the frames SHALL work as they do without incoming heals.

#### Scenario: Prediction unavailable
- **WHEN** a game update removes the heal prediction
- **THEN** the frames show health, power and state without a Lua error

### Requirement: Out-of-range members are faded

A frame SHALL be faded while the game reports its connected member as out of range or in another phase. It SHALL be fully shown when the member is in range, when the game could not check the range, and when the member is offline. Fading SHALL follow changes during combat without a blocked action.

#### Scenario: Member walks away and back
- **WHEN** a member leaves range during combat and later returns
- **THEN** their frame with its bars and aura icons fades and then shows fully again

#### Scenario: Range cannot be checked
- **WHEN** the game reports that it did not check a member's range
- **THEN** their frame is fully shown

#### Scenario: Another phase
- **WHEN** the game reports a connected member as being in another phase
- **THEN** their frame is faded

#### Scenario: Offline member
- **WHEN** a member disconnects
- **THEN** their frame says "Offline" and is not faded

### Requirement: Ready check marks

During a ready check each frame SHALL show its member's answer as waiting, ready or not ready, in the game's marks. When the check ends, a member who had not answered SHALL show as not ready, and the marks SHALL stay for ten seconds.

#### Scenario: Answers arrive
- **WHEN** a ready check starts and a member then answers
- **THEN** their mark changes from waiting to their answer

#### Scenario: Check ends
- **WHEN** the check ends while one member has not answered
- **THEN** that member shows as not ready and all marks disappear ten seconds later

#### Scenario: New check during the wait
- **WHEN** another check starts while marks of the last one still show
- **THEN** the new check's marks show and are not cleared by the earlier wait

### Requirement: Incoming resurrection and summon

A frame SHALL show when the game reports an incoming resurrection or summon for its member, in the place of the ready check mark. A ready check mark SHALL come before a summon, and a summon before a resurrection. The mark SHALL disappear when the game no longer reports it. A dead member's "Dead" text SHALL stay.

#### Scenario: Resurrection cast
- **WHEN** someone casts a resurrection on a dead member and the cast ends or is cancelled
- **THEN** the mark appears and disappears with the cast, and "Dead" stays while they are dead

#### Scenario: Summon
- **WHEN** a member is summoned and accepts or declines
- **THEN** the mark shows the pending and then the answered state for as long as the game reports it

#### Scenario: Ready check during a summon
- **WHEN** a ready check starts while a member has a pending summon
- **THEN** the ready check mark shows, and the summon mark returns once it is gone

### Requirement: Aggro mark

A frame SHALL mark its member while the game reports that an enemy is attacking them. The mark SHALL differ from the target mark in shape and place, not only in color. A dead or offline member SHALL show none.

#### Scenario: Member draws an enemy
- **WHEN** an enemy turns to a member during combat and later turns away
- **THEN** that frame's mark appears and disappears

#### Scenario: Targeted member with aggro
- **WHEN** the player targets a member who has aggro
- **THEN** both the target mark and the aggro mark can be told apart

#### Scenario: Threat not readable
- **WHEN** the game keeps a member's threat secret
- **THEN** no aggro mark shows and no Lua error occurs

### Requirement: Status marks stay readable

Status marks SHALL sit on or at the portrait and SHALL NOT cover the name, the bars, the status text or any aura icon. A faded frame's marks SHALL stay unfaded. Marks SHALL take no mouse input.

#### Scenario: Full frame
- **WHEN** a member has five buffs, five debuffs, aggro and a ready check mark
- **THEN** name, bars, status text and every aura icon stay uncovered

#### Scenario: Out of range during a ready check
- **WHEN** a member out of range answers a ready check
- **THEN** their mark is fully visible

### Requirement: Status display opt-outs

The DeckCentered settings SHALL offer two switches (`addon-family`): one for range fading and one for the status marks. The status marks switch SHALL also cover the leader and role icons. Each SHALL apply at once and leave everything else unchanged.

#### Scenario: Fading switched off
- **WHEN** the player turns range fading off while a member is out of range, also during combat or open party targeting
- **THEN** that frame shows fully without a blocked action and stays so after a reload

#### Scenario: Marks switched off and on
- **WHEN** the player turns the status marks off and later on while a member has aggro
- **THEN** all marks disappear at once, and the current ones return

#### Scenario: Leader and role icons with the switch
- **WHEN** the player turns the status marks off and on while a member leads and has a role
- **THEN** both icons disappear and return, and a class portrait stays as the game option says

### Requirement: Frames work without status information

If the game does not offer what one of these displays relies on, or keeps its value secret where the module would have to read it, that display SHALL be absent. The frames and the other displays SHALL work, and clicks, D-pad party targeting and the wait for the end of combat SHALL be unchanged.

#### Scenario: Call unavailable
- **WHEN** a game update removes one of the calls
- **THEN** only its display is missing and no Lua error occurs

### Requirement: Named layout choice

The module's settings SHALL offer the layout as a choice between Row and Column, with Row as the default. A layout saved before this choice existed SHALL be kept.

#### Scenario: Choose the column
- **WHEN** the player chooses Column outside combat
- **THEN** the frames change to the column at once

#### Scenario: Update with a saved column
- **WHEN** the player had "Party frames in a column" switched on before the update
- **THEN** the choice shows Column and the frames stay in a column

### Requirement: Class portraits follow the game option

While the game option "Replace Player Frame Portraits" is on, the frame of a member who is a human player SHALL show their class icon in place of the portrait, as Blizzard's party frames do. Otherwise it SHALL show the portrait. A change of the option SHALL apply at once, also in combat. The option for your own portrait SHALL have no effect.

#### Scenario: Option switched
- **WHEN** the player turns the option on and off, also during combat or open party targeting
- **THEN** every member's portrait changes to the class icon and back without a blocked action

#### Scenario: Not a human player
- **WHEN** the option is on and a member is not a human player
- **THEN** their frame shows the portrait

#### Scenario: Class unknown
- **WHEN** the option is on and the game gives no class or keeps it secret
- **THEN** the frame shows the portrait and no error occurs

#### Scenario: Dead or offline member
- **WHEN** a member with a class icon dies or disconnects
- **THEN** the icon is greyed like a portrait

### Requirement: Leader icon

The frame of the group leader SHALL show the game's leader icon, or its guide icon while the game reports group finder restrictions. No other frame SHALL show one. It SHALL follow leader changes, also in combat.

#### Scenario: Leadership passes
- **WHEN** leadership passes from one member to another during combat
- **THEN** the icon moves to the new leader's frame

#### Scenario: Group finder group
- **WHEN** the group is restricted by the group finder
- **THEN** the leader's frame shows the guide icon

#### Scenario: Leader unknown
- **WHEN** the game keeps the answer secret
- **THEN** no icon shows and no error occurs

### Requirement: Role icon

A frame SHALL show the game's tank, healer or damage icon for the role assigned to its member, and no icon for a member without a role. It SHALL follow role changes and roster changes, also in combat.

#### Scenario: Role chosen
- **WHEN** a member gets a role, changes it and gives it up
- **THEN** the icon appears, changes and disappears

#### Scenario: Role unknown
- **WHEN** the game keeps the role secret
- **THEN** no icon shows and no error occurs

### Requirement: Leader and role icons stay clear

Leader and role icons SHALL NOT cover the name, the bars, the status text, an aura icon, a status mark or the aggro mark, and SHALL take no mouse input. They SHALL fade with an out-of-range frame and stay on a dead or offline member's frame.

#### Scenario: Full frame
- **WHEN** a member with both icons has five buffs, five debuffs, aggro and a ready check mark
- **THEN** every one of them and the name, bars and status text stay uncovered

#### Scenario: Out of range
- **WHEN** the leader is out of range
- **THEN** their leader and role icons are faded with the frame

#### Scenario: Dead or offline
- **WHEN** the leader with a role dies or disconnects
- **THEN** both icons stay

### Requirement: Tooltip under the pointer

While the pointer is on a frame, the game's tooltip for that member SHALL show, as on Blizzard's party frames, and fade when the pointer leaves. The game's extra list of a member's buffs SHALL NOT show, as the frames choose their auras themselves. The tooltip SHALL NOT raise a Lua error, also in combat: while the game restricts what it tells about the member's identity, or cannot build the tooltip without an error, no tooltip SHALL show for the frame.

#### Scenario: Point at a frame
- **WHEN** the pointer rests on a member's frame
- **THEN** the game's unit tooltip for that member shows where the game puts it, with its right-click line

#### Scenario: Leave the frame
- **WHEN** the pointer leaves the frame
- **THEN** the tooltip fades as the game's do

#### Scenario: Restricted member
- **WHEN** the pointer rests on a frame while the game keeps that member's name secret
- **THEN** no tooltip shows, no error occurs and clicks work as before

#### Scenario: Restricted while shown
- **WHEN** the game starts to restrict the member while their tooltip shows, as a fight may
- **THEN** the tooltip goes at its next refresh without an error

#### Scenario: No buff list
- **WHEN** the tooltip of a member with buffs shows
- **THEN** no separate list of buffs appears beside it
