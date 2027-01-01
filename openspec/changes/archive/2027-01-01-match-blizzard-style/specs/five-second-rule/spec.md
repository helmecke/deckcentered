# Spec Delta

## MODIFIED Requirements

### Requirement: Account-wide switch

The Five Second Rule subpage SHALL offer one switch for the marker (`addon-family`). It SHALL apply at once, also in combat.

#### Scenario: First use
- **WHEN** the addon runs for the first time and the player completes a spell that costs mana
- **THEN** the marker is shown

#### Scenario: Turn it off while it moves
- **WHEN** the player turns the switch off while the marker is moving
- **THEN** the marker disappears at once and later spells show none

#### Scenario: Another character
- **WHEN** the player turns the marker off and logs in with another character
- **THEN** it is off there too
