# Spec Delta

## ADDED Requirements

### Requirement: A scrollbar shows the right stick

In every DeckCentered window, the scrollbar that the right stick would move at that moment SHALL show the game's right stick icon, centred on the bar's handle and following it. No other scrollbar SHALL show it. It SHALL NOT take mouse input.

#### Scenario: Content that scrolls
- **WHEN** a window has the controller and the content the right stick would scroll does not fit
- **THEN** the icon is on the handle of that content's scrollbar

#### Scenario: The handle moves
- **WHEN** the content is scrolled, with the stick or the mouse
- **THEN** the icon stays centred on the handle

#### Scenario: Another part to scroll
- **WHEN** the highlight moves to where the right stick scrolls another part of the window
- **THEN** the icon moves to that part's scrollbar

### Requirement: The scrollbar icon shows only while the stick scrolls

The icon SHALL be shown only while the window has the controller and the content behind the scrollbar can scroll.

#### Scenario: Everything fits
- **WHEN** the content the right stick would scroll fits
- **THEN** there is no icon

#### Scenario: The controller is taken away
- **WHEN** the window closes, combat starts, the game menu, a wheel or the list takes the controller, or the controller interface is switched off or the controller disconnected
- **THEN** the icon is gone

### Requirement: A missing scrollbar icon costs nothing else

Where the client lacks the game's icon or its art, or the window lacks a scrollbar or its handle, there SHALL be no icon and no error, and the right stick SHALL scroll as before.

#### Scenario: No art
- **WHEN** the client does not have the icon's art
- **THEN** the window shows no icon and the right stick still scrolls

### Requirement: The scrollbar icon may cover its surroundings

The icon on a scrollbar MAY cover what the game's covers at its size: content and controls on both sides of the bar, and the bar's own arrows. A click there SHALL go through the icon. It SHALL NOT be made smaller to cover less.

#### Scenario: Content and controls beside the bar
- **WHEN** content or a control lies on either side of the scrollbar that shows the icon
- **THEN** the icon may cover part of it, keeps its size and a click reaches what is under it

#### Scenario: The handle at an end
- **WHEN** the handle is at the top or bottom of its bar
- **THEN** the icon may cover the bar's arrow there, and the arrow still takes a click

## MODIFIED Requirements

### Requirement: Hints show what works now

A window SHALL show a button's hint only while the window has the controller and the button does something there, with the icon of the controller in use, on a scrollbar with the same for all. Without the controller interface, and while the window does not have the controller, it SHALL show none. A tab button with no further tab in its direction SHALL keep its hint, greyed out. A footer MAY keep the earlier controller's icons until the window takes the controller anew.

#### Scenario: The controller is taken away
- **WHEN** the window closes, combat starts, a menu or the radial takes the controller or the controller interface is switched off
- **THEN** no hint of the window is left

#### Scenario: Last tab
- **WHEN** My Journey shows History, its last side tab that LB and RB reach
- **THEN** RB's hint is greyed out

#### Scenario: Nothing to switch
- **WHEN** History of My Journey, which has no tabs along the top, is shown
- **THEN** there are no hints for LT and RT

#### Scenario: Another controller
- **WHEN** a controller with other button icons is connected while the window is open
- **THEN** the hints at controls show its icons, and the footer does once the window has taken the controller again

#### Scenario: Scrollbar icon on another controller
- **WHEN** a controller with other button icons is in use
- **THEN** the icon on a scrollbar is the same picture as with any controller

### Requirement: Hints have the game's own sizes

A hint's icon SHALL be as wide and high as the game's own of the same kind:

| Kind | Size | As in the game's |
| --- | --- | --- |
| Side tabs (LB, RB) | 26 | Character window, side tabs |
| Tabs along the top (LT, RT) | 26 | Character window, sidebar tabs |
| Search box (Select) | 22 | talents window, search box |
| Footer | 24 | menu footer |
| Scrollbar (right stick) | 32, art 8 beyond | scrollbar hint |

#### Scenario: A window with all kinds
- **WHEN** My Journey has the controller
- **THEN** its hints have these sizes

#### Scenario: Art beyond the scrollbar icon
- **WHEN** the scrollbar icon is shown with any icon set
- **THEN** its art reaches 8 beyond it, its own size and not the 5 of an icon set with a margin

### Requirement: Hints cover nothing

An icon at a control SHALL touch neither another hint, a control, text nor a portrait; only LB and RB meet their own tab, as in the game. The icon on a scrollbar is not such an icon ("The scrollbar icon may cover its surroundings"). Where there is no room, the window SHALL make it, or the module SHALL document the limit. A hint at a control stays with that control, also off the screen.

#### Scenario: A crowded window
- **WHEN** the window is at its narrowest and has many tabs
- **THEN** no icon at a button or tab touches another, a tab, the search box, the portrait or the title, and none is smaller
