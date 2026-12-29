# Spec Delta

## MODIFIED Requirements

### Requirement: Placement support in version 1

DeckCentered SHALL advertise placement support with `DeckCentered.supportsPlacement == true`. A `type = "placement"` item SHALL provide a default `anchor` from the nine WoW frame points, finite nonnegative default `x` and `y` distances in UIParent units, and an `editable` table enabling at least one of `anchor`, `x` or `y`.

#### Scenario: Register placement controls
- **WHEN** a provider registers a valid placement item
- **THEN** the host adds one control per enabled field, in the order anchor dropdown, horizontal inset slider and vertical inset slider, followed by a reset button on the same subpage

#### Scenario: Invalid placement in a mixed contribution
- **WHEN** a provider submits a valid toggle together with a placement item that has invalid defaults or no enabled fields
- **THEN** registration rejects the entire contribution without adding either item

### Requirement: Provider-owned placement preferences

DeckCentered SHALL read placement overrides through `get()` and use defaults when it returns `nil`. It SHALL send edits through `set(overrides)` and reset through `set(nil)`.

#### Scenario: Change anchor
- **WHEN** the player chooses another of the nine anchors in the dropdown
- **THEN** the host applies that anchor
- **AND** restores both inset values to the provider defaults in the update, and the sliders show them

#### Scenario: Change an inset
- **WHEN** the player moves an inset slider by one step on a noncentered axis
- **THEN** the inset moves to the neighboring step among 0, 8, 16, 24, 32, 48, 64, 96, 128, 192 and 256 UIParent units and the provider's default, without wrapping at the ends

#### Scenario: Inset outside the steps
- **WHEN** the saved inset is not one of the steps
- **THEN** the slider shows the saved inset in px and leaves it unchanged until the player moves the slider
- **AND** one step then selects the nearest step in that direction

#### Scenario: Centered axis
- **WHEN** the selected anchor centers an axis with an inset slider
- **THEN** the slider is greyed out, reads that the axis is centered and does not call the setter

#### Scenario: Reset
- **WHEN** the player presses the reset button
- **THEN** the host calls `set(nil)` so the provider can restore its defaults, and all placement controls show them
