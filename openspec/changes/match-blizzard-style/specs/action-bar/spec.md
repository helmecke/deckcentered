# Spec Delta

## MODIFIED Requirements

### Requirement: Account-wide switch

The Action Bar subpage SHALL offer one switch for hiding the names (`addon-family`). It SHALL apply at once, also in combat.

#### Scenario: First use
- **WHEN** the addon runs for the first time
- **THEN** macro names are hidden on the gamepad action bars

#### Scenario: Turn it off
- **WHEN** the player turns the switch off
- **THEN** the names appear at once as the game shows them

#### Scenario: Another character
- **WHEN** the player turns the switch off and logs in with another character
- **THEN** it is off there too
