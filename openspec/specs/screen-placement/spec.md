# screen-placement Specification

## Purpose

Let providers expose placement controls for addon-owned elements while retaining ownership of their saved preferences.

## Requirements

### Requirement: Placement support in version 1

DeckCentered SHALL advertise placement support with `DeckCentered.supportsPlacement == true`. A `type = "placement"` item SHALL provide a default `anchor` from the nine WoW frame points, finite nonnegative default `x` and `y` distances in UIParent units, and an `editable` table enabling at least one of `anchor`, `x` or `y`.

#### Scenario: Register placement controls
- **WHEN** a provider registers a valid placement item
- **THEN** the host adds one row per enabled field, in anchor, horizontal inset and vertical inset order, followed by a reset row in the same category

#### Scenario: Invalid placement in a mixed contribution
- **WHEN** a provider submits a valid toggle together with a placement item that has invalid defaults or no enabled fields
- **THEN** registration rejects the entire contribution without adding either item

### Requirement: Provider-owned placement preferences

DeckCentered SHALL read placement overrides through `get()` and use defaults when it returns `nil`. It SHALL send edits through `set(overrides)` and reset through `set(nil)`.

#### Scenario: Change anchor
- **WHEN** the player activates the anchor row
- **THEN** the host advances through `TOPLEFT`, `TOP`, `TOPRIGHT`, `LEFT`, `CENTER`, `RIGHT`, `BOTTOMLEFT`, `BOTTOM` and `BOTTOMRIGHT`, wrapping to the first anchor
- **AND** restores both inset values to the provider defaults in the update

#### Scenario: Change an inset
- **WHEN** the player activates an inset row on a noncentered axis
- **THEN** the inset advances through 0, 8, 16, 24, 32, 48, 64, 96, 128, 192 and 256 UIParent units, wrapping to 0 or starting there if the current value is outside the sequence

#### Scenario: Centered axis
- **WHEN** the selected anchor centers an axis with an inset row
- **THEN** the row shows that the axis is centered and activation does not call the setter

#### Scenario: Reset
- **WHEN** the player activates the reset row
- **THEN** the host calls `set(nil)` so the provider can restore its defaults

### Requirement: Independent DeckClock placement

DeckClock SHALL save placement account-wide and apply it with or without DeckCentered. Its default position SHALL be top center, 8 UIParent units below the top edge.

#### Scenario: Reload without DeckCentered
- **WHEN** the player reloads with DeckCentered disabled after choosing a nondefault clock position
- **THEN** DeckClock applies the saved placement independently

#### Scenario: Available screen area changes
- **WHEN** a display size or UI scale change leaves too little room for the saved clock inset
- **THEN** DeckClock reapplies placement with the inset fitted to the available space without overwriting the saved inset

#### Scenario: Toggle-only version 1 host
- **WHEN** DeckClock registers with a version 1 host that does not advertise placement support
- **THEN** DeckClock contributes only its visibility and format toggles
