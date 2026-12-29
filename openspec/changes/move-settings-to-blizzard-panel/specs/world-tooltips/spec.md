# Spec Delta

## MODIFIED Requirements

### Requirement: DeckCentered controls

The addon SHALL require DeckCentered and offer its opt-out and placement controls on its own subpage of the DeckCentered settings, using its own saved values. It SHALL have no settings entry outside DeckCentered.

#### Scenario: Adjust and reset placement
- **WHEN** the player changes an anchor or inset on the Tooltip subpage
- **THEN** the addon applies and saves the placement
- **AND** resetting placement restores the top-center default

#### Scenario: Look for a separate page
- **WHEN** the player opens Options → AddOns
- **THEN** the tooltip page appears only under DeckCentered
