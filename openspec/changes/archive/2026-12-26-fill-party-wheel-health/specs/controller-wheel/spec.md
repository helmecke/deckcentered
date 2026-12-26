# Spec Delta

## ADDED Requirements

### Requirement: Aimed share on a party wheel

A party wheel SHALL mark the share the player aims at by lighting that share's own inner border, along its rim, hub and both sides, in the stock wheel's lit art. No other share SHALL be lit. The fill SHALL end inside the inner border, lit or not, and SHALL NOT be tinted. The mark SHALL NOT cover the portrait or name, and SHALL disappear when nothing is aimed at.

#### Scenario: Aim at a yellow class
- **WHEN** the player aims at a Rogue's share
- **THEN** the inner border of that share only lights up, and its fill keeps the Rogue's class color and stays inside the border

#### Scenario: Aim moves on
- **WHEN** the aim moves from one share to another
- **THEN** only the newly aimed share's border is lit

#### Scenario: Aim at a damaged member
- **WHEN** the player aims at a share whose member is at half health
- **THEN** the filled and the missing part of the share look as they did before, and only the border is lit

#### Scenario: Lit art does not load
- **WHEN** the client cannot load the stock lit art
- **THEN** the aimed share is still marked

### Requirement: Smooth edges on a party wheel

The edges of a party wheel's health fill and lit border SHALL be smooth, without stair steps, and lie evenly along the border.

#### Scenario: Edges against the border
- **WHEN** a party wheel shows fills at full and partial health and an aimed share
- **THEN** the rim, hub, divider and health edges and the lit border look smooth, and the gap between a fill and the border has the same width all along each edge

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
- **THEN** that wheel has its eight slots, with no shares or health fills left over

### Requirement: Member status on a party wheel

Each share SHALL show the member's portrait and name, and SHALL fill with their class color from the hub to the rim in proportion to their health while the wheel is open, in and out of combat. Missing health SHALL show the plain wheel. The fill SHALL NOT cover the rims, dividers, portrait or name. It SHALL mark dead members and keep them selectable. If the game withholds a detail, the wheel SHALL omit it and remain usable.

#### Scenario: Health changes in combat
- **WHEN** a member loses health while the wheel is open in combat
- **THEN** their fill shrinks toward the hub without an addon error, even if the exact values are restricted

#### Scenario: Half health
- **WHEN** a member has half their health
- **THEN** their color reaches about halfway from the hub to the rim, and the plain wheel shows beyond it

#### Scenario: Nearly full health
- **WHEN** a living member is missing a little health
- **THEN** the fill stops visibly short of the rim, and it reaches the rim only at full health

#### Scenario: Withheld class
- **WHEN** the game withholds a member's class
- **THEN** their share fills in green and still follows their health

#### Scenario: A dead member
- **WHEN** a member is dead while the wheel is open
- **THEN** their share has no fill, their portrait is grey, the word "Dead" shows, and they can still be picked
