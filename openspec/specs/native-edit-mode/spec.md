# native-edit-mode Specification

## Purpose

Help players adjust the HUD with a controller while keeping WoW responsible for native layout selection and saving.

## Requirements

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
