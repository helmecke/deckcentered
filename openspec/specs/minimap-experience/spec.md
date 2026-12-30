# minimap-experience Specification

## Purpose

Show the player's experience as a thin ring around the minimap, in place of the game's own experience bar, so that progress is readable at a glance on a small screen.

## Requirements

### Requirement: Experience ring

The addon SHALL draw a thin gold ring around the outside of the game's round minimap. The ring SHALL start at the top and fill clockwise by the share of the current level already earned, over a dark track. It SHALL move, scale, fade and hide with the minimap, and SHALL show no numbers.

#### Scenario: Part of a level earned
- **WHEN** the player has earned a quarter of the experience for the current level
- **THEN** the gold fill runs from the top to the right-hand side of the minimap
- **AND** the rest of the ring is dark

#### Scenario: Minimap changes size
- **WHEN** the player changes the minimap's size or position in Edit Mode
- **THEN** the ring stays around the minimap

### Requirement: Passive ring

The ring SHALL take no mouse or controller input, and the minimap and its buttons SHALL keep working as without it.

#### Scenario: Use a minimap button under the ring
- **WHEN** the player points at or clicks a minimap button that the ring passes
- **THEN** the button responds as it does without the ring

### Requirement: Rested experience

The ring SHALL show rested experience as a paler gold stretch that begins where the fill ends, and SHALL end that stretch at the top of the ring when it reaches beyond the current level.

#### Scenario: Rested within the level
- **WHEN** the player has earned 40% of the level and has rested experience worth 15% of it
- **THEN** a paler stretch runs from 40% to 55% of the ring

#### Scenario: Rested beyond the level
- **WHEN** rested experience reaches past the end of the current level
- **THEN** the paler stretch fills the rest of the ring

#### Scenario: No rested experience
- **WHEN** the player has no rested experience
- **THEN** only the gold fill and the dark track are shown

### Requirement: Response to gained experience

When experience is gained, the fill SHALL slide to its new place and its tip SHALL light up briefly. Outside such a change the ring SHALL be still, apart from a steady soft glow at the tip.

#### Scenario: Gain experience
- **WHEN** the player gains experience within the level
- **THEN** the fill slides forward and its tip lights up, and both end within about a second

#### Scenario: Log in or reload
- **WHEN** the player enters the world
- **THEN** the ring shows the current experience at once, without sliding

### Requirement: Response to a level up

When the player gains a level and can still earn experience, one gold sweep SHALL run around the ring and the fill SHALL start again from the top.

#### Scenario: Gain a level
- **WHEN** the player reaches a level below the maximum
- **THEN** a sweep runs once around the ring
- **AND** the fill then shows the experience earned in the new level

### Requirement: No ring without experience to earn

The addon SHALL show the ring only while the game itself would show an experience bar and the player's experience can be read.

#### Scenario: Reach the maximum level
- **WHEN** the player reaches the maximum level
- **THEN** the ring disappears

#### Scenario: Turn experience gain off and on
- **WHEN** the player turns experience gain off
- **THEN** the ring disappears, and returns when experience gain is on again

### Requirement: The game's experience bar gives way

While the ring is shown, the game's experience bar, its frame and its tooltip SHALL not appear. Bars for anything else, such as a tracked reputation, SHALL stay visible and usable. The space of the hidden bar SHALL stay reserved.

#### Scenario: Only experience is tracked
- **WHEN** the ring is shown and the game would show only its experience bar
- **THEN** no bar and no empty bar frame is visible, and pointing at its place shows no tooltip

#### Scenario: Start tracking a reputation
- **WHEN** the ring is shown and the player starts tracking a reputation
- **THEN** the reputation bar appears complete with its frame, and the experience bar stays hidden

#### Scenario: Stop tracking a reputation
- **WHEN** the ring is shown and the player stops tracking the reputation
- **THEN** its bar disappears and the experience bar does not appear in its place

### Requirement: The game's experience bar returns

The game's experience bar SHALL return to its normal look and input whenever the ring is not shown, and while Edit Mode is open.

#### Scenario: Turn the ring off
- **WHEN** the player turns the ring off below the maximum level
- **THEN** the ring disappears and the game's experience bar is back without a reload

#### Scenario: Minimap hidden
- **WHEN** the minimap, and the ring with it, is hidden
- **THEN** the game's experience bar is visible until the minimap returns

#### Scenario: Ring cannot be drawn
- **WHEN** the client lacks something the ring needs
- **THEN** the ring stays away and the game's experience bar is left unchanged

#### Scenario: Edit Mode
- **WHEN** the player opens Edit Mode with the ring on
- **THEN** the game's experience bar is visible for editing, and is hidden again after Edit Mode closes

### Requirement: Account-wide switch

The addon SHALL require DeckCentered and offer one switch for the ring on its own subpage of the DeckCentered settings. The ring SHALL be on by default. The choice SHALL apply at once, also in combat, and persist account-wide.

#### Scenario: First use
- **WHEN** the addon runs for the first time on a character below the maximum level
- **THEN** the ring is shown

#### Scenario: Another character
- **WHEN** the player turns the ring off and logs in with another character
- **THEN** the ring is off there too
