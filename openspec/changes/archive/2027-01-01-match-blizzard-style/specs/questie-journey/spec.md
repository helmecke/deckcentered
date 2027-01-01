# Spec Delta

## MODIFIED Requirements

### Requirement: The window takes the controller when it opens

While the game's controller interface is active, My Journey SHALL be usable with the controller as soon as it opens, however it was opened. It takes its buttons as `controller-input` says.

#### Scenario: Open from the addon list
- **WHEN** the player opens My Journey from the addon list outside combat
- **THEN** a control in the window is highlighted and the D-pad moves the highlight without a further press

#### Scenario: A button is held while the window opens
- **WHEN** the window opens while the player still holds A
- **THEN** nothing in the window is activated by that press or its release

#### Scenario: Mouse and keyboard
- **WHEN** the controller interface is off
- **THEN** the window looks and works as without the addon

### Requirement: The window gives way

The window SHALL give the controller way and take it again as `controller-input` says, and SHALL give all its buttons back when it closes.

#### Scenario: Combat starts and ends
- **WHEN** combat starts while the window is open and Questie shows the window again after the fight
- **THEN** the buttons act in the game during the fight and in the window afterwards

#### Scenario: Another addon holds a button
- **WHEN** Questie Gamepad's tracker or map journal holds one of the buttons
- **THEN** My Journey takes none until that button is free again

### Requirement: Switch and missing Questie

One switch SHALL turn the controller support off and on (`addon-family`). Without Questie, or when Questie's window lacks a part the module needs, the module SHALL leave the window as it is and take no button.

#### Scenario: Switch off while open
- **WHEN** the player turns the switch off
- **THEN** My Journey no longer takes the controller and shows no hints

#### Scenario: Questie changed
- **WHEN** a new Questie version builds the window in a way the module does not recognize
- **THEN** the window works with the mouse as before and the controller acts in the game
