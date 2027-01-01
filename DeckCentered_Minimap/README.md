DeckCentered: Minimap shows your experience in World of Warcraft Forever as a thin gold ring around the minimap, in place of the game's experience bar, and lets you open the addons of the game's addon drawer with a controller instead of through minimap icons.

## What it does

The ring starts at the top of the game's round minimap and fills clockwise with the experience you have earned in the current level, over a dark track. Rested experience shows as a paler stretch ahead of the fill and ends at the top when it reaches past the level. The ring moves, scales, fades and hides with the minimap, takes no mouse or controller input and shows no numbers.

When you gain experience, the fill slides forward and its tip lights up for about a second. On a level up one gold sweep runs around the ring and the fill starts again from the top. Logging in or reloading shows the current value at once.

There is no ring at the maximum level or while experience gain is off, and none when the game would show no experience bar for another reason. An account whose experience is banked at its level limit gets no ring either, because the game's bar explains that state.

## The addon drawer

The game collects addons in a drawer at the minimap: the small button with a number below the calendar. No controller control opens it. This module adds the following.

**Opening the list.** While the controller interface is active, open the gamepad radial and turn to the page with Calendar and Clock. **Addons** sits below Clock. Aim at it and let the stick return to center: the radial closes and a list of the drawer's addons opens, with the same names, icons and order, where the game opens its drawer. In combat the entry is greyed out with the radial's art for a disabled place, and picking it does nothing. The radial's own entries stay as they are, and so does the game's drawer for the mouse.

The entry is only there while the drawer button is visible, so not while the drawer is empty, and only while the page has two free places. Questie Gamepad uses the first one, this module the last.

**Using the list.** The list glows like the game's menus, in the colour and opacity chosen in the game's Gamepad settings. D-pad up and down move the selection and go round at both ends; a long list scrolls. **A** opens the selected addon and **B** closes the list. These four buttons do nothing else while the list is open; moving and turning still work, and you can also click a row with the mouse. The list closes without opening anything when combat starts, the radial or a wheel opens, another window or menu of the game takes the controller, or the controller interface is switched off or the controller disconnected.

**What opening does.** It is a left click on the addon: on its minimap icon where it has one, also a hidden one, so Questie opens My Journey, and otherwise on its drawer entry. What that does is up to the addon.

**Minimap icons.** Addon icons that the drawer can open leave the minimap, for controller and mouse players alike. Icons made with the common icon library (LibDBIcon) get a drawer entry if they have none; a click on it does what a click on the icon does. An icon you switched off in its own addon is neither shown nor added.

These buttons stay on the minimap: the game's own, such as tracking, mail, calendar, clock and the drawer button, and every button an addon made itself that cannot be told with certainty to belong to a drawer entry. Names are compared, not pictures or places. If the client has no drawer, the game has switched it off or another addon hides its button, all icons stay.

A hidden icon can no longer show you anything, so badges and changing pictures, such as Questie's warning badge, are not seen until you turn the switch off.

The module reads other addons' settings but never changes them. With the switch off, each icon is back as its addon wants it and the added entries are gone, without a reload.

## The game's experience bar

While the ring is shown, the game's experience bar, its frame, its tick marks and its tooltip do not appear. A tracked reputation keeps its bar. The space of the hidden bar stays empty; no other bar moves.

The bar is back, as it was and without a reload, with the switch off and while the minimap is hidden. It is also visible while Edit Mode is open. At the maximum level and with experience gain off, the game shows no experience bar of its own, with or without the ring. To read your experience in numbers, turn the ring off.

If the game lacks something the ring needs, no ring appears and the bar stays. If only the bar's parts have changed, the ring shows next to the bar.

## How to use the addon

1. Copy the `DeckCentered` and `DeckCentered_Minimap` folders to `World of Warcraft/_forever_/Interface/AddOns/` and start the game. Everything is on by default.
2. Type `/dc` and select the **Minimap** subpage. Each switch applies to all your characters, at once and on its own:
   - **Show experience ring around the minimap**
   - **Addon list for the controller**: the radial entry and its list
   - **Move addon icons from the minimap to the drawer**

## Limits

- In combat, mouse input of a bar the game protects changes only when the fight ends. Its look changes at once.
- The ring is round. A square minimap from another addon still gets a round ring; turn it off there.
- ControllerForever's **XP Ring** draws in the same place and hides the same bar. Use only one of the two. This module does not detect other rings.
- Addons that collect or restyle minimap icons themselves, such as ControllerForever's **Addon Drawer**, do the same job. Use only one of them, or turn **Move addon icons from the minimap to the drawer** off.
- An addon whose icon goes by another name than its own drawer entry, folder and title can appear twice in the drawer.
- A protected button changes only after combat.
- The list opens an addon as a left click does. Right-click menus are not in it. An addon whose left click opens one of the game's menus gets a menu that takes no controller input, until a `/reload`.
- A window that an addon opens has whatever controller support that addon gave it; one without needs the mouse.

## Questions

**Where did my minimap icons go?** Into the addon drawer. Turn **Move addon icons from the minimap to the drawer** off to get them back.

**Why is there no number on the ring?** The ring is meant to be read at a glance. Turn it off to get the game's bar and its numbers back.

**Has this been tried in the game?** In the main points of the ring, yes: it draws, the game's experience bar stays hidden after a reload and after tracking a reputation, and it comes back with the switch off. The rest, such as the sweep on a level up, is checked against Forever's interface source and with simulated tests. The addon list, yes: it opens from the radial, works with the D-pad, A and B, and interacting with characters works afterwards. Its less common cases, such as a list longer than the screen, are only checked with simulated tests.
