# Spec Delta

## MODIFIED Requirements

### Requirement: Restoring defaults

The Settings panel's Defaults function SHALL restore every DeckCentered option with a known default and leave the others unchanged.

#### Scenario: Restore a subpage
- **WHEN** the player restores the defaults of the Tooltip subpage
- **THEN** placing world tooltips is switched on and returns to its default anchor and distances

#### Scenario: Provider without defaults
- **WHEN** the player restores defaults and a provider registered a switch without a default
- **THEN** that switch keeps its value
