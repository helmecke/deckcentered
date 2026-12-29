# settings-registration Specification

## Purpose

Let independent addons contribute settings to DeckCentered while retaining ownership of their preferences.

## Requirements

### Requirement: Atomic provider registration

`DeckCentered:RegisterSettings(spec)` SHALL accept version 1, a unique provider `id`, a nonblank `name` and a nonempty ordered `settings` list. Each entry SHALL have a provider-local unique `id`, a supported `type` (`"toggle"`, `"placement"` or `"offset"`), a nonblank category and label, and callable `get` and `set` fields. IDs SHALL use letters, digits, underscores or hyphens.

#### Scenario: Register after the window opens
- **WHEN** a new provider registers valid settings while `/dc` is visible
- **THEN** registration returns `true` and its settings become available without reopening the window

#### Scenario: Reject the entire contribution
- **WHEN** a registration has an unsupported version, a duplicate provider ID, duplicate row IDs or an invalid row
- **THEN** registration returns `false` and a reason, adds no rows and preserves existing contributions

### Requirement: Provider-owned values

For toggles, DeckCentered SHALL read boolean values from the provider, request the inverse value on activation and read back the result. A failing callback or nonboolean read SHALL indicate an error on the affected row without disabling other rows.

#### Scenario: External change
- **WHEN** a provider changes a preference while the window is closed
- **THEN** reopening its category shows the provider's current value

#### Scenario: Faulty provider
- **WHEN** one provider throws an error while reading or writing a switch
- **THEN** the affected switch indicates an error and another provider's switch remains usable

### Requirement: Independent example addon

DeckClock SHALL work alone and expose visibility and 12-hour format under Display when both addons are loaded, regardless of load order. It SHALL retain both preferences account-wide.

#### Scenario: Standalone clock
- **WHEN** DeckCentered is disabled and the player enters `/deckclock`
- **THEN** the passive server clock changes visibility

#### Scenario: Either load order
- **WHEN** DeckClock loads before or after DeckCentered and both have initialized
- **THEN** each clock switch appears once and changes only its own preference
- **AND** the chosen values survive `/reload`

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
