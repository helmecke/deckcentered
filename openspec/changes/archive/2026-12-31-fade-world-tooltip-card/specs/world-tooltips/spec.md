# Spec Delta

## ADDED Requirements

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

## MODIFIED Requirements

### Requirement: Preserve the native fallback

The addon SHALL suppress the native world tooltip only while it can show a usable replacement for the same inspection, and during the native fade that directly follows one. If content is restricted, cannot fit legibly, or cannot be represented without losing essential information or interaction prompts, the addon SHALL leave or restore the native tooltip and clear any stale replacement.

#### Scenario: Data becomes restricted
- **GIVEN** the replacement is visible for a world subject
- **WHEN** the next update no longer has the readable content needed for a usable card
- **THEN** the native tooltip is visible and the old card clears

#### Scenario: An object requires native presentation
- **WHEN** an inspected object's native tooltip includes an interaction prompt that the card cannot show faithfully
- **THEN** the native tooltip displays with its prompt and no replacement competes with it
