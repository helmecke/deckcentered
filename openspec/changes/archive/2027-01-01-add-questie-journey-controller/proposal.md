# Proposal

## Why

Questie's My Journey window lists the quests of a zone with their details, but it takes no controller input. On a Steam Deck the player can open it from the addon list and then has to use the touchpad for everything in it. Questie Gamepad does not cover this window.

## What Changes

- Add a module, **DeckCentered: Questie**, that lets the player use the My Journey window with the controller as soon as it opens: Quests with overview, zone tabs, search, list and details, and History with its notes.
- The D-pad moves a highlight that looks like Questie's own mouse hover. A selects or activates. Details change only when a quest is selected with A.
- B goes from the details to the list and from the list closes the window. Y is Questie's Back. X in the quest list shows the highlighted quest on the map. Select goes to the search field. The right stick scrolls.
- LB and RB switch between Quests and History, LT and RT between the zone tabs, with button hints at the tabs as in the game's Character window.
- After Show Map, My Journey steps aside and comes back when the map closes.
- Show the usable buttons in a footer below the window.
- Add an account-wide switch, on by default.

Out of scope: moving and resizing the window by controller, Questie's settings page and the tab that leads to it, opening an on-screen keyboard, new ways to open the window, other Questie windows such as the tracker, and changes to Questie's files or saved data beyond what its own buttons do.

## Capabilities

### New Capabilities

- `questie-journey`: how a controller player uses Questie's My Journey window.
- `native-look`: DeckCentered's windows look as the game's own do. It holds the glow of the window that has the controller.
- `controller-hints`: the size, place and choice of the controller hints in every DeckCentered window. My Journey is its first user.

### Modified Capabilities

None.

## Impact

- New package `DeckCentered_Questie`, with an entry in `tools/packages.ps1`, tests and documentation.
- `DeckCentered` gains a way for its modules to hold controller input for a window, built on the existing binding owner, blockers, stick capture and button icons. The controller list keeps its behavior.
- Depends on parts of Questie 12.23.0 that are not a public interface. A Questie update can take the controller support away until the module is adjusted; the mouse keeps working.
- No Questie code is copied. Its license asks to treat unclear parts as all rights reserved.
