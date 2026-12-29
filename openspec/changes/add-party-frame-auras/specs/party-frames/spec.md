# Spec Delta

## MODIFIED Requirements

### Requirement: Family module with opt-out

The frames SHALL ship as "DeckCentered: Party Frames", which requires DeckCentered. The feature SHALL be on by default and have an account-wide switch in the DeckCentered settings.

#### Scenario: First use
- **WHEN** a player with the Gamepad UI on installs the module and joins a party
- **THEN** the classic party frames appear without any setup

#### Scenario: Opt out
- **WHEN** the player turns the switch off outside combat
- **THEN** Blizzard's party frames behave as without the module, also after a reload and on other characters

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

## ADDED Requirements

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
