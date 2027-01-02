# Spec Delta

## ADDED Requirements

### Requirement: The highlight keeps to its side while scrolling

While the right stick scrolls the list or the details, the highlight SHALL stay on an entry of that side that is at least partly visible: on its own while that is, else on one nearest to it. Where the side shows nothing to highlight, there SHALL be no highlight until it does again or the player presses the D-pad or A. The view SHALL NOT move back by itself during or after scrolling. Scrolling SHALL NOT change the selected quest.

#### Scenario: The entry leaves the list
- **WHEN** the highlighted entry is scrolled out of the list
- **THEN** a visible entry of the list is highlighted, the selected quest and the details are unchanged, and D-pad moves on from that entry

#### Scenario: Only text is left in the details
- **WHEN** the details are scrolled until they show no link or button
- **THEN** the highlight does not move to the list and the right stick keeps scrolling the details

#### Scenario: The controller is elsewhere for a moment
- **WHEN** there is no highlight for this reason and a wheel takes the controller and gives it back
- **THEN** the view stays where it was scrolled to

#### Scenario: The content is replaced afterwards
- **WHEN** after a scroll, Questie shows other content in the details and the highlighted control is gone
- **THEN** another visible control is highlighted, as without the scroll

### Requirement: Presses with the highlight scrolled away

With no highlight in view because of a scroll, D-pad SHALL move on from the remembered entry in the pressed direction and bring the result into view. A SHALL bring the remembered entry back into view, highlight it and activate nothing. X SHALL do nothing. So the view may move on such a press. B SHALL act as from the remembered entry's place.

#### Scenario: D-pad after reading far down
- **WHEN** the details were scrolled until nothing to highlight is left and the player presses D-pad down
- **THEN** the highlight moves down from the remembered entry, and the details show where it is now

#### Scenario: A after reading far down
- **WHEN** the details were scrolled until nothing to highlight is left and the player presses A
- **THEN** the details show the remembered entry again, it is highlighted and nothing is activated

#### Scenario: X after reading far down
- **WHEN** the details were scrolled until nothing to highlight is left and the player presses X
- **THEN** nothing happens and the view stays

#### Scenario: B after reading far down
- **WHEN** the details were scrolled until nothing to highlight is left and the player presses B
- **THEN** the highlight moves to the list, as from the details

## MODIFIED Requirements

### Requirement: Move the highlight

The D-pad SHALL move the highlight to the next control in its direction. Every visible control of Quests, History and the note window that a mouse click activates SHALL be reachable, except those for moving and resizing and the tabs outside the window. The D-pad SHALL NOT reach the side tabs or the tab to Questie's settings, and the highlight SHALL NOT start or rest on them. Holding a direction SHALL keep moving.

#### Scenario: From the list to the details
- **WHEN** a quest in the list is highlighted and the player presses D-pad right
- **THEN** the highlight moves to a control in the details

#### Scenario: At the edge of the window
- **WHEN** a control at the right edge of the details is highlighted and the player presses D-pad right
- **THEN** no side tab is highlighted

#### Scenario: Beyond the visible rows
- **WHEN** the last visible row is highlighted and the player presses D-pad down
- **THEN** the list scrolls and the next row is highlighted

#### Scenario: The content changes
- **WHEN** the highlighted control disappears, such as after a tab was closed
- **THEN** another visible control is highlighted, except where a right stick scroll left its side with nothing to highlight ("The highlight keeps to its side while scrolling")

### Requirement: Scroll with the right stick

The right stick SHALL scroll the list while the highlight is in it, and the details while the highlight is in them, in the toolbar or in the header; the other of the two SHALL stay. Without a highlight in view, the remembered one counts. In the note window it SHALL scroll the message, and in the question before deleting nothing. The camera SHALL stay still while the window has the controller.

#### Scenario: Read a long quest
- **WHEN** a link in the details is highlighted and the details do not fit
- **THEN** the right stick scrolls the details and the list stays

#### Scenario: Browse a long list
- **WHEN** a quest in the list is highlighted and the list does not fit
- **THEN** the right stick scrolls the list, and the details stay

#### Scenario: From the toolbar or header
- **WHEN** the highlight is on a control above the list and the details
- **THEN** the right stick scrolls the details

#### Scenario: A long note
- **WHEN** the note window is open and its message does not fit
- **THEN** the right stick scrolls the message, and its scrollbar shows the icon

#### Scenario: The side fits
- **WHEN** the list holds the highlight and fits, while the details do not
- **THEN** neither is scrolled and neither scrollbar shows the icon
