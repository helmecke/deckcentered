# Spec Delta

## ADDED Requirements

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

## MODIFIED Requirements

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

### Requirement: Status display opt-outs

The DeckCentered settings SHALL offer two account-wide switches, both on by default: one for range fading and one for the status marks. The status marks switch SHALL also cover the leader and role icons. Each SHALL apply at once and leave everything else unchanged.

#### Scenario: Fading switched off
- **WHEN** the player turns range fading off while a member is out of range, also during combat or open party targeting
- **THEN** that frame shows fully without a blocked action and stays so after a reload

#### Scenario: Marks switched off and on
- **WHEN** the player turns the status marks off and later on while a member has aggro
- **THEN** all marks disappear at once, and the current ones return

#### Scenario: Leader and role icons with the switch
- **WHEN** the player turns the status marks off and on while a member leads and has a role
- **THEN** both icons disappear and return, and a class portrait stays as the game option says
