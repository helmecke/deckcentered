# five-second-rule Specification

## Purpose

Show on the game's player frame how much of the five second pause in Spirit regeneration is left after the player spends mana, in the look of the game's own interface.

## Requirements

### Requirement: Marker on the mana bar

When the player completes a spell that costs mana, the addon SHALL move a marker along the mana bar of the game's player frame from its right end to its left end in five seconds, at a constant speed. The marker SHALL disappear when the five seconds end.

#### Scenario: Spend mana
- **WHEN** the player completes a spell that costs mana
- **THEN** the marker appears at the right end of the mana bar and moves left

#### Scenario: Halfway
- **WHEN** two and a half seconds have passed since that spell and no other spell has cost mana
- **THEN** the marker is in the middle of the mana bar

#### Scenario: Five seconds pass
- **WHEN** five seconds have passed since the last spell that cost mana
- **THEN** no marker is shown

### Requirement: What starts the marker

Each completed spell of the player that costs mana SHALL start the marker again from the right end. Spells without a mana cost, interrupted spells and spells of other units SHALL not affect it.

#### Scenario: Spend mana again
- **WHEN** the marker is moving and the player completes another spell that costs mana
- **THEN** the marker starts again from the right end with the full five seconds

#### Scenario: Spell without a mana cost
- **WHEN** the marker is moving and the player completes a spell that costs no mana
- **THEN** the marker continues unchanged

#### Scenario: Interrupted spell
- **WHEN** a spell that costs mana is interrupted before it completes
- **THEN** no marker starts

#### Scenario: In combat
- **WHEN** the player's amount of mana is hidden from addons
- **THEN** a spell that costs mana still starts the marker

### Requirement: Only on the player's mana

The marker SHALL be visible only while the bar shows the player's own mana. The five seconds SHALL keep running while it is not visible.

#### Scenario: Druid changes form and back
- **WHEN** a druid shifts into cat form, which costs mana, and leaves the form three seconds later without spending mana again
- **THEN** no marker is shown in cat form
- **AND** on leaving the form the marker appears two fifths of the mana bar away from its left end

#### Scenario: Return after the pause
- **WHEN** a druid leaves the form more than five seconds after last spending mana
- **THEN** no marker is shown

#### Scenario: Vehicle
- **WHEN** the player frame shows a vehicle in place of the player
- **THEN** no marker is shown

### Requirement: The game's own look

The marker SHALL use the picture of the game's current cast bar marker and stay within the height of the mana bar. The addon SHALL add no text, sound or other visible element, SHALL take no mouse or controller input, and SHALL leave the mana bar and its text as they are.

#### Scenario: Point at the mana bar
- **WHEN** the player points at or clicks the mana bar while the marker moves
- **THEN** the player frame responds as it does without the addon

#### Scenario: Marker cannot be drawn
- **WHEN** the client lacks something the marker needs
- **THEN** no marker is shown, no error is raised and the player frame is unchanged

### Requirement: Account-wide switch

The addon SHALL require DeckCentered and offer one switch on its own subpage of the DeckCentered settings. The marker SHALL be on by default. The choice SHALL apply at once, also in combat, and persist account-wide.

#### Scenario: First use
- **WHEN** the addon runs for the first time and the player completes a spell that costs mana
- **THEN** the marker is shown

#### Scenario: Turn it off while it moves
- **WHEN** the player turns the switch off while the marker is moving
- **THEN** the marker disappears at once and later spells show none

#### Scenario: Another character
- **WHEN** the player turns the marker off and logs in with another character
- **THEN** it is off there too
