DeckCentered: Minimap shows your experience in World of Warcraft Forever as a thin gold ring around the minimap, in place of the game's experience bar.

## What it does

The ring starts at the top of the game's round minimap and fills clockwise with the experience you have earned in the current level, over a dark track. Rested experience shows as a paler stretch ahead of the fill and ends at the top when it reaches past the level. The ring moves, scales, fades and hides with the minimap, takes no mouse or controller input and shows no numbers.

When you gain experience, the fill slides forward and its tip lights up for about a second. On a level up one gold sweep runs around the ring and the fill starts again from the top. Logging in or reloading shows the current value at once.

There is no ring at the maximum level or while experience gain is off, and none when the game would show no experience bar for another reason. An account whose experience is banked at its level limit gets no ring either, because the game's bar explains that state.

## The game's experience bar

While the ring is shown, the game's experience bar, its frame, its tick marks and its tooltip do not appear. A tracked reputation keeps its bar. The space of the hidden bar stays empty; no other bar moves.

The bar is back, as it was and without a reload, with the switch off and while the minimap is hidden. It is also visible while Edit Mode is open. At the maximum level and with experience gain off, the game shows no experience bar of its own, with or without the ring. To read your experience in numbers, turn the ring off.

If the game lacks something the ring needs, no ring appears and the bar stays. If only the bar's parts have changed, the ring shows next to the bar.

## How to use the addon

1. Copy the `DeckCentered` and `DeckCentered_Minimap` folders to `World of Warcraft/_forever_/Interface/AddOns/` and start the game. The ring is on by default.
2. Type `/dc` and select the **DeckCentered: Minimap** subpage. **Show experience ring around the minimap** turns the ring off or on for all your characters. It applies at once, also in combat.

## Limits

- In combat, mouse input of a bar the game protects changes only when the fight ends. Its look changes at once.
- The ring is round. A square minimap from another addon still gets a round ring; turn it off there.
- ControllerForever's **XP Ring** draws in the same place and hides the same bar. Use only one of the two. This module does not detect other rings.

## Questions

**Why is there no number on the ring?** The ring is meant to be read at a glance. Turn it off to get the game's bar and its numbers back.

**Has this been tried in the game?** Yes, in the main points: the ring draws, the game's experience bar stays hidden after a reload and after tracking a reputation, and it comes back with the switch off. The rest, such as the sweep on a level up, is checked against Forever's interface source and with simulated tests.
