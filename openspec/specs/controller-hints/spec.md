# controller-hints Specification

## Purpose

Let a controller player read what their buttons do in DeckCentered's windows, from hints as large as the game's own and placed as its own are. These rules hold for every DeckCentered module that shows controller hints. Wheels are not windows here: their page prompts, and that they have no footer, are `controller-wheel`'s.

## Requirements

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

### Requirement: A footer action can be missing on one entry

A footer MAY name an action on every entry of a kind, also on one that lacks it. Pressing it there SHALL do no other action than the first half of the named one, such as X selecting the quest it would show on the map.

#### Scenario: Entry without the action
- **WHEN** a selected quest without a map is highlighted in My Journey and the player presses X
- **THEN** the footer offers the map and nothing happens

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

### Requirement: A hint keeps its size

Sizes are UI units at the interface's scale, whatever the window's own scale. A hint SHALL NOT be made smaller to fit. Where an icon set draws a margin around its art, the art SHALL reach 5 beyond the icon on every side, as in the game.

#### Scenario: Icons with a margin
- **WHEN** the controller's icons are drawn with a margin
- **THEN** each icon keeps its size and its art reaches 5 beyond it

### Requirement: Hints have their place by kind

LB SHALL be above the first side tab and RB below the last, against them. LT SHALL be left of the first and RT right of the last tab of a row, and Select left of a search box, each with a gap. The footer SHALL be below the window, also while a dialog of that window has the controller.

#### Scenario: Tabs and search box
- **WHEN** a window with side tabs, a row of tabs and a search box has the controller
- **THEN** LB, RB, LT, RT and Select are at these places

#### Scenario: Dialog of the window
- **WHEN** the note window of My Journey has the controller
- **THEN** the footer stays below My Journey

### Requirement: Hints cover nothing

An icon at a control SHALL touch neither another hint, a control, text nor a portrait; only LB and RB meet their own tab, as in the game. The icon on a scrollbar is not such an icon ("The scrollbar icon may cover its surroundings"). Where there is no room, the window SHALL make it, or the module SHALL document the limit. A hint at a control stays with that control, also off the screen.

#### Scenario: A crowded window
- **WHEN** the window is at its narrowest and has many tabs
- **THEN** no icon at a button or tab touches another, a tab, the search box, the portrait or the title, and none is smaller

### Requirement: The footer names the other buttons

While a window or one of its dialogs has the controller, a footer in the look of the game's menu footer SHALL show, with a short label each, the buttons that can be used at that moment and have no hint at a control. A button whose hint belongs to a control that is not shown MAY be left without one. Their order SHALL be A, X, Y, the D-pad, and B last. The footer SHALL stay on the screen, also where it then lies over its window.

#### Scenario: Order
- **WHEN** the footer of My Journey shows A, Y, the D-pad and B
- **THEN** they stand in this order

#### Scenario: Window at the edge of the screen
- **WHEN** the window reaches the bottom of the screen
- **THEN** the footer is still fully visible

### Requirement: The footer uses the game's words

While the D-pad moves the highlight, the footer SHALL show it with the game's own "Navigate". The controller list is the exception: its footer shows Select and Close only, as the game's drawer menu does (`addon-drawer`). Which labels are the game's words is `native-look`'s; the others MAY be a module's own.

#### Scenario: A field has the cursor
- **WHEN** the cursor is in a text field
- **THEN** the footer shows no D-pad

#### Scenario: Highlight moves
- **WHEN** the D-pad moves the highlight in My Journey
- **THEN** the footer shows it as "Navigate" in the game's language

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
