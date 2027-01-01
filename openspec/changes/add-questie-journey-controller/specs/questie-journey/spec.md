# Spec Delta

## Purpose

Let controller players use Questie's My Journey window, so that browsing quests, their details and the player's history needs neither mouse nor touchpad.

## ADDED Requirements

### Requirement: The window takes the controller when it opens

While the game's controller interface is active, My Journey SHALL be usable with the controller as soon as it opens, however it was opened. A press that the window uses SHALL NOT also act in the game. Moving the character SHALL keep working.

#### Scenario: Open from the addon list
- **WHEN** the player opens My Journey from the addon list outside combat
- **THEN** a control in the window is highlighted and the D-pad moves the highlight without a further press

#### Scenario: A button is held while the window opens
- **WHEN** the window opens while the player still holds A
- **THEN** nothing in the window is activated by that press or its release

#### Scenario: Mouse and keyboard
- **WHEN** the controller interface is off
- **THEN** the window looks and works as without the addon

### Requirement: The window gives way

The window SHALL give all its buttons back when it closes, combat starts, the radial opens, another window or menu of the game takes the controller, the controller interface is switched off or the controller is disconnected. If it is still open, it SHALL take them again once none of these holds.

#### Scenario: Combat starts and ends
- **WHEN** combat starts while the window is open and Questie shows the window again after the fight
- **THEN** the buttons act in the game during the fight and in the window afterwards

#### Scenario: Another addon holds a button
- **WHEN** Questie Gamepad's tracker or map journal holds one of the buttons
- **THEN** My Journey takes none until that button is free again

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
- **THEN** another visible control is highlighted

### Requirement: The highlight looks like Questie's mouse hover

The highlighted control SHALL look as it does under the mouse, including its tooltip. Only one control SHALL look so at a time. The selected quest SHALL keep Questie's own look for it. The tooltip SHALL be hidden after A until the highlight moves again.

#### Scenario: Highlight and selection differ
- **WHEN** the player selects a quest and moves the highlight two rows down
- **THEN** the selected quest looks selected and the other row looks hovered

#### Scenario: Questie refreshes the list
- **WHEN** Questie updates the rows while one is highlighted
- **THEN** the same entry stays highlighted, if it is still there

### Requirement: A selects

A SHALL do what a left click on the highlighted control does. Moving the highlight SHALL NOT change the details, open or close a header or switch a page. After a quest is selected, the highlight SHALL stay on it.

#### Scenario: Browse and select
- **WHEN** the player moves over three quests and presses A on the third
- **THEN** the details change once, to the third quest, and Questie's Back does not lead to the quests passed over

#### Scenario: Header
- **WHEN** the player presses A on a header of the list
- **THEN** it collapses or expands and stays highlighted

### Requirement: B steps back and closes

B SHALL move the highlight from the details to the list. From the list and every other place in the window it SHALL close the window.

#### Scenario: From the details
- **WHEN** a link in the details is highlighted and the player presses B twice
- **THEN** the first press returns to the list and the second closes the window

### Requirement: Y goes back in Questie

On the Quests page Y SHALL do what Questie's Back arrow does, and nothing while that arrow cannot be used.

#### Scenario: After a link
- **WHEN** the player opened a quest through a link in the details and presses Y
- **THEN** the quest shown before is shown again

### Requirement: X shows the quest on the map

X SHALL select the highlighted quest of the quest list, if it is not selected, and then do what Show Map in its details does. If Questie offers no map for it, the quest SHALL only be selected.

#### Scenario: Quest with a map
- **WHEN** a quest that is not selected is highlighted and the player presses X
- **THEN** the map opens at that quest

#### Scenario: Quest without a map
- **WHEN** Questie offers no Show Map for the highlighted quest
- **THEN** its details are shown and no map opens

### Requirement: My Journey returns after the map

When the map opens from My Journey, the window SHALL hide so that the map can be used with the controller. When the map closes, the window SHALL come back with the same quest selected and highlighted, after combat if the player is fighting. It SHALL NOT come back after anything else closed it.

#### Scenario: Look and return
- **WHEN** the player uses Show Map and then closes the map
- **THEN** My Journey is open again at the same quest and takes the controller

#### Scenario: Map opened otherwise
- **WHEN** the player closes My Journey, opens the map and closes it
- **THEN** My Journey stays closed

### Requirement: Switch the side tabs

LB and RB SHALL switch between Quests and History. Their button hints SHALL be shown above the first and below the last of these tabs, as in the game's Character window and at the size the game gives them there, and greyed out where there is no further tab. The tab that opens Questie's settings SHALL stay with the mouse.

#### Scenario: To History
- **WHEN** Quests is shown and the player presses RB
- **THEN** History is shown and the hint below the tabs is greyed out

### Requirement: Switch the zone tabs

On the Quests page LT and RT SHALL select the previous and next tab along the top, including the overview behind the plus. Their button hints SHALL be shown at both ends of the tabs, at that size and with a gap to them, and greyed out where there is no further tab.

#### Scenario: Next zone
- **WHEN** two zone tabs are open, the first is shown and the player presses RT
- **THEN** the second zone is shown and a control in it is highlighted

