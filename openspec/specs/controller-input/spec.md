# controller-input Specification

## Purpose

Let a controller player rely on every DeckCentered window and list to take the controller and give it back in the same way. Wheels are not covered: their input is `controller-wheel`'s.

## Requirements

### Requirement: A used press does nothing else

While a DeckCentered window or list has the controller, a press that it uses SHALL NOT also act in the game, and moving the character SHALL keep working. It SHALL NOT change the player's saved bindings.

#### Scenario: Use a button in a window
- **WHEN** a window or list has the controller and the player presses a button it uses
- **THEN** only the window or list acts, and no action bar slot is used

#### Scenario: Walk meanwhile
- **WHEN** the player moves the left stick while a window or list has the controller
- **THEN** the character moves

### Requirement: Held buttons act nowhere

A button that is held while a window or list takes the controller SHALL do nothing there until it is pressed anew. When a press of the player's makes it give the controller back, that button SHALL stay with it until let go, so that its release reaches nothing else.

#### Scenario: A button is held while the window opens
- **WHEN** a window opens while the player still holds A
- **THEN** nothing in it is activated by that press or its release

#### Scenario: Close with a button held
- **WHEN** the player closes a window or list with B and holds the button
- **THEN** B does nothing in the game until it has been let go

### Requirement: Give the controller way

A window or list SHALL give all buttons back at once when combat starts, the radial or a wheel opens, another window, menu or list takes the controller, the controller interface goes off or the controller is disconnected. It SHALL NOT take them while one of these holds. One that stays open SHALL take them again once none holds.

#### Scenario: Combat starts
- **WHEN** combat starts while a window or list has the controller
- **THEN** its buttons act in the game at once and nothing is activated

#### Scenario: The menu is gone
- **WHEN** a window stayed open while a game menu had the controller and the menu closes
- **THEN** the window has the controller again

### Requirement: Nothing is left behind

Once a window or list has given the controller back, every control SHALL do in the game what it did before, without a reload and without the game reporting a blocked action.

#### Scenario: Interact afterwards
- **WHEN** the player has used a window or list, closed it and interacts with a character
- **THEN** the interaction works and no blocked action is reported
