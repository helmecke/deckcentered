# party-casting Specification

## Purpose

Let controller players cast any helpful spell from their bars on a chosen party member with one press and one flick, without changing their target.

## Requirements

### Requirement: Party spells open the wheel

While the player is in a party, pressing a spell on Blizzard's gamepad action bars that can be cast on a party member SHALL open the party wheel instead of casting, in and out of combat. This SHALL cover heals, helpful effects, dispels and resurrections. The bars' contents and bindings SHALL NOT change.

#### Scenario: Press a heal in combat
- **WHEN** a player in a party with an enemy targeted presses a heal on a gamepad bar during combat
- **THEN** the party wheel opens for that heal and nothing is cast yet

#### Scenario: Press after changing the bar page
- **WHEN** the player switches the gamepad bar page during combat and presses a slot that now holds a party spell
- **THEN** the wheel opens for the spell in that slot now

#### Scenario: Press a resurrection
- **WHEN** a player in a party presses a resurrection spell with nothing targeted
- **THEN** the party wheel opens and dead members within its range can be picked

### Requirement: Cast the pressed spell on the chosen member

Picking a member SHALL attempt the pressed spell, at the rank in the pressed slot, exactly once on that member under the game's own rules. The player's current target SHALL stay unchanged. A member out of the spell's reach cannot be picked, except as the in-combat requirements state.

#### Scenario: Heal while fighting
- **WHEN** the player opens the wheel with a heal, aims at a member within reach and lets go of the stick while an enemy is targeted
- **THEN** the game attempts that heal once on that member and the enemy stays targeted

#### Scenario: Pick yourself
- **WHEN** the player picks their own share
- **THEN** the game attempts the spell on the player

### Requirement: Cases that cast directly

A press SHALL behave as it does without the addon when the player is solo, in a raid, or already targets a member of their party, including themselves. Any other friendly target SHALL NOT prevent the wheel from opening, except as the pet scenario states.

#### Scenario: Solo or in a raid
- **WHEN** a player who is not in a party, or is in a raid, presses a party spell
- **THEN** the game handles the press normally and no wheel opens

#### Scenario: A party member is targeted
- **WHEN** the player targets a party member or themselves and presses a party spell
- **THEN** the game handles the press normally and no wheel opens

#### Scenario: A friendly outsider is targeted
- **WHEN** a player in a party targets a friendly player outside it and presses a party spell
- **THEN** the wheel opens

#### Scenario: A pet from the party is targeted
- **WHEN** a player in a party targets a pet belonging to a party member and presses a party spell
- **THEN** the game handles the press normally and no wheel opens

### Requirement: Spells that heal or harm

A spell that can be cast on both friends and enemies SHALL go to the current target if the player can attack it. Otherwise it SHALL follow the rules for party spells.

#### Scenario: An enemy is targeted
- **WHEN** a player in a party targets an enemy and presses a spell that can heal or harm
- **THEN** the game handles the press normally and no wheel opens

#### Scenario: No enemy is targeted
- **WHEN** a player in a party with no target presses that spell
- **THEN** the party wheel opens for it

### Requirement: Presses that never open the wheel

Spells that cannot go on another player, such as self-only, pet-only, totem and purely harmful spells, SHALL work as they do without the addon. So SHALL items, player macros, spell flyouts, and presses on keyboard bars or other addons' bars, except the slots of GamepadExtraButtons.

#### Scenario: Press an unrelated action
- **WHEN** a player in a party presses a self-only spell, a pet heal, an attack, an item or a macro on a gamepad bar
- **THEN** the game handles the press normally and no wheel opens

### Requirement: Pressing spells while the wheel is open

Pressing the same spell again SHALL close the wheel without casting. Pressing a different party spell SHALL switch the wheel to that spell and drop any aim. Any other action SHALL work normally and leave the wheel open.

#### Scenario: Press the same spell
- **WHEN** the wheel is open for a spell and the player presses that spell again
- **THEN** the wheel closes and nothing is cast

