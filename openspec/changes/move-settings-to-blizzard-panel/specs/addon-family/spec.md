# Spec Delta

## MODIFIED Requirements

### Requirement: Recognizable family

The core and its modules SHALL appear in the game's AddOns list under one DeckCentered group, each with an icon from the game's art. Module titles SHALL read "DeckCentered: <Module>", and the DeckCentered settings SHALL name a module by the same title.

#### Scenario: Look at the AddOns list
- **WHEN** DeckCentered, DeckCentered_Party and DeckCentered_Tooltip are installed
- **THEN** the modules "DeckCentered: Party" and "DeckCentered: Tooltip" are listed under DeckCentered

#### Scenario: Focus a module setting
- **WHEN** the player looks for a module's switch in the DeckCentered settings
- **THEN** it is on the subpage that carries the module's title
