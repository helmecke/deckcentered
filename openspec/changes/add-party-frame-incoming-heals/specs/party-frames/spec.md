# Spec Delta

## MODIFIED Requirements

### Requirement: Core information only

Each frame SHALL use Blizzard's party frame art and show portrait, name, health, incoming heals, power, dead or offline state and whether the member is the current target. The only auras it SHALL show are those named under "Aura selection". Values the game keeps secret SHALL NOT cause errors.

#### Scenario: Health changes in combat
- **WHEN** a member's health or power changes in combat
- **THEN** their bar follows it without a Lua error

#### Scenario: Dead or offline
- **WHEN** a member dies or disconnects
- **THEN** their frame says so

#### Scenario: Target a member
- **WHEN** the player's target becomes a member
- **THEN** only that member's frame is marked as targeted

## ADDED Requirements

### Requirement: Incoming heals on the health bar

A member's health bar SHALL show the incoming heals the game reports for that member, continuing from the current health: the player's own heals first, those of others after them, each in the game's color for it, or a color of the module's own where the game has none. The module SHALL NOT estimate heals the game does not report.

#### Scenario: Own heal and another's
- **WHEN** the game reports a heal by the player and one by someone else for a hurt member
- **THEN** the player's heal follows the current health and the other heal follows the player's, in different colors

#### Scenario: No reported heal
- **WHEN** an effect will heal a member but the game reports no incoming heal for it
- **THEN** the health bar shows none

### Requirement: Incoming heals stay within the bar

Incoming heals SHALL NOT reach past the end of the health bar, and a dead or offline member SHALL show none.

#### Scenario: Overheal
- **WHEN** the reported heals exceed the member's missing health
- **THEN** the heal segments end at the end of the health bar

#### Scenario: Full health
- **WHEN** a heal is reported for a member at full health
- **THEN** no heal segment shows

#### Scenario: Dead or offline member
- **WHEN** a member dies or disconnects while a heal is reported
- **THEN** their health bar shows no heal segment

### Requirement: Incoming heals follow the member

The heal segments SHALL follow reported heals, health, maximum health and the member behind each frame, during combat as well as outside, without a Lua error or blocked action.

#### Scenario: Heal starts and ends in combat
- **WHEN** a heal for a member is reported during combat and later ends or is cancelled
- **THEN** the segment appears and disappears without a Lua error

#### Scenario: Health changes before the heal report
- **WHEN** a member's health changes while a heal is reported, with no new report
- **THEN** the segments stay joined to the current health and within the bar

#### Scenario: Member leaves or changes place
- **WHEN** a frame's member is replaced by another
- **THEN** it shows only the new member's incoming heals

### Requirement: Incoming heal opt-out

The DeckCentered settings SHALL offer an account-wide switch for incoming heals, on by default. Turning it off SHALL hide all heal segments and leave everything else on the frames unchanged.

#### Scenario: Switched off
- **WHEN** the player turns the switch off, also during combat or open party targeting
- **THEN** the segments disappear without a blocked action and stay off after a reload

#### Scenario: Switched on again
- **WHEN** the player turns the switch on while a heal is reported
- **THEN** its segment shows at once

### Requirement: Frames work without heal prediction

If the game does not offer the heal prediction the module relies on, the frames SHALL work as they do without incoming heals.

#### Scenario: Prediction unavailable
- **WHEN** a game update removes the heal prediction
- **THEN** the frames show health, power and state without a Lua error
