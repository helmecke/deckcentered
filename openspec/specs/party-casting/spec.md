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
- **THEN** the party wheel opens and dead members can be picked

### Requirement: Cast the pressed spell on the chosen member

Picking a member SHALL attempt the pressed spell, at the rank in the pressed slot, exactly once on that member under the game's own rules. The player's current target SHALL stay unchanged.

#### Scenario: Heal while fighting
- **WHEN** the player opens the wheel with a heal, aims at a member and lets go of the stick while an enemy is targeted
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

Spells that cannot go on another player, such as self-only, pet-only, totem and purely harmful spells, SHALL work as they do without the addon. So SHALL items, player macros, spell flyouts, and presses on keyboard bars or other addons' bars.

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
