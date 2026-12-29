# settings-registration Specification

## Purpose

Let independent addons contribute settings to DeckCentered while retaining ownership of their preferences.

## Requirements

### Requirement: Atomic provider registration

`DeckCentered:RegisterSettings(spec)` SHALL accept version 1, a unique provider `id`, a nonblank `name` and a nonempty ordered `settings` list. Each entry SHALL have a provider-local unique `id`, a supported `type` (`"toggle"`, `"placement"`, `"offset"`, `"slider"` or `"dropdown"`), a nonblank category and label, and callable `get` and `set` fields. IDs SHALL use letters, digits, underscores or hyphens. The category SHALL NOT affect where an option appears.

#### Scenario: Register after the window opens
- **WHEN** a new provider registers valid settings while or after the Settings window is open
- **THEN** registration returns `true` and its subpage becomes available without a reload

#### Scenario: Reject the entire contribution
- **WHEN** a registration has an unsupported version, a duplicate provider ID, duplicate row IDs or an invalid row
- **THEN** registration returns `false` and a reason, adds no page or options and preserves existing contributions

#### Scenario: Existing registration
- **WHEN** an addon registers toggles, placements or offsets exactly as it did before native pages existed
- **THEN** registration succeeds and its options appear on its subpage

### Requirement: Provider-owned values

DeckCentered SHALL read values from the provider, send the player's choice to `set` and show the value the provider then reports. If `get` throws or returns a value of the wrong type, the option SHALL be unchangeable and its tooltip SHALL say that it failed. A failing callback SHALL be reported to WoW's error handler and SHALL NOT disable other options.

#### Scenario: External change
- **WHEN** a provider changes a preference while the Settings panel is closed
- **THEN** reopening its subpage shows the provider's current value

#### Scenario: Faulty provider
- **WHEN** one provider throws an error while reading or writing an option
- **THEN** the error is reported, and that provider's other options and all other providers remain usable

#### Scenario: Provider refuses a value
- **WHEN** a provider's `set` leaves its value unchanged
- **THEN** the control returns to the value the provider reports

### Requirement: Independent example addon

DeckClock SHALL work alone and expose visibility and 12-hour format on its own subpage when both addons are loaded, regardless of load order. It SHALL retain both preferences account-wide.

#### Scenario: Standalone clock
- **WHEN** DeckCentered is disabled and the player enters `/deckclock`
- **THEN** the passive server clock changes visibility

#### Scenario: Either load order
- **WHEN** DeckClock loads before or after DeckCentered and both have initialized
- **THEN** each clock switch appears once and changes only its own preference
- **AND** the chosen values survive `/reload`

### Requirement: Signed screen offsets

DeckCentered SHALL advertise `supportsOffset == true`. An `"offset"` item SHALL give finite default `x` and `y`, which may be negative. The host SHALL show a horizontal slider, a vertical slider and a reset button, read overrides through `get()` (`nil` means defaults), write them with `set(overrides)` and reset with `set(nil)`.

#### Scenario: Step an offset
- **WHEN** the player moves an offset slider by one step
- **THEN** the value moves to the neighboring step among 0, 8, 16, 24, 32, 48, 64, 96, 128, 192, 256, 384 and 512, their negatives and the provider's default, without wrapping at the ends

#### Scenario: Value outside the steps
- **WHEN** the saved value is not one of the steps
- **THEN** the slider shows the saved value in px and leaves it unchanged until the player moves the slider
- **AND** one step then selects the nearest step in that direction

#### Scenario: Reset
- **WHEN** the player presses the reset button
- **THEN** the host calls `set(nil)` and both sliders show the defaults

#### Scenario: Invalid offset item
- **WHEN** an offset item has a missing or nonfinite default
- **THEN** registration rejects the entire contribution

### Requirement: Slider and dropdown support

DeckCentered SHALL advertise `supportsControls == true` when it accepts the `"slider"` and `"dropdown"` types.

#### Scenario: Detect support
- **WHEN** an addon finds `supportsControls` missing on an older DeckCentered
- **THEN** it can leave these types out and still register its other options

### Requirement: Number sliders

A `"slider"` item SHALL give finite numbers `min`, `max` and `step`, with `min` below `max`, a positive `step` and a whole number of steps between them. It MAY give a `format` function that turns a value into the text beside the slider.

#### Scenario: Move a slider
- **WHEN** a slider has `min = 0`, `max = 100`, `step = 5` and value 50, and the player moves it up one step
- **THEN** the host calls `set(55)`

#### Scenario: Invalid range
- **WHEN** a slider item has `min` not below `max`, a step of zero or a range that the step does not divide
- **THEN** registration rejects the entire contribution

### Requirement: Choice dropdowns

A `"dropdown"` item SHALL give a nonempty ordered `options` list. Each option SHALL have a nonblank `label` and a unique `value`; all values SHALL be strings or all SHALL be finite numbers.

#### Scenario: Choose an option
- **WHEN** the player chooses an option
- **THEN** the host calls `set` with that option's value

#### Scenario: Invalid options
- **WHEN** a dropdown item has no options, repeated values or values of mixed types
- **THEN** registration rejects the entire contribution

### Requirement: Explanations and defaults

Any item MAY give a nonblank `tooltip` text, which SHALL be shown when its option is highlighted. A toggle, slider or dropdown MAY give a `default`, which SHALL be valid for its type.

#### Scenario: Highlight an option
- **WHEN** the player highlights an option with a tooltip
- **THEN** the explanation is shown with the option's name

#### Scenario: Invalid default
- **WHEN** a toggle's default is not a boolean, a slider's lies outside its range or a dropdown's is not among its options
- **THEN** registration rejects the entire contribution

### Requirement: Declared dependencies

Any item MAY name an earlier toggle or dropdown of the same provider as its `parent`. The item SHALL be changeable only while a parent toggle is on, or a parent dropdown has the value given as `parentValue`, and the parent itself is changeable.

#### Scenario: Chain of dependencies
- **WHEN** a position depends on a layout choice, which depends on a main switch, and the main switch is turned off
- **THEN** both the layout choice and the position are greyed out at once

#### Scenario: Invalid parent
- **WHEN** an item names an unknown, later or unsuitable parent, or a dropdown parent without one of its values
- **THEN** registration rejects the entire contribution
