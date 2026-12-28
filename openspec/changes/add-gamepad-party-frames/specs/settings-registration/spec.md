# Spec Delta

## MODIFIED Requirements

### Requirement: Atomic provider registration

`DeckCentered:RegisterSettings(spec)` SHALL accept version 1, a unique provider `id`, a nonblank `name` and a nonempty ordered `settings` list. Each entry SHALL have a provider-local unique `id`, a supported `type` (`"toggle"`, `"placement"` or `"offset"`), a nonblank category and label, and callable `get` and `set` fields. IDs SHALL use letters, digits, underscores or hyphens.

#### Scenario: Register after the window opens
- **WHEN** a new provider registers valid settings while `/dc` is visible
- **THEN** registration returns `true` and its settings become available without reopening the window

#### Scenario: Reject the entire contribution
- **WHEN** a registration has an unsupported version, a duplicate provider ID, duplicate row IDs or an invalid row
- **THEN** registration returns `false` and a reason, adds no rows and preserves existing contributions

## ADDED Requirements

### Requirement: Signed screen offsets

DeckCentered SHALL advertise `supportsOffset == true`. An `"offset"` item SHALL give finite default `x` and `y`, which may be negative. The host SHALL show horizontal, vertical and reset rows, read overrides through `get()` (`nil` means defaults), write them with `set(overrides)` and reset with `set(nil)`.

#### Scenario: Step an offset
- **WHEN** the player activates an offset row
- **THEN** the value advances through 0, 8, 16, 24, 32, 48, 64, 96, 128, 192, 256, 384 and 512 and their negatives in ascending order, wrapping at the end

#### Scenario: Value outside the steps
- **WHEN** the current value is not one of the steps and the row is activated
- **THEN** it becomes the next larger step, or the smallest one if none is larger

#### Scenario: Reset
- **WHEN** the player activates the reset row
- **THEN** the host calls `set(nil)`

#### Scenario: Invalid offset item
- **WHEN** an offset item has a missing or nonfinite default
- **THEN** registration rejects the entire contribution
