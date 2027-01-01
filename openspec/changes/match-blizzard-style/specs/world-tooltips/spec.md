# Spec Delta

## MODIFIED Requirements

### Requirement: Account-wide opt-out

The player SHALL be able to switch the replacement off (`addon-family`) without removing the package or changing other addons' settings.

#### Scenario: Disable the replacement while visible
- **WHEN** the player turns off the replacement while inspecting a world subject
- **THEN** the card clears, native presentation resumes, and the opt-out survives reload

### Requirement: Top-center placement

The addon SHALL default to a top-center anchor with an inset below the default top HUD. It SHALL honor account-wide placement overrides and fit the card to the usable display area (`screen-placement`).

#### Scenario: First use
- **WHEN** the addon runs with DeckCentered, no saved settings and no ImprovedForever
- **THEN** the replacement is enabled and appears at the top-center default during eligible world inspection

#### Scenario: Display changes with a saved inset
- **WHEN** a resolution or UI scale change reduces the space available at the saved position
- **THEN** the addon fits the card and effective inset to the available area while retaining the saved setting