#### Scenario: Switch to another spell
- **WHEN** the wheel is open for one heal and the player presses another heal, aims at a member and lets go
- **THEN** only the second heal is attempted on that member

#### Scenario: Use an unrelated action
- **WHEN** the wheel is open and the player presses an attack on a gamepad bar
- **THEN** the game handles the press normally and the wheel stays open

### Requirement: Never lose a press the wheel cannot serve

If the wheel cannot open because no usable right stick is known, the press SHALL behave as it does without the addon.

#### Scenario: No right stick
- **WHEN** the current controller mapping has no right stick and the player presses a party spell in a party
- **THEN** the game handles the press normally

### Requirement: Learned spells

The addon SHALL recognize every party spell the player knows without configuration. Spells learned or changed outside combat SHALL count at once; those learned or changed during combat SHALL count when it ends.

#### Scenario: Learn a heal
- **WHEN** the player learns a heal outside combat and places it on a gamepad bar
- **THEN** pressing it in a party opens the wheel without a reload

#### Scenario: Learn a spell during combat
- **WHEN** a spell is learned during combat
- **THEN** pressing it behaves normally until combat ends, and opens the wheel afterwards

### Requirement: Player control

The feature SHALL be on by default and have one account-wide switch in the DeckCentered settings. While off, every press SHALL behave as it does without the addon. A change made during combat SHALL apply when it ends.

#### Scenario: Turn it off
- **WHEN** the player turns the feature off outside combat and presses a heal in a party
- **THEN** the game handles the press normally, also after a reload and on other characters

#### Scenario: Turn it off during combat
- **WHEN** the player turns the feature off during combat
- **THEN** the switch shows off at once and presses stop opening the wheel when combat ends

### Requirement: Family module

Party casting SHALL ship as the module "DeckCentered: Party", which requires DeckCentered and has its switch on its own subpage of the DeckCentered settings.

#### Scenario: Older core without party wheels
- **WHEN** the installed DeckCentered refuses a party wheel
- **THEN** every press behaves as it does without the module

### Requirement: Never cast on a member out of reach
A party wheel pick of a member the pressed spell cannot reach SHALL cast nothing, neither on them nor on the player. A member is out of reach when they are beyond that spell's range, not drawn by the client, offline, in another phase, dead for a spell that is no resurrection, or no valid target for it. This holds in and out of combat, except as the in-combat, released ghost and Ritual of Summoning requirements state.

#### Scenario: A member is too far outside combat
- **WHEN** the player lets go outside combat on a member beyond the pressed spell's range
- **THEN** nothing is cast on anyone

#### Scenario: A member is not drawn
- **WHEN** the player lets go on a heal, in or out of combat, on a member too far away to be drawn, with Auto Self Cast on
- **THEN** nothing is cast, not on the player either

#### Scenario: A member is offline or in another phase
- **WHEN** the player lets go on a heal, in or out of combat, on a member who is offline or in another phase
- **THEN** nothing is cast on anyone

#### Scenario: A heal on a dead member
- **WHEN** the player lets go, in or out of combat, on a dead or ghost member with a spell that is no resurrection
- **THEN** nothing is cast, not on the player either

#### Scenario: A member moves away between aim and release
- **WHEN** the member aimed at with a heal stops being drawn, or outside combat leaves the spell's range, while the stick is still held, and the player then lets go
- **THEN** nothing is cast on anyone

#### Scenario: A charmed member and a spell that heals or harms
- **WHEN** the player picks a member who has become hostile for a spell that can also go on enemies, within its range
- **THEN** the game attempts the spell on that member

### Requirement: A member only out of range in combat
In combat, letting go on a member who is drawn and a valid target but beyond the spell's range SHALL hand the pick to the game once, for that member and no one else, and close the wheel. The game decides the outcome under its own rules.

#### Scenario: Visible but too far
- **WHEN** the player lets go in combat on such a member
- **THEN** the wheel closes, the game is asked to cast on that member only and the target stays unchanged

