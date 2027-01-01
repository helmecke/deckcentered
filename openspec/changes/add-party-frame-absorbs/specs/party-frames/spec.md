## ADDED Requirements

### Requirement: Absorb shield on the health bar

A member's health bar SHALL show the damage absorb shield the game reports for that member, continuing after the current health and any shown incoming heals, in the game's shield color, or a color of the module's own where the game has none, with the game's striped shield overlay. The module SHALL NOT estimate a shield the game does not report, and SHALL NOT show heal absorbs.

#### Scenario: Shielded hurt member
- **WHEN** the game reports a shield on a hurt member with no incoming heal
- **THEN** a striped segment follows the current health

#### Scenario: Shield and heals
- **WHEN** the game reports incoming heals and a shield for a hurt member
- **THEN** the shield segment follows the heal segments

#### Scenario: Shield used up
- **WHEN** the shield is consumed or expires
- **THEN** no shield segment and no stripes remain

### Requirement: Absorb shield stays within the bar

The shield segment SHALL NOT reach past the end of the health bar. While the reported shield exceeds the health missing after incoming heals, the bar SHALL show the game's over-absorb glow at its right end. A dead or offline member SHALL show neither.

#### Scenario: Full health
- **WHEN** a member at full health has a shield
- **THEN** no shield segment shows and the glow does

#### Scenario: Shield larger than the missing health
- **WHEN** the shield exceeds what the member is missing
- **THEN** the segment ends at the end of the bar and the glow shows

#### Scenario: Shield that fits
- **WHEN** the shield is smaller than what the member is missing
- **THEN** the segment shows without the glow

#### Scenario: Dead or offline member
- **WHEN** a member dies or disconnects while a shield is reported
- **THEN** their health bar shows no segment and no glow

### Requirement: Absorb shields follow the member

The segment and glow SHALL follow reported shields, heals, health, maximum health and the member behind each frame, during combat as well as outside, without a Lua error or blocked action.

#### Scenario: Shield applied in combat
- **WHEN** a member is shielded during combat and the shield later ends
- **THEN** the segment appears and disappears without a Lua error

#### Scenario: Member leaves or changes place
- **WHEN** a frame's member is replaced by another
- **THEN** it shows only the new member's shield

### Requirement: Frames work without absorb shields

If the game does not offer what the shield display relies on, the frames and incoming heals SHALL work as before. The shield display also needs the heal prediction: without it neither shows.

#### Scenario: Shield amounts unavailable
- **WHEN** a game update removes the shield amount or its clamp
- **THEN** incoming heals, health and power show without a Lua error and no shield display

## MODIFIED Requirements

### Requirement: Incoming heal opt-out

The DeckCentered settings SHALL offer a switch for incoming heals and absorb shields (`addon-family`). Turning it off SHALL hide all heal segments, shield segments and over-absorb glows and leave everything else on the frames unchanged.

#### Scenario: Switched off
- **WHEN** the player turns the switch off, also during combat or open party targeting
- **THEN** the segments and glows disappear without a blocked action and stay off after a reload

#### Scenario: Switched on again
- **WHEN** the player turns the switch on while a heal and a shield are reported
- **THEN** both show at once
