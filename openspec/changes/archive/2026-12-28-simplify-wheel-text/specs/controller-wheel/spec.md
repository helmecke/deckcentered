# Spec Delta

## ADDED Requirements

### Requirement: Page text only on wheels with several pages
A shared wheel with more than one page SHALL show above the ring its title, the current group and page, page dots and a prompt for each shoulder it uses for paging. A wheel with one page, including every party wheel, SHALL show nothing above the ring, neither text nor bar.

#### Scenario: One page
- **WHEN** a wheel with one page opens with the open method, as a registered wheel or as Custom
- **THEN** neither its title nor its group name shows, and there is nothing else above the ring

#### Scenario: Several pages
- **WHEN** a wheel with two or more pages opens
- **THEN** its title, the current group and page, the dots and the prompts of the shoulders it uses for paging show above the ring

#### Scenario: A wheel with several pages came before
- **WHEN** a one-page or party wheel opens after a wheel with several pages
- **THEN** nothing of the earlier wheel's title, dots or prompts shows

### Requirement: Nothing below the ring
No shared wheel SHALL show anything below the ring: no name of the aimed entry, no aim or close hint and no bar. The aim SHALL still be marked on the ring, and B and the launcher SHALL close the wheel as before.

#### Scenario: Aim at an entry
- **WHEN** the player aims at an entry or a member
- **THEN** it is marked on the ring and no text or bar appears below the ring

#### Scenario: Open without an aim
- **WHEN** any shared wheel is open
- **THEN** no hint about aiming or closing shows

### Requirement: Spell in the middle of a party wheel
An open party wheel SHALL show, in the open middle, the icon of the spell it will cast with the spell's name below it, in and out of combat. The icon SHALL be round, with the rim of the gamepad action bar's buttons. Icon and name together SHALL be vertically centered and stay inside the middle. The name SHALL take at most two lines. No other wheel SHALL show a spell there.

#### Scenario: Open for a spell
- **WHEN** a party wheel opens for a spell, in or out of combat
- **THEN** that spell's icon and name show in the middle

#### Scenario: Round like the action bar
- **WHEN** a party wheel shows a spell's icon
- **THEN** the icon is round, inside the same rim art as a gamepad action bar button

#### Scenario: The rim art is missing
- **WHEN** the client does not have the rim art
- **THEN** the icon stays round, without a rim

#### Scenario: Centered
- **WHEN** the name takes one or two lines, or there is only an icon or only a name
- **THEN** what shows is vertically centered in the middle

#### Scenario: No icon
- **WHEN** the spell has no icon
- **THEN** neither icon nor rim shows, and the name shows alone

#### Scenario: Another spell while open
- **WHEN** the player presses a different party spell while the wheel is open
- **THEN** the icon and name change to that spell

#### Scenario: Long name
- **WHEN** the spell's name is too long for one line
- **THEN** it wraps to a second line and stays inside the middle

#### Scenario: Another wheel opens after a party wheel
- **WHEN** a party wheel closes and an ordinary, registered or Custom wheel opens
- **THEN** no spell icon or name shows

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
- **AND** if the whole page is empty, the wheel still shows its empty message in the open middle

#### Scenario: Another wheel opens after a party wheel
- **WHEN** a party wheel with two shares closes and an ordinary, registered or Custom wheel opens
- **THEN** that wheel has its eight slots, with no shares or health fills left over

### Requirement: Custom shows only registered addon windows
DeckCentered SHALL ship a single built-in wheel named Custom through its public wheel API. A separate public registry SHALL accept opt-in window entries with a unique ID, display title, icon and open callback. Custom SHALL automatically offer only registered windows, alphabetically by title, and SHALL show an empty message when none are registered.

#### Scenario: Two addons opt in
- **WHEN** two independent addons register windows in reverse alphabetical order and the player next opens Custom without configuring its contents
- **THEN** both windows appear once in alphabetical order
- **AND** selecting one opens just that addon's registered window

#### Scenario: The registry is empty
- **WHEN** no addon has registered a window and the player opens Custom
- **THEN** Custom tells the player in the open middle of the ring that no addon windows are registered and offers no actions
