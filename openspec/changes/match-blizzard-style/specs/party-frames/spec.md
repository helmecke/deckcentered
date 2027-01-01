# Spec Delta

## ADDED Requirements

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

## MODIFIED Requirements

### Requirement: Family module with opt-out

The frames SHALL ship as "DeckCentered: Party Frames", which requires DeckCentered. The feature SHALL have a switch in the DeckCentered settings (`addon-family`).

#### Scenario: First use
- **WHEN** a player with the Gamepad UI on installs the module and joins a party
- **THEN** the classic party frames appear without any setup

#### Scenario: Opt out
- **WHEN** the player turns the switch off outside combat
- **THEN** Blizzard's party frames behave as without the module, also after a reload and on other characters

### Requirement: Offsets per layout

Each layout SHALL have its own account-wide X and Y offset, editable in the DeckCentered settings and resettable to the default. The frames stay on the screen as `screen-placement` says.

#### Scenario: Independent offsets
- **WHEN** the player moves the row and then switches to the column
- **THEN** the column keeps its own offsets

### Requirement: Aura icon opt-out

The DeckCentered settings SHALL offer a switch for the aura icons (`addon-family`). Turning it off SHALL hide all icons and leave the frames unchanged.

#### Scenario: Switched off
- **WHEN** the player turns the aura switch off, also during combat or open party targeting
- **THEN** the icons disappear without a blocked action and stay off after a reload

### Requirement: Incoming heal opt-out

The DeckCentered settings SHALL offer a switch for incoming heals (`addon-family`). Turning it off SHALL hide all heal segments and leave everything else on the frames unchanged.

#### Scenario: Switched off
- **WHEN** the player turns the switch off, also during combat or open party targeting
- **THEN** the segments disappear without a blocked action and stay off after a reload

#### Scenario: Switched on again
- **WHEN** the player turns the switch on while a heal is reported
- **THEN** its segment shows at once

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
