## ADDED Requirements

### Requirement: Paddle slots of GamepadExtraButtons

While GamepadExtraButtons is installed, pressing a party spell on any of its slots, on any trigger layer, SHALL follow the same rules as a press on Blizzard's gamepad bars. Slots added during a session SHALL count once a spell is placed on them outside combat.

#### Scenario: Press a heal on a paddle in combat
- **WHEN** a player in a party with an enemy targeted presses a paddle that holds a heal during combat
- **THEN** the party wheel opens for that heal, nothing is cast yet and the enemy stays targeted

#### Scenario: Press a paddle with a trigger held
- **WHEN** the player holds LT and presses a paddle whose LT slot holds a party spell
- **THEN** the wheel opens for the spell in the LT slot

#### Scenario: Press the same spell again
- **WHEN** the wheel is open for a spell and the player presses that spell on a paddle or a bar
- **THEN** the wheel closes and nothing is cast

#### Scenario: Any other action on a paddle
- **WHEN** the player presses a paddle that holds an attack, an item, a macro or a self-only spell
- **THEN** the press works as it does without the module

#### Scenario: The slots cannot be found
- **WHEN** GamepadExtraButtons is missing or has renamed its buttons
- **THEN** no error is raised and Blizzard's gamepad bars still open the wheel

## MODIFIED Requirements

### Requirement: Presses that never open the wheel

Spells that cannot go on another player, such as self-only, pet-only, totem and purely harmful spells, SHALL work as they do without the addon. So SHALL items, player macros, spell flyouts, and presses on keyboard bars or other addons' bars, except the slots of GamepadExtraButtons.

#### Scenario: Press an unrelated action
- **WHEN** a player in a party presses a self-only spell, a pet heal, an attack, an item or a macro on a gamepad bar
- **THEN** the game handles the press normally and no wheel opens
