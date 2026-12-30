# Spec Delta

## MODIFIED Requirements

### Requirement: Even shares on a party wheel

A party wheel SHALL divide its full circle evenly between the player and each current party member. The player's share SHALL be centered at the top. Clockwise from it SHALL follow the party members in party order, except that the party's tank SHALL take the last share. Every direction outside the center SHALL belong to exactly one share, and no empty share SHALL appear.

#### Scenario: Two people
- **WHEN** the wheel opens in a party of two
- **THEN** the upper half is the player and the lower half is the other member

#### Scenario: Three to five people
- **WHEN** the wheel opens in a party of three, four or five
- **THEN** each person has a third, a quarter or a fifth of the circle

#### Scenario: A tank in the middle of the party
- **WHEN** the wheel opens in a party of five whose second party member is the tank
- **THEN** clockwise from the player follow the first, third and fourth party member, and the tank is directly counterclockwise of the player

#### Scenario: Flick and spring back
- **WHEN** the player flicks at a member and the released stick springs past the center
- **THEN** the member aimed at is picked, also with two shares

## ADDED Requirements

### Requirement: The party wheel's tank

The tank SHALL be the first party member who has the tank role; else the first without a role who is a warrior, then druid, then paladin; else the first of the damage role who is a warrior, then druid, then paladin. Ties SHALL go to the earlier party position. A healer SHALL never be the tank. There SHALL be none when the player has the tank role or nobody qualifies.

#### Scenario: A role beats a class
- **WHEN** a party holds a warrior without a role and a mage with the tank role
- **THEN** the mage is the tank

#### Scenario: Without a tank role
- **WHEN** nobody has the tank role and the party holds a damage-role warrior and a paladin without a role
- **THEN** the paladin is the tank

#### Scenario: Only healers and others
- **WHEN** the only warriors, druids and paladins have the healer role
- **THEN** the shares follow party order

#### Scenario: The player tanks
- **WHEN** the player has the tank role
- **THEN** the shares follow party order

#### Scenario: A withheld answer
- **WHEN** the game withholds a member's role, or the class of a member without the tank role
- **THEN** that member is not the tank, the wheel works and no addon error occurs

### Requirement: The tank is chosen outside combat

DeckCentered SHALL choose the tank outside combat, again when the party or its roles change and when a fight ends. A choice made before a fight SHALL hold until it ends, naming a party position. An open wheel SHALL keep its shares until it closes.

#### Scenario: A role changes outside combat
- **WHEN** the tank role moves to another member outside combat and the wheel is then opened
- **THEN** that member takes the last share

#### Scenario: The party changes during combat
- **WHEN** the party changes during a fight and the wheel is opened before it ends
- **THEN** every member has exactly one share, whoever now holds the chosen position is last, and there is no empty share if nobody does
- **AND** a wheel opened after the fight follows the current tank
