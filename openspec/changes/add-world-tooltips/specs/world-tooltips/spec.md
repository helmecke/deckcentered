# World Tooltips Spec Delta

## Purpose

Make world inspection tooltips easier to read on a Steam Deck without changing how the player inspects units and objects.

## ADDED Requirements

### Requirement: Follow native world inspection

The addon SHALL replace eligible native world tooltips for units and objects. It SHALL follow the game's mouse and controller inspection lifecycle, with no tooltip based solely on a selected target. The replacement SHALL be passive and leave other tooltips and the quest tracker on their existing paths.

#### Scenario: Inspect a world subject
- **WHEN** mouse hover or controller inspection produces an eligible native tooltip for a world unit or object
- **THEN** the replacement appears for the same subject without changing the player's target or input bindings

#### Scenario: Inspection ends with a target still selected
- **WHEN** the native world tooltip is dismissed while a target is still selected
- **THEN** the replacement clears and the selected target does not keep it visible

#### Scenario: World inspection gives way to a UI tooltip
- **WHEN** the shared tooltip is repurposed for a unit frame, bag item, action bar button, or other UI element
- **THEN** the replacement clears and the UI tooltip displays natively

### Requirement: Readable inspection card

The replacement SHALL show the subject name prominently above compact, readable native tooltip details. It SHALL use a diamond portrait and level for units when the data is available, and omit unavailable portrait or level details rather than guessing.

#### Scenario: Inspect a unit with a known level
- **WHEN** the inspected unit has a readable name, tooltip details, portrait, and level
- **THEN** the card shows the name, details, diamond portrait, and level without repeating a level already represented in the card

#### Scenario: Inspect a world object
- **WHEN** the game shows a world-object tooltip with readable content
- **THEN** the card shows the object's name and details without a fabricated unit portrait or level

### Requirement: Preserve the native fallback

The addon SHALL suppress the native world tooltip only while it can show a usable replacement for the same inspection. If content is restricted, cannot fit legibly, or cannot be represented without losing essential information or interaction prompts, the addon SHALL leave or restore the native tooltip and clear any stale replacement.

#### Scenario: Data becomes restricted
- **GIVEN** the replacement is visible for a world subject
- **WHEN** the next update no longer has the readable content needed for a usable card
- **THEN** the native tooltip is visible and the old card clears

#### Scenario: An object requires native presentation
- **WHEN** an inspected object's native tooltip includes an interaction prompt that the card cannot show faithfully
- **THEN** the native tooltip displays with its prompt and no replacement competes with it

### Requirement: Default top-center placement

The addon SHALL default to a top-center anchor with an inset below the default top HUD. It SHALL honor account-wide placement overrides and fit the card to the usable display area without overwriting the saved position.

#### Scenario: First use without either addon
- **WHEN** the addon runs with no saved settings and neither DeckCentered nor ImprovedForever loaded
- **THEN** the replacement is enabled and appears at the top-center default during eligible world inspection

#### Scenario: Apply saved position without the host
- **WHEN** DeckCentered is disabled after the player sets a position and reloads
- **THEN** the addon continues to apply the saved position

#### Scenario: Display changes with a saved inset
- **WHEN** a resolution or UI scale change reduces the space available at the saved position
- **THEN** the addon fits the card and effective inset to the available area while retaining the saved setting

### Requirement: Account-wide opt-out

The addon SHALL make the replacement individually disableable without removing the package or changing other addons' settings. The enabled state SHALL persist account-wide.

#### Scenario: Disable the replacement while visible
- **WHEN** the player turns off the replacement while inspecting a world subject
- **THEN** the card clears, native presentation resumes, and the opt-out survives reload

### Requirement: Optional DeckCentered controls

The addon SHALL register its opt-out and placement controls in `/dc` through the existing optional settings provider contract. The controls SHALL use the addon's own saved values and support both load orders and toggle-only version 1 hosts.

#### Scenario: Adjust and reset placement
- **WHEN** the player changes an anchor or inset under Display in `/dc`
- **THEN** the addon applies and saves the placement
- **AND** resetting placement restores the top-center default

#### Scenario: Earlier host or later host initialization
- **WHEN** either addon loads first
- **THEN** the tooltip contributes its opt-out once after both are initialized
- **AND** it contributes placement controls only if the host supports them
