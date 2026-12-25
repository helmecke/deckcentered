# Spec Delta

## ADDED Requirements

### Requirement: Party wheel registration

DeckCentered SHALL let an addon register a combat-safe party wheel under a unique ID. Its entries SHALL be the player and their current party members, supplied by DeckCentered. All rules for combat-safe wheels SHALL apply unless a party wheel requirement states otherwise.

#### Scenario: Register a party wheel
- **WHEN** an addon registers a valid party wheel outside combat
- **THEN** registration succeeds and nothing is added to Custom

#### Scenario: Mixed or malformed registration
- **WHEN** an addon registers a party wheel that also supplies its own entries, or reuses a registered ID
- **THEN** the method reports a reason and leaves existing wheels unchanged

### Requirement: Open a party wheel for a spell

A party wheel SHALL open only for a spell that the addon's secure code names at that moment, in or out of combat. A pick SHALL attempt that spell once on the chosen member. The addon SHALL learn whether the wheel opened, closed or could not be used.

#### Scenario: Open and pick
- **WHEN** secure addon code opens the wheel for a spell in combat and the player picks a member
- **THEN** that spell is attempted once on that member without changing the target

#### Scenario: Name the same spell again
- **WHEN** the wheel is open for a spell and is requested for the same spell
- **THEN** it closes without a pick and reports that it closed

#### Scenario: Name another spell
- **WHEN** the wheel is open for a spell and is requested for a different one
- **THEN** it stays open for the new spell with no aim

#### Scenario: No usable right stick
- **WHEN** the wheel is requested without a controller or a mapped right stick
- **THEN** nothing opens, no control is captured and the addon learns that the wheel could not be used

### Requirement: Even shares on a party wheel

A party wheel SHALL divide its full circle evenly between the player and each current party member. The player's share SHALL be centered at the top, with party positions following clockwise. Every direction outside the center SHALL belong to exactly one share, and no empty share SHALL appear.

#### Scenario: Two people
- **WHEN** the wheel opens in a party of two
- **THEN** the upper half is the player and the lower half is the other member

#### Scenario: Three to five people
- **WHEN** the wheel opens in a party of three, four or five
- **THEN** each person has a third, a quarter or a fifth of the circle

#### Scenario: Flick and spring back
- **WHEN** the player flicks at a member and the released stick springs past the center
- **THEN** the member aimed at is picked, also with two shares

### Requirement: Shares follow the party

A party wheel SHALL work out its shares each time it opens, also during combat, and SHALL keep them until it closes. A pick SHALL act on whoever holds the position at that moment.

#### Scenario: A member joins during combat
- **WHEN** a third person joins a party of two during combat and the player opens the wheel again
- **THEN** it shows three equal shares

#### Scenario: A member leaves while the wheel is open
- **WHEN** the last party position becomes empty while the wheel is open and the player picks that share
- **THEN** the wheel closes, nothing is cast, and the next open shows the smaller party

### Requirement: Member status on a party wheel

Each share SHALL show the member's name and a health bar that follows their health while the wheel is open, in and out of combat. It SHALL mark dead members and keep them selectable. If the game withholds a detail, the wheel SHALL omit it and remain usable.

#### Scenario: Health changes in combat
- **WHEN** a member loses health while the wheel is open in combat
- **THEN** their health bar shrinks without an addon error, even if the exact values are restricted

#### Scenario: A dead member
- **WHEN** a member is dead while the wheel is open
- **THEN** their share is marked as dead and can still be picked

## MODIFIED Requirements

### Requirement: Ring layout and pagination

DeckCentered SHALL render an ImprovedForever-style ring with eight slots per page. It SHALL split each named group into pages without moving entries into a different group and SHALL provide controller shoulder-button paging. Unset slots SHALL show only the wheel background, without an icon, label, selection highlight, or disabled fill. Party wheels SHALL instead use one page of even shares.

#### Scenario: A group overflows
- **WHEN** the first named group has ten entries and is followed by a second group with one entry
- **THEN** the first page contains the first eight entries, the second has the remaining two under the same group name, and the next page starts the second group
- **AND** the shoulders move between pages, with the current group and page visible

#### Scenario: An occupied slot becomes unset when paging
- **WHEN** the player pages to a page where a previously occupied slot is unset
- **THEN** the slot shows only the wheel background, with no artwork or text left over from the prior page
- **AND** if the whole page is empty, the wheel still shows its empty message

#### Scenario: Another wheel opens after a party wheel
- **WHEN** a party wheel with two shares closes and an ordinary, registered or Custom wheel opens
- **THEN** that wheel has its eight slots, with no shares or health bars left over

### Requirement: Contents are fixed during combat

DeckCentered SHALL keep the contents, order and disabled states of combat-safe wheels and Custom unchanged during combat. It SHALL accept registrations and updates made in combat and apply the latest one when combat ends. Only a party wheel's members and named spell SHALL follow each opening.

#### Scenario: Update during combat
- **WHEN** an addon replaces a wheel's contents twice during combat
- **THEN** the wheel keeps its earlier contents until combat ends
- **AND** afterwards it shows only the second replacement

#### Scenario: Register during combat
- **WHEN** an addon registers a wheel or window for the first time during combat
- **THEN** it becomes available after combat ends
