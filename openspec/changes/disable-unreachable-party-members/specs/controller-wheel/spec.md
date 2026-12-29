# Spec Delta

## ADDED Requirements

### Requirement: Unreachable shares on a party wheel
A party wheel SHALL grey out the share of a member the named spell cannot reach: portrait, health fill and name. The fill SHALL still follow their health, and a dead member SHALL keep the word "Dead". Such a share SHALL never be lit. This SHALL follow the member live while the wheel is open, in and out of combat.

#### Scenario: A member is out of reach at opening
- **WHEN** a party wheel opens while a member is out of the spell's reach
- **THEN** that share is grey, shows their health as far as before and is not lit when aimed at
- **AND** the other shares look and pick as before

#### Scenario: A member moves while the wheel is open
- **WHEN** a member leaves the spell's reach and later returns while the wheel stays open
- **THEN** the share turns grey and then takes its class color again, without reopening the wheel

#### Scenario: Another spell is named
- **WHEN** the open wheel switches to a spell with a different reach
- **THEN** the shares show the new spell's reach

### Requirement: Letting go on an unreachable share
Letting go on an unreachable share SHALL pick nothing and leave the wheel open. B and naming the same spell again SHALL close the wheel. The one exception is in combat, for a member the spell as named can still target: the wheel SHALL close and hand the pick to the game.

#### Scenario: Let go and aim again
- **WHEN** the player lets go outside combat on a member out of range, or in or out of combat, with a heal, on a member who is not drawn, and flicks at a reachable member straight away, not across the wheel, also with the stick still deflected from springing back
- **THEN** the wheel stayed open and the second flick casts on that member

#### Scenario: Cancel after letting go
- **WHEN** the wheel stayed open after a let-go on a greyed share and the player presses B or the same spell again
- **THEN** the wheel closes and nothing is cast

#### Scenario: Out of range in combat
- **WHEN** the player lets go in combat on a member who is only out of range
- **THEN** the wheel closes and the game is asked to cast on that member

#### Scenario: Turn to a reachable member
- **WHEN** the player turns the held stick from a greyed share to a reachable one and lets go once it is lit
- **THEN** the spell is attempted on the lit member

#### Scenario: A dead or distant member the spell may target, in combat
- **WHEN** the player lets go in combat on a dead member who is not drawn or offline while dead members are named as reachable, or on an offline member while members at any distance are
- **THEN** the wheel closes and the game is asked to cast on that member

### Requirement: The next aim after a refused pick
After a let-go that left the wheel open, the next aim SHALL work at once, whether or not the stick has returned to center. Until the stick has rested, only these SHALL be ignored: an aim more than 135 degrees from the refused one and, where the stick reads too near center to tell its aim, a pressed direction more than 90 degrees from it.

#### Scenario: The stick springs back after a refusal
- **WHEN** after such a let-go the stick springs past center and sends a direction press and release of its own, in or out of combat, with two to five shares
- **THEN** nothing is picked, not the player's share either, and the wheel stays open

#### Scenario: Flick to the opposite side
- **WHEN** after such a let-go the stick has rested and the player flicks at a reachable member on the opposite side
- **THEN** the spell is attempted on that member

### Requirement: A fight starting or ending with a party wheel open
A party wheel that stays open as a fight starts or ends SHALL keep greying by the current reach. From the fight's start, a member back in range SHALL be pickable even if out of range when it started. From its end, letting go on a member out of range SHALL again leave the wheel open.

#### Scenario: The fight starts
- **WHEN** a member out of range as the fight starts comes back into range and the player picks them
- **THEN** the spell is attempted on that member

#### Scenario: The fight ends
- **WHEN** the fight ends with the wheel open and the player lets go on a member who is out of range
- **THEN** nothing is picked and the wheel stays open

## MODIFIED Requirements

### Requirement: Contents are fixed during combat

DeckCentered SHALL keep the contents, order and disabled states of combat-safe wheels and Custom unchanged during combat. It SHALL accept registrations and updates made in combat and apply the latest one when combat ends. Only a party wheel's members and named spell SHALL follow each opening, and only its unreachable shares SHALL follow the game while it is open.

#### Scenario: Update during combat
- **WHEN** an addon replaces a wheel's contents twice during combat
- **THEN** the wheel keeps its earlier contents until combat ends
- **AND** afterwards it shows only the second replacement

#### Scenario: Register during combat
- **WHEN** an addon registers a wheel or window for the first time during combat
- **THEN** it becomes available after combat ends

### Requirement: Open a party wheel for a spell

A party wheel SHALL open only for a spell that the addon's secure code names at that moment, in or out of combat. A pick SHALL attempt that spell once on the chosen member. The addon SHALL learn whether the wheel opened, closed or could not be used. The addon MAY say that the spell also reaches hostile or dead members, or members at any distance; otherwise only living members the game lets the player help are reachable.

#### Scenario: Open and pick
- **WHEN** secure addon code opens the wheel for a spell in combat and the player picks a member within reach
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

#### Scenario: A spell named without its reach
- **WHEN** an addon names a spell and says nothing about its reach, and the player picks a hostile or dead member
- **THEN** nothing is cast and the wheel stays open

### Requirement: Member status on a party wheel

Each share SHALL show the member's portrait and name, and SHALL fill with their class color from the hub to the rim in proportion to their health while the wheel is open, in and out of combat. Missing health SHALL show the plain wheel. The fill SHALL NOT cover the rims, dividers, portrait or name. It SHALL mark dead members, who are selectable when the spell reaches them. If the game withholds a detail, the wheel SHALL omit it and remain usable.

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
- **WHEN** a member within the spell's reach is dead while the wheel is open for a resurrection
- **THEN** their share has no fill, their portrait is grey, the word "Dead" shows, and they can still be picked

### Requirement: Aimed share on a party wheel

A party wheel SHALL mark the share the player aims at by lighting that share's own inner border, along its rim, hub and both sides, in the stock wheel's lit art. No other share SHALL be lit, and an unreachable share SHALL NOT be. The fill SHALL end inside the inner border, lit or not, and SHALL NOT be tinted. The mark SHALL NOT cover the portrait or name, and SHALL disappear when nothing is aimed at.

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
