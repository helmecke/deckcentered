# Spec Delta

## ADDED Requirements

### Requirement: Wheel sounds

Every shared wheel SHALL sound as the game's radial does, in and out of combat: when it appears, when it disappears, when its page turns and when a slot or share gets the aim mark. A wheel that is not drawn SHALL be silent.

The DeckCentered settings SHALL offer one switch for the sounds of all shared wheels, "Wheel sounds", in German "Radklänge", on the Quick wheel's subpage (`addon-family`). It SHALL apply from the next sound, also in combat.

#### Scenario: Sounds switched off
- **WHEN** the player turns the switch off and opens, pages, aims in and closes any shared wheel
- **THEN** no wheel sound plays and the wheels otherwise behave as before

#### Scenario: Open and close
- **WHEN** a wheel appears and then closes by a pick or a cancel
- **THEN** the radial's opening sound and then its closing sound play once each

#### Scenario: Turn the page
- **WHEN** the player turns the page of an open wheel
- **THEN** the radial's page sound plays once

#### Scenario: Move the aim
- **WHEN** the mark moves to another slot or share, also to a disabled slot
- **THEN** the radial's highlight sound plays once

#### Scenario: Nothing new to mark
- **WHEN** the aim stays, rests on an unset slot or an unreachable share, or the wheel is only drawn again
- **THEN** no highlight sound plays

#### Scenario: A launch is rejected
- **WHEN** a launch draws no wheel
- **THEN** no wheel sound plays

#### Scenario: A wheel turns invisible
- **WHEN** a combat-safe wheel turns invisible in combat
- **THEN** the closing sound plays once, and the hidden wheel stays silent afterwards

### Requirement: Greyed entries that are not disabled

An item greyed because it has run out, and a worn slot greyed because it is empty or its item has no use, are not disabled: they SHALL get no disabled art and can still be picked.

#### Scenario: A used-up item or an empty worn slot
- **WHEN** the Quick wheel shows an item that has run out or a worn slot that has been emptied
- **THEN** it is greyed without the disabled art and can still be picked

## MODIFIED Requirements

### Requirement: Disabled wheel entries

DeckCentered SHALL let addons mark any wheel entry or registered window as disabled. A disabled entry SHALL keep its slot, appear greyed out with the game's radial art for a disabled place, and never activate. Aiming at it SHALL mark it greyed, as the radial does. DeckCentered SHALL NOT disable or hide entries on its own because of combat.

#### Scenario: Aim at a disabled entry
- **WHEN** the player aims at a disabled entry and returns the stick to center
- **THEN** the slot is marked greyed while aimed at, nothing activates and the wheel stays open

#### Scenario: Quick wheel in combat
- **WHEN** the player opens the addon window page of the Quick wheel in combat with three registered windows, one disabled by its addon
- **THEN** all three keep their slots, one is greyed out with the disabled art and the other two can be picked

#### Scenario: Turn to a page without it
- **WHEN** the player pages from a disabled entry to a page whose slot there is enabled or unset
- **THEN** no disabled art is left over
