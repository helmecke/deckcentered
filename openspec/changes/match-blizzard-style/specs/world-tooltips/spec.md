# Spec Delta

## ADDED Requirements

### Requirement: Reaction and difficulty colors

A unit's name SHALL be white on the strip of the game's target frame, tinted by the unit's reaction as that frame tints it. As on that frame, the level of a unit the player can attack SHALL show in the game's difficulty color, any other in gold. Where the game does not tell the addon the reaction, the strip SHALL stay untinted; where it does not tell whether the player can attack or how hard the unit is, the level SHALL stay gold.

#### Scenario: A hostile creature
- **WHEN** the player inspects a hostile creature far above their level
- **THEN** its name is on a red strip and its level in the color of a much stronger enemy

#### Scenario: A unit the player cannot attack
- **WHEN** the player inspects a friendly character or another friendly player
- **THEN** its level is gold, as on the target frame

#### Scenario: Another player tapped the creature
- **WHEN** the inspected creature is one the player gets no credit for
- **THEN** the strip is grey, as the target frame's

#### Scenario: The reaction is restricted
- **WHEN** the game keeps the unit's reaction or difficulty from addons
- **THEN** the card shows with a white name, only what is kept back falls back, to an untinted strip for the reaction and a gold level for the difficulty, and no error occurs

## MODIFIED Requirements

### Requirement: Readable inspection card

The replacement SHALL show the subject name prominently above readable native tooltip details, on the plate of the button hints, with a gold line between. Units SHALL have a round ringed portrait with the level ringed at its foot when the data is available, never guessed; objects no portrait or strip. The card SHALL show no health and SHALL stay readable without any of its art.

#### Scenario: Inspect a unit with a known level
- **WHEN** the inspected unit has a readable name, tooltip details, portrait, and level
- **THEN** the card shows the name, details, round portrait and level without repeating a level already represented in the card

#### Scenario: Inspect a world object
- **WHEN** the game shows a world-object tooltip with readable content
- **THEN** the card shows the object's name and details above and below the gold line, without a portrait, level or strip

#### Scenario: Art is missing
- **WHEN** the client lacks one of the card's pictures
- **THEN** the card shows readably without it

### Requirement: Account-wide opt-out

The player SHALL be able to switch the replacement off (`addon-family`) without removing the package or changing other addons' settings.

#### Scenario: Disable the replacement while visible
- **WHEN** the player turns off the replacement while inspecting a world subject
- **THEN** the card clears, native presentation resumes, and the opt-out survives reload

### Requirement: Top-center placement

The addon SHALL default to a top-center anchor with an inset below the default top HUD. It SHALL honor account-wide placement overrides and fit the card to the usable display area (`screen-placement`).

#### Scenario: First use
- **WHEN** the addon runs with DeckCentered, no saved settings and no ImprovedForever
- **THEN** the replacement is enabled and appears at the top-center default during eligible world inspection

#### Scenario: Display changes with a saved inset
- **WHEN** a resolution or UI scale change reduces the space available at the saved position
- **THEN** the addon fits the card and effective inset to the available area while retaining the saved setting
