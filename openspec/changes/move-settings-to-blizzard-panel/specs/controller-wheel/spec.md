# Spec Delta

## MODIFIED Requirements

### Requirement: Cancellation and input cleanup

DeckCentered SHALL cancel a wheel on B, a press of the launcher that opened it, the opening of Blizzard's wheel, or loss of eligible controller input. It SHALL release temporary input ownership on close, interruption or reload and SHALL NOT change saved bindings. It SHALL preserve native Menu handling.

#### Scenario: Cancel while aimed
- **WHEN** a player aims at an entry and presses B or the launcher that opened the wheel before returning the stick to center
- **THEN** the wheel closes and returning the stick to center does not invoke the callback

#### Scenario: Focus changes or UI reloads
- **WHEN** a higher-priority UI takes input focus, the controller disconnects or the UI reloads while the wheel is open
- **THEN** no wheel callback or combat action runs and the temporary wheel controls and selection do not persist
- **AND** if another UI takes focus during combat, a combat-safe wheel becomes invisible, cannot pick and does not reappear when that UI closes

#### Scenario: Launch in combat while another UI owns input
- **WHEN** the player presses the launcher of a combat-safe wheel or Custom in combat while another UI owns input
- **THEN** nothing is drawn or picked, and the wheel does not appear or become usable when the other UI closes
- **AND** the buttons the wheel takes stay taken, with the stick setting off, until one press of B, the same launcher or Menu, or the end of the fight releases all of them and restores the player's value

#### Scenario: The controller mapping changes during combat
- **WHEN** the mapping loses or moves the right stick during combat
- **THEN** an open combat-safe wheel or Custom becomes invisible and cannot pick
- **AND** a launch is rejected like one made while another UI owns input: nothing is drawn or picked
- **AND** with the right stick mapped as before, or after the fight, a new launch works
- **AND** a stick release handled before the game reports the change MAY still pick the entry that was aimed at

#### Scenario: Launch outside combat while another UI owns input
- **WHEN** the player presses that launcher outside combat while another UI owns input
- **THEN** no control is captured

#### Scenario: A direction is held when the wheel becomes invisible
- **WHEN** a combat-safe wheel becomes invisible in combat while a stick direction is held, and that direction's release arrives at once, later or never
- **THEN** it picks nothing
- **AND** the pad's buttons, including B and Menu, do nothing until the wheel has dropped its aim, normally within about 0.4 seconds of the stick centering and longer in a stutter

#### Scenario: A release arrives long after the stick has rested
- **WHEN** a direction's release arrives after the stick has stayed centered for about 0.4 seconds
- **THEN** nothing is picked, and a new aim picks as usual

#### Scenario: The game refuses to switch the setting off for a hidden wheel
- **WHEN** a combat-safe wheel becomes invisible in combat and the game keeps the stick setting on
- **THEN** it still cannot pick
- **AND** from a stick direction's press until the wheel drops its aim, the pad's buttons, including B and Menu, do nothing; letting the stick rest frees them

#### Scenario: Disconnect reports a neutral stick
- **WHEN** disconnecting the opening controller while aimed at a callback entry produces a neutral sample before the disconnect notification
- **THEN** DeckCentered does not treat the first neutral sample alone as an intentional release
- **AND** a disconnect notification or loss of the opening device before confirmation discards the pending selection without invoking it

#### Scenario: Existing Menu interaction
- **WHEN** the player presses Menu once or repeatedly from normal gameplay with the wheel closed
- **THEN** every press reaches WoW normally

