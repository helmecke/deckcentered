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

### Requirement: Aura selection

Each member frame SHALL show icons only for that member's debuffs the player can remove, short debuffs cast by a player or a player's pet, and buffs cast by the player, permanent ones included. No aura SHALL show twice, and no aura of the player or a pet. While the client does not see a member, the frame SHALL show none of their buffs and no short debuff.

#### Scenario: Member out of sight
- **WHEN** a member with the player's and somebody else's buffs and Weakened Soul is in another zone, continent or instance, and later comes back, in or out of combat
- **THEN** no buff and no Weakened Soul is shown while they are away, removable debuffs still are, and the rest returns on its own

#### Scenario: Removable and other debuffs
- **WHEN** a member has a debuff the player can remove and one the player cannot that no player cast
- **THEN** only the removable one is shown, bordered in the color of its dispel type

#### Scenario: What counts as short
- **WHEN** a player's debuff lasts 15 seconds or less, the player cannot remove it, it is no crowd control and it has no dispel type
- **THEN** it can show as the short debuff, which stands for Weakened Soul because the game cannot be asked for that by name

#### Scenario: Weakened Soul
- **WHEN** any priest's Power Word: Shield leaves a member with Weakened Soul
- **THEN** its icon is shown once, whatever the player's class, and goes when it ends

#### Scenario: Longer debuffs of players
- **WHEN** a member has Forbearance or Recently Bandaged
- **THEN** no icon shows for it

#### Scenario: Own and foreign buffs
- **WHEN** a member has a buff the player cast and one somebody else cast
- **THEN** only the player's buff is shown

#### Scenario: Long buff
- **WHEN** the player's only buff on a member lasts an hour or has no end
- **THEN** it is shown

### Requirement: Limited aura icons

A frame SHALL show at most five buffs and five debuffs. Of the debuffs, at most four SHALL be removable ones and at most one a short debuff cast by a player, and removable ones SHALL NOT keep it from showing. Buffs that run out sooner SHALL come before longer and permanent ones. An icon SHALL show the aura's picture, its remaining time as a sweep and its stacks when there are several.

#### Scenario: More buffs than room
- **WHEN** the player has six buffs on a member, one of them permanent
- **THEN** five are shown and the permanent one is left out

#### Scenario: Full debuff line
- **WHEN** a member has five removable debuffs and Weakened Soul
- **THEN** four removable ones and Weakened Soul are shown

### Requirement: Aura icon placement

In the row a frame's debuffs SHALL sit above it and the player's buffs below it, each line centered on the frame and close to the visible edge of its art. In the column both SHALL sit beside its right edge, the debuff line above the buff line; debuffs without buffs take the lower line. Removable and short debuffs SHALL form one line, removable ones first, evenly spaced. Icons SHALL NOT cover a party frame's visible art or another icon.

#### Scenario: Full row
- **WHEN** four members each have five buffs and five debuff icons in the row
- **THEN** the debuffs are above and the buffs below each frame, and no icon covers any party frame's art or another icon

#### Scenario: Only one kind
- **WHEN** a member has only buffs, or only debuffs of either kind
- **THEN** in the row each keeps its own side of the frame, and in the column the line shown is beside the frame's lower part

#### Scenario: Layout switch
- **WHEN** the player switches between row and column outside combat
- **THEN** the icons move to the new layout's places with their frames

### Requirement: Incoming heal opt-out

The DeckCentered settings SHALL offer a switch for incoming heals and absorb shields (`addon-family`). Turning it off SHALL hide all heal segments, shield segments and over-absorb glows and leave everything else on the frames unchanged.

#### Scenario: Switched off
- **WHEN** the player turns the switch off, also during combat or open party targeting
- **THEN** the segments and glows disappear without a blocked action and stay off after a reload

#### Scenario: Switched on again
- **WHEN** the player turns the switch on while a heal and a shield are reported
- **THEN** both show at once