#### Scenario: Moving out of range in combat
- **WHEN** the aimed member moves beyond the range in combat while the stick is held, and stays drawn
- **THEN** letting go hands the pick to the game for that member

### Requirement: Resurrections and Ritual of Summoning in combat
In combat, a resurrection picked on a dead member, and any pick for Ritual of Summoning, SHALL go to the game for that member only, even when they are not drawn or offline, and close the wheel. The game decides the outcome.

#### Scenario: A dead member who is not drawn
- **WHEN** the player picks such a member for a resurrection in combat
- **THEN** the game is asked to resurrect that member and no one else

#### Scenario: Summon an offline member in combat
- **WHEN** the player picks an offline member for Ritual of Summoning in combat
- **THEN** the game is asked to cast on that member and no one else

### Requirement: A resurrection on a released ghost
For a resurrection, the range, visibility and phase of a member who has released and is a ghost SHALL NOT stop the pick, as they may describe the ghost rather than the corpse; the game decides. An offline ghost SHALL be greyed and, outside combat, not picked.

#### Scenario: The ghost has wandered off
- **WHEN** the player picks, in or out of combat, a member for a resurrection whose ghost is out of range, not drawn or in another phase
- **THEN** the game is asked to resurrect that member and no one else

#### Scenario: An offline ghost outside combat
- **WHEN** the player lets go on an offline ghost for a resurrection outside combat
- **THEN** nothing is cast

### Requirement: Reachable members stay pickable
The player's own share SHALL always be pickable. So SHALL a valid target for which the game gives no range answer, a dead member within a resurrection's range and, for a resurrection, an online ghost.

#### Scenario: Pick yourself
- **WHEN** every other member is out of reach and the player picks their own share
- **THEN** the game attempts the spell on the player

#### Scenario: No range answer
- **WHEN** the game withholds or has no range answer for a member it can otherwise target
- **THEN** that member is picked as before

#### Scenario: Resurrect a dead member
- **WHEN** the player picks a dead member within the range of the pressed resurrection
- **THEN** the game attempts the resurrection on that member

### Requirement: Ritual of Summoning reaches far members
The range, visibility and phase of a member SHALL NOT stop Ritual of Summoning. An offline member SHALL be greyed and, outside combat, not picked.

#### Scenario: An offline member outside combat
- **WHEN** the player lets go on an offline member for Ritual of Summoning outside combat
- **THEN** nothing is cast

#### Scenario: Summon a member in another phase
- **WHEN** the player picks a member in another phase for Ritual of Summoning, in or out of combat
- **THEN** the game is asked to cast the ritual on that member

#### Scenario: Summon a far member
- **WHEN** the player picks a member who is too far away to be drawn for Ritual of Summoning, in or out of combat
- **THEN** the game attempts the ritual on that member

### Requirement: Paddle slots of GamepadExtraButtons

While GamepadExtraButtons is installed, pressing a party spell on any of its slots, on any trigger layer, SHALL follow the same rules as a press on Blizzard's gamepad bars. Slots added during a session SHALL count once a spell is placed on them outside combat.

#### Scenario: Press a heal on a paddle in combat
- **WHEN** a player in a party with an enemy targeted presses a paddle that holds a heal during combat
- **THEN** the party wheel opens for that heal, nothing is cast yet and the enemy stays targeted

#### Scenario: Press a paddle with a trigger held
- **WHEN** the player holds LT and presses a paddle whose LT slot holds a party spell
- **THEN** the wheel opens for the spell in the LT slot

#### Scenario: Press the same spell again
- **WHEN** the wheel is open for a spell and the player presses that spell on a paddle or a bar
- **THEN** the wheel closes and nothing is cast

#### Scenario: Any other action on a paddle
- **WHEN** the player presses a paddle that holds an attack, an item, a macro or a self-only spell
- **THEN** the press works as it does without the module

#### Scenario: The slots cannot be found
- **WHEN** GamepadExtraButtons is missing or has renamed its buttons
- **THEN** no error is raised and Blizzard's gamepad bars still open the wheel
