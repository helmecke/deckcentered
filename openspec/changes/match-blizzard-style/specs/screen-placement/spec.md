# Spec Delta

## ADDED Requirements

### Requirement: Placed elements stay on screen

Frames, windows, lists and wheels that the core or a module places SHALL be fully on the screen at every resolution and interface scale, moved or scaled only as far as needed, without changing a saved position. What hangs on another frame, such as a hint at a control or an aura icon, follows that frame.

#### Scenario: Less room than saved
- **WHEN** a saved position would put an element partly off the screen
- **THEN** the element is moved in, and returns to the saved position when there is room again
