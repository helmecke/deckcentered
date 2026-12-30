# Spec Delta

## ADDED Requirements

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

## MODIFIED Requirements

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
