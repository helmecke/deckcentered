# Spec Delta

## MODIFIED Requirements

### Requirement: Player control

The feature SHALL have one switch in the DeckCentered settings (`addon-family`). While off, every press SHALL behave as it does without the addon.

#### Scenario: Turn it off
- **WHEN** the player turns the feature off outside combat and presses a heal in a party
- **THEN** the game handles the press normally, also after a reload and on other characters

#### Scenario: Turn it off during combat
- **WHEN** the player turns the feature off during combat
- **THEN** the switch shows off at once and presses stop opening the wheel when combat ends
