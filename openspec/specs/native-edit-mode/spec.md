# native-edit-mode Specification

## Purpose

Help players adjust the HUD with a controller while keeping WoW responsible for native layout selection and saving.

## Requirements

### Requirement: Controller editing actions

When native Edit Mode is active and eligible in gamepad mode, DeckCentered SHALL provide temporary controller bindings for the available editing actions without changing saved bindings.

#### Scenario: Select a frame
- **WHEN** the player presses LB or RB and another eligible frame is available
- **THEN** native Edit Mode selects the previous or next eligible frame respectively, skipping ineligible frames and wrapping at the ends

#### Scenario: Move a frame
- **WHEN** the player presses the D-pad with an eligible movable frame selected
- **THEN** DeckCentered delegates movement in that direction to native Edit Mode
- **AND** DeckCentered does not bind D-pad movement for the player cast bar

#### Scenario: Resize a frame
- **WHEN** the player presses LT or RT with a supported native size slider and readable numeric size on the selected frame
- **THEN** DeckCentered requests a decrease or increase respectively by one native slider step, bounded by the slider's range

#### Scenario: Editing becomes unavailable
- **WHEN** Edit Mode closes, the interface leaves gamepad mode, combat lockdown begins, the editor locks, a frame is being dragged or resized, or a supported native menu or dialog is open
- **THEN** DeckCentered's editing actions are suspended

### Requirement: Contextual native editing hints

DeckCentered SHALL show hints for available controller operations in WoW's native Edit Mode and leave layout saving to WoW. It SHALL NOT offer a separate HUD editor in `/dc`.

#### Scenario: Supported frame
- **WHEN** a player selects a movable frame with a supported size slider
- **THEN** the legend identifies selection, movement and resizing with active-device glyphs or text fallbacks

#### Scenario: Placement near other UI
- **WHEN** the preferred legend position overlaps the settings dialog or chat and a clear alternative is available among the candidate positions
- **THEN** the legend uses a clear position

#### Scenario: Editing suspended
- **WHEN** editing bindings are suspended by combat, a blocking menu or a locked editor
- **THEN** the legend is hidden until editing becomes available again
