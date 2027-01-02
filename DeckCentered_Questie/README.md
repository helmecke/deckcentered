DeckCentered: Questie lets you use Questie's My Journey window in World of Warcraft Forever with a controller: quests with their zones, search and details, and your history with its notes.

## What it does

While the game's controller interface is active, My Journey takes the controller as soon as it opens, however you opened it. You move a highlight with the D-pad that looks like Questie's own mouse hover, tooltip included. A footer below the window shows the buttons you can use where you are, the D-pad as **Navigate** among them, and Select, Back, Close and No read as in the game's own footers, in your language. The buttons for the tabs and the search are shown beside them, as large as in the game's own windows. To make room for them, the search field and the zone tabs move a little while the controller interface is active. The window that has the controller glows like the game's own windows, in the colour and opacity chosen in the game's Gamepad settings. With mouse and keyboard the window is as before.

| Button | What it does |
| --- | --- |
| D-pad | Move the highlight. Holding a direction keeps moving, and a list scrolls along. It does not reach the tabs outside the window, as in the game's Character window. |
| **A** | Do what a left click does. Moving alone never changes the details. |
| **B** | From the details to the list, and from anywhere else close the window. |
| **X** | On a quest of the quest list: show it on the map. |
| **Y** | Questie's Back arrow. |
| **LB** / **RB** | Quests or History. |
| **LT** / **RT** | The previous or next zone tab, and the overview behind the plus. |
| Right stick | Scroll where the highlight is: the list, or else the details; in the note window the message. The camera stays still. |
| Select (**View** on the Steam Deck) | Put the cursor into the search field, or take it out. |

Moving your character keeps working.

**Scrolling.** The right stick scrolls the list while the highlight is in it, and the details while the highlight is in them or above the two panes; the other one stays, and so does the selected quest. The scroll bar it would move shows the game's right stick icon on its handle; where that part fits, there is none and nothing scrolls. The highlight stays on that side, on a visible entry. Where nothing there can be highlighted any more, such as plain text far down in the details, there is no highlight and the view stays where you scrolled it. D-pad then moves on from the entry you were on, and **A** brings it back into view without activating it; **X** does nothing and **B** works as from that entry.

**The map.** After **X** or **Show Map**, My Journey steps aside so that you can use the map. When you close the map, the window comes back where you left it, after the fight if you are in one. It does not come back if anything else closed it. A quest for which Questie offers no map is only selected.

**Search and text fields.** **A** on a field puts the cursor into it; type with the Steam keyboard (**Steam** + **X** on the Steam Deck). **B** takes the cursor out without closing the window. While the cursor is in a field, the other buttons do nothing in the window, except Select in the search field.

**Notes.** The note button on History opens Questie's note window. The right stick scrolls a long message wherever the highlight is. **B** closes it and keeps what you typed. Questie puts the cursor into the title when the window opens, so the first **B** only leaves the field. In the question before deleting a note, D-pad left and right choose, **A** answers and **B** answers No.

**The filter.** **A** on History's filter lists its choices in DeckCentered's controller list.

The window gives its buttons back when it closes, in combat, while the radial, a wheel, another window or a menu of the game has the controller, and while the controller is switched off or disconnected. It also takes none while Questie Gamepad's tracker or map journal holds one of them.

## How to use the addon

1. Copy the `DeckCentered` and `DeckCentered_Questie` folders to `World of Warcraft/_forever_/Interface/AddOns/`, with Questie installed, and start the game. It is on by default.
2. Open My Journey as usual, such as from the addon list or with Questie's key binding.
3. To switch the controller support off or on, type `/dc` and select the **Questie** subpage. The switch applies to all your characters, at once.

## Limits

- Moving and resizing the window, and Questie's settings with the tab that leads to them, stay with the mouse.
- The addon opens no on-screen keyboard.
- Questie offers no interface for this, so the addon relies on how Questie 12.23.1 builds the window. A Questie update can take the controller support away until this addon is adjusted; the mouse keeps working. If the side tabs, the mark of the shown tab, the list or the details are missing, the window takes no button; another change can cost single functions.
- With the moved tabs Questie has room for one zone tab fewer at some window widths; it then closes the last one earlier when you open another.
- Tooltips of some rows in the details open at the mouse pointer, as they do with the mouse.
- The right stick icon on a scroll bar is as large as the game's, so it can cover what lies beside the bar and the bar's arrows; clicks go through it. It is the same picture for every controller.
- Tried in the game: the D-pad stays in the details, **LT** / **RT** switch zones, **B** takes only the cursor out of the search field, closing the map returns to the same quest, the filter list is in front, all buttons work after closing and when combat starts, and the glow, the button icons, the moved tabs and the Navigate hint look right. Everything else, the scrolling by side and the scroll bar icon among it, is checked against the source of Forever and of Questie, and with simulated tests. Whether LT and RT arrive when you use them as modifiers is unknown.

### Questie names relied on

In Questie 12.23.1: `QuestieJourneyFrame`, the side tabs' buttons `QuestieJourneyFrame_Tab_quests_Button`, `..._history_Button` and `..._settings_Button` and the tabs' `Selected`, the window's `dragBar` and `resizeGrip`, `QuestieJourneyNoteFrame` and its `CloseButton`; the list rows' `Label`, `Note`, `isSelected` and `fillTooltip`, the zone tabs' `tab.isSelected` and `Close`, the plus tab's `Plus`, the anchors of the search field and the zone tabs' bar, a details row's `ShowMap`; the unnamed `MinimalScrollBar` beside each scroll box (in the note window beside the box's parent) with its `Track.Thumb`; and through `QuestieLoader`, `QuestiePopup.FindVisible` with the question `QUESTIE_DELETE_NOTE_CONFIRM` and its `Button1` and `Button2`, `JourneyWindow.ShowAgain` and `JourneyLinks.FillTooltip`.
