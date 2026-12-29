# Spec Delta

## ADDED Requirements

### Requirement: Named layout choice

The module's settings SHALL offer the layout as a choice between Row and Column, with Row as the default. A layout saved before this choice existed SHALL be kept.

#### Scenario: Choose the column
- **WHEN** the player chooses Column outside combat
- **THEN** the frames change to the column at once

#### Scenario: Update with a saved column
- **WHEN** the player had "Party frames in a column" switched on before the update
- **THEN** the choice shows Column and the frames stay in a column
