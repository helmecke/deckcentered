# Spec Delta

## MODIFIED Requirements

### Requirement: Page switches

The settings SHALL offer one switch each for the consumables page, the quest item page and the equipment page (`addon-family`). A change SHALL apply at the next opening of the wheel.

#### Scenario: Switch off a page
- **WHEN** the player switches the consumables page off and opens the wheel
- **THEN** the wheel opens on quest items, its start page then, and has no consumables page

#### Scenario: Another character
- **WHEN** the player switches a page off and logs in with another character
- **THEN** the page is off there too
