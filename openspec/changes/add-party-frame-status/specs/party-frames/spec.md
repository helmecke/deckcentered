# Spec Delta

## MODIFIED Requirements

### Requirement: Core information only

Each frame SHALL use Blizzard's party frame art and show portrait, name, health, incoming heals, power, dead or offline state, whether the member is the current target, whether they are out of range, their ready check answer, an incoming resurrection or summon and whether an enemy is attacking them. The only auras it SHALL show are those named under "Aura selection". Values the game keeps secret SHALL NOT cause errors.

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

### Requirement: Out-of-range members are faded

A frame SHALL be faded while the game reports its connected member as out of range or in another phase. It SHALL be fully shown when the member is in range, when the game could not check the range, and when the member is offline. Fading SHALL follow changes during combat without a blocked action.

#### Scenario: Member walks away and back
- **WHEN** a member leaves range during combat and later returns
- **THEN** their frame with its bars and aura icons fades and then shows fully again

#### Scenario: Range cannot be checked
- **WHEN** the game reports that it did not check a member's range
- **THEN** their frame is fully shown

#### Scenario: Another phase
- **WHEN** the game reports a connected member as being in another phase
- **THEN** their frame is faded

#### Scenario: Offline member
- **WHEN** a member disconnects
- **THEN** their frame says "Offline" and is not faded

### Requirement: Ready check marks

During a ready check each frame SHALL show its member's answer as waiting, ready or not ready, in the game's marks. When the check ends, a member who had not answered SHALL show as not ready, and the marks SHALL stay for ten seconds.

#### Scenario: Answers arrive
- **WHEN** a ready check starts and a member then answers
- **THEN** their mark changes from waiting to their answer

#### Scenario: Check ends
- **WHEN** the check ends while one member has not answered
- **THEN** that member shows as not ready and all marks disappear ten seconds later

#### Scenario: New check during the wait
- **WHEN** another check starts while marks of the last one still show
- **THEN** the new check's marks show and are not cleared by the earlier wait

### Requirement: Incoming resurrection and summon

A frame SHALL show when the game reports an incoming resurrection or summon for its member, in the place of the ready check mark. A ready check mark SHALL come before a summon, and a summon before a resurrection. The mark SHALL disappear when the game no longer reports it. A dead member's "Dead" text SHALL stay.

#### Scenario: Resurrection cast
- **WHEN** someone casts a resurrection on a dead member and the cast ends or is cancelled
- **THEN** the mark appears and disappears with the cast, and "Dead" stays while they are dead

#### Scenario: Summon
- **WHEN** a member is summoned and accepts or declines
- **THEN** the mark shows the pending and then the answered state for as long as the game reports it

#### Scenario: Ready check during a summon
- **WHEN** a ready check starts while a member has a pending summon
- **THEN** the ready check mark shows, and the summon mark returns once it is gone

### Requirement: Aggro mark

A frame SHALL mark its member while the game reports that an enemy is attacking them. The mark SHALL differ from the target mark in shape and place, not only in color. A dead or offline member SHALL show none.

#### Scenario: Member draws an enemy
- **WHEN** an enemy turns to a member during combat and later turns away
- **THEN** that frame's mark appears and disappears

#### Scenario: Targeted member with aggro
- **WHEN** the player targets a member who has aggro
- **THEN** both the target mark and the aggro mark can be told apart

#### Scenario: Threat not readable
- **WHEN** the game keeps a member's threat secret
- **THEN** no aggro mark shows and no Lua error occurs

### Requirement: Status marks stay readable

Status marks SHALL sit on or at the portrait and SHALL NOT cover the name, the bars, the status text or any aura icon. A faded frame's marks SHALL stay unfaded. Marks SHALL take no mouse input.

#### Scenario: Full frame
- **WHEN** a member has five buffs, five debuffs, aggro and a ready check mark
- **THEN** name, bars, status text and every aura icon stay uncovered

#### Scenario: Out of range during a ready check
- **WHEN** a member out of range answers a ready check
- **THEN** their mark is fully visible

### Requirement: Status display opt-outs

The DeckCentered settings SHALL offer two account-wide switches, both on by default: one for range fading and one for the status marks. Each SHALL apply at once and leave everything else unchanged.

#### Scenario: Fading switched off
- **WHEN** the player turns range fading off while a member is out of range, also during combat or open party targeting
- **THEN** that frame shows fully without a blocked action and stays so after a reload

#### Scenario: Marks switched off and on
- **WHEN** the player turns the status marks off and later on while a member has aggro
- **THEN** all marks disappear at once, and the current ones return

### Requirement: Frames work without status information

If the game does not offer what one of these displays relies on, or keeps its value secret where the module would have to read it, that display SHALL be absent. The frames and the other displays SHALL work, and clicks, D-pad party targeting and the wait for the end of combat SHALL be unchanged.

#### Scenario: Call unavailable
- **WHEN** a game update removes one of the calls
- **THEN** only its display is missing and no Lua error occurs