#### Scenario: History
- **WHEN** History is shown
- **THEN** LT and RT do nothing and their hints are not shown

### Requirement: Scroll with the right stick

The right stick SHALL scroll the details while the highlight is in them or in the list, and otherwise the page that holds the highlight. The camera SHALL stay still while the window has the controller.

#### Scenario: Read a long quest
- **WHEN** a quest in the list is highlighted and its selected details do not fit
- **THEN** the right stick scrolls the details and the highlight stays in the list

### Requirement: Select goes to the search

Select SHALL put the cursor into Questie's search field from everywhere in My Journey, and SHALL show Quests first if History is shown. Pressing it again SHALL take the cursor out. Its button hint SHALL be shown left of the search field, as large as in the game's talents window. In the note window and the question before deleting it SHALL do nothing.

#### Scenario: From the details
- **WHEN** a link in the details is highlighted and the player presses Select
- **THEN** the cursor is in the search field and the details are unchanged

#### Scenario: From History
- **WHEN** History is shown and the player presses Select
- **THEN** Quests is shown and the cursor is in the search field

### Requirement: Type into a field

A on a search or note field SHALL put the cursor into it, and B SHALL take it out without closing the window. While the cursor is in a field, the other buttons SHALL do nothing in the window, except Select in the search field.

#### Scenario: Search
- **WHEN** the player presses A on the search field, types with the Steam keyboard and presses B
- **THEN** Questie's results for the text are shown and the highlight can move to them

### Requirement: Notes

The player SHALL be able to open the note window, fill it in, add the note and delete a note with the controller. In the note window B SHALL close it and return to My Journey, keeping what was typed. In the question before deleting, D-pad left and right SHALL choose, A SHALL answer and B SHALL answer No.

#### Scenario: Delete by mistake
- **WHEN** the player chooses to delete a note and presses B at the question
- **THEN** the note is kept and the highlight is back in My Journey

### Requirement: History filter

A on History's filter SHALL show its choices in DeckCentered's controller list. Picking one SHALL do what picking it with the mouse does.

#### Scenario: Only notes
- **WHEN** the player picks the notes in the list
- **THEN** History shows only notes, the filter shows that choice and the window has the controller again

### Requirement: The header row makes room for the button hints

While the game's controller interface is active and the module is switched on, the search field and the zone tabs SHALL move so that the hints touch neither each other nor a tab, the search field or the portrait, and no tab leaves the window. Otherwise Questie's own layout SHALL be in place. The row SHALL NOT jump back because the controller is elsewhere for a moment.

#### Scenario: Tabs are laid out anew
- **WHEN** a zone tab is added, closed or switched, or the window is resized
- **THEN** the gaps to the hints stay

#### Scenario: Mouse and keyboard
- **WHEN** the controller interface is not active
- **THEN** the search field and the zone tabs are where Questie puts them

#### Scenario: Filter list, map or combat
- **WHEN** one of them takes the controller while the window is open
- **THEN** the header row stays where it is

### Requirement: Button hints

While the window has the controller, a footer below it SHALL show the buttons that can be used at that moment with short labels, using the icons of the controller in use. While the D-pad moves the highlight, it SHALL show the D-pad with the game's own "Navigate" label, between the face buttons and B. It SHALL stay on the screen, fit under the narrowest window and SHALL be hidden while the window does not have the controller.

#### Scenario: A field has the cursor
- **WHEN** the cursor is in a text field
- **THEN** the footer shows no D-pad

#### Scenario: The place changes
- **WHEN** the highlight moves from the quest list to the details
- **THEN** the footer no longer shows X for the map and shows B as the way back

### Requirement: The window with the controller glows

While My Journey, its note window or the question before deleting a note has the controller, that window SHALL show the glow the game draws around its focused windows, in the colour and opacity of the game's Gamepad settings, following a change at once. The glow SHALL go whenever the controller is given back. It SHALL follow a moved or resized window, take no mouse input and cover no button hint, side tab or footer.

#### Scenario: Open with the controller
- **WHEN** My Journey takes the controller
- **THEN** it glows in the chosen colour and opacity

#### Scenario: Setting changed while shown
- **WHEN** the player changes the glow's colour or opacity in the game's settings
- **THEN** the glow changes with it

#### Scenario: Note window
- **WHEN** the note window opens over My Journey
- **THEN** the note window glows and My Journey does not

#### Scenario: Controller given back
- **WHEN** the window closes, combat starts, a wheel, the filter's list or a game menu opens, the controller is switched off or the module's switch is turned off
- **THEN** no glow is left

#### Scenario: The client cannot draw it
- **WHEN** the game's glow template or its art is missing
- **THEN** the window works with the controller without a glow and raises no error

### Requirement: Switch and missing Questie

One account-wide switch, on by default, SHALL turn the controller support off and on without a reload. Without Questie, or when Questie's window lacks a part the module needs, the module SHALL leave the window as it is, raise no error and take no button.

#### Scenario: Switch off while open
- **WHEN** the player turns the switch off
- **THEN** My Journey no longer takes the controller and shows no hints

#### Scenario: Questie changed
- **WHEN** a new Questie version builds the window in a way the module does not recognize
- **THEN** the window works with the mouse as before and the controller acts in the game
