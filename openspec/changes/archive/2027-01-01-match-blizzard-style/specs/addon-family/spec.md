# Spec Delta

## ADDED Requirements

### Requirement: Switches

Each module SHALL offer a switch for its improvement on its subpage of the DeckCentered settings. Every switch for an improvement of a module or the core SHALL be on by default and persist account-wide. A change SHALL apply without a reload; what the game restricts in combat SHALL apply when the fight ends.

#### Scenario: First use
- **WHEN** a module or a new switch runs for the first time
- **THEN** its improvement is on

#### Scenario: Another character
- **WHEN** the player turns a switch off and logs in with another character
- **THEN** it is off there too

### Requirement: Missing parts

Where the client or another addon lacks a part that the core or a module draws from or changes, what needs that part SHALL be left as without DeckCentered, unless a capability states what is shown instead. The rest SHALL keep working and no error SHALL be raised.

#### Scenario: A game update removes a part
- **WHEN** the client lacks a frame, picture, sound, word or function that one feature needs
- **THEN** no Lua error occurs and every other feature works
