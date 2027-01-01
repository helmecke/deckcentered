# world-tooltips Specification

## Purpose

Let a Steam Deck player have the game's world inspection tooltip where it reads well, without changing it or how units and objects are inspected.

## Requirements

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

The addon SHALL suppress the native world tooltip only while it can show a usable replacement for the same inspection, and during the native fade that directly follows one. If content is restricted, cannot fit legibly, or cannot be represented without losing essential information or interaction prompts, the addon SHALL leave or restore the native tooltip and clear any stale replacement.

#### Scenario: Data becomes restricted
- **GIVEN** the replacement is visible for a world subject
- **WHEN** the next update no longer has the readable content needed for a usable card
- **THEN** the native tooltip is visible and the old card clears

#### Scenario: An object requires native presentation
- **WHEN** an inspected object's native tooltip includes an interaction prompt that the card cannot show faithfully
- **THEN** the native tooltip displays with its prompt and no replacement competes with it

### Requirement: Account-wide opt-out

The addon SHALL make the replacement individually disableable without removing the package or changing other addons' settings. The enabled state SHALL persist account-wide.

#### Scenario: Disable the replacement while visible
- **WHEN** the player turns off the replacement while inspecting a world subject
- **THEN** the card clears, native presentation resumes, and the opt-out survives reload

### Requirement: Top-center placement

The addon SHALL default to a top-center anchor with an inset below the default top HUD. It SHALL honor account-wide placement overrides and fit the card to the usable display area without overwriting the saved position.

#### Scenario: First use
- **WHEN** the addon runs with DeckCentered, no saved settings and no ImprovedForever
- **THEN** the replacement is enabled and appears at the top-center default during eligible world inspection

#### Scenario: Display changes with a saved inset
- **WHEN** a resolution or UI scale change reduces the space available at the saved position
- **THEN** the addon fits the card and effective inset to the available area while retaining the saved setting

### Requirement: DeckCentered controls

The addon SHALL require DeckCentered and offer its opt-out and placement controls on its own subpage of the DeckCentered settings, using its own saved values. It SHALL have no settings entry outside DeckCentered.

#### Scenario: Adjust and reset placement
- **WHEN** the player changes an anchor or inset on the Tooltip subpage
- **THEN** the addon applies and saves the placement
- **AND** resetting placement restores the top-center default

#### Scenario: Look for a separate page
- **WHEN** the player opens Options → AddOns
- **THEN** the tooltip page appears only under DeckCentered

### Requirement: Fade out with the native tooltip

When the game fades its world tooltip after an inspection that showed the replacement, the replacement SHALL fade out and the native tooltip SHALL stay hidden until the game hides or reuses it. When the game hides its tooltip without a fade, the replacement SHALL disappear at once.

#### Scenario: Look away from a subject
- **GIVEN** the replacement is visible for a world subject
- **WHEN** inspection ends and the game fades its tooltip
- **THEN** the replacement fades out and the native tooltip does not become visible

#### Scenario: The two fades differ in length
- **WHEN** either the replacement's fade or the native fade ends before the other
- **THEN** the replacement still completes its fade and the native tooltip still does not become visible

#### Scenario: Inspect another subject during the fade
- **WHEN** the player inspects another eligible world subject while the replacement is fading
- **THEN** the replacement shows the new subject at full opacity

#### Scenario: A UI tooltip appears during the fade
- **WHEN** the shared tooltip is used for a UI element while the replacement is fading
- **THEN** the replacement disappears at once and the UI tooltip displays natively

#### Scenario: The game hides without a fade
- **GIVEN** the replacement is visible for a world subject
- **WHEN** the game hides its tooltip without fading it
- **THEN** the replacement disappears at once

#### Scenario: The native tooltip was showing
- **GIVEN** the native tooltip is visible because no usable replacement could be shown
- **WHEN** inspection ends
- **THEN** the native tooltip fades as it does without the addon and no replacement appears

#### Scenario: Leave a UI element
- **WHEN** the game fades a tooltip that belongs to a unit frame or other UI element
- **THEN** that fade displays natively and no earlier replacement reappears
