## REMOVED Requirements

### Requirement: Default top-center placement
**Reason**: Its scenarios describe use without DeckCentered, which the module now requires.
**Migration**: Replaced by "Top-center placement".

### Requirement: Optional DeckCentered controls
**Reason**: The tooltip is now a DeckCentered module that requires the core.
**Migration**: Use the controls in `/dc`. The separate page under Options → AddOns is gone.

## ADDED Requirements

### Requirement: Top-center placement

The addon SHALL default to a top-center anchor with an inset below the default top HUD. It SHALL honor account-wide placement overrides and fit the card to the usable display area without overwriting the saved position.

#### Scenario: First use
- **WHEN** the addon runs with DeckCentered, no saved settings and no ImprovedForever
- **THEN** the replacement is enabled and appears at the top-center default during eligible world inspection

#### Scenario: Display changes with a saved inset
- **WHEN** a resolution or UI scale change reduces the space available at the saved position
- **THEN** the addon fits the card and effective inset to the available area while retaining the saved setting

### Requirement: DeckCentered controls

The addon SHALL require DeckCentered and offer its opt-out and placement controls under Display in `/dc`, using its own saved values. It SHALL have no settings page of its own.

#### Scenario: Adjust and reset placement
- **WHEN** the player changes an anchor or inset under Display in `/dc`
- **THEN** the addon applies and saves the placement
- **AND** resetting placement restores the top-center default

#### Scenario: Look for a separate page
- **WHEN** the player opens Options → AddOns
- **THEN** there is no tooltip page
