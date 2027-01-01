# Spec Delta

## MODIFIED Requirements

### Requirement: The footer uses the game's words

While the D-pad moves the highlight, the footer SHALL show it with the game's own "Navigate". The controller list is the exception: its footer shows Select and Close only, as the game's drawer menu does (`addon-drawer`). Which labels are the game's words is `native-look`'s; the others MAY be a module's own.

#### Scenario: A field has the cursor
- **WHEN** the cursor is in a text field
- **THEN** the footer shows no D-pad

#### Scenario: Highlight moves
- **WHEN** the D-pad moves the highlight in My Journey
- **THEN** the footer shows it as "Navigate" in the game's language
