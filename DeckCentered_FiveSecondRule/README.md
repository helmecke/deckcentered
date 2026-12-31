DeckCentered: Five Second Rule shows on your mana bar in World of Warcraft Forever how long Spirit regeneration is still paused after you spend mana.

## What it does

When you complete a spell that costs mana, the marker of the game's cast bar appears at the right end of the mana bar on your player frame and moves to its left end in five seconds, at a constant speed. Then it disappears. Another spell that costs mana starts it again from the right.

Spells without a mana cost leave it alone, and an interrupted spell starts none. It works in combat.

It shows only while that bar shows your own mana. A druid does not see it in bear or cat form, but the five seconds keep running: shifting costs mana itself, so if you leave the form three seconds later, two fifths of the bar are left ahead of the marker. Leave it after five seconds and there is nothing to see. There is no marker while the player frame shows a vehicle. Characters without mana, such as warriors and rogues, never see one.

The marker stays within the height of the mana bar, takes no mouse or controller input and leaves the bar and its text as they are. The module adds no number, sound, extra bar or regeneration ticks.

## How to use the addon

1. Copy the `DeckCentered` and `DeckCentered_FiveSecondRule` folders to `World of Warcraft/_forever_/Interface/AddOns/` and start the game. It is on by default.
2. To turn it off, type `/dc`, select the **DeckCentered: Five Second Rule** subpage and switch off **Show the five second rule on the mana bar**. The choice applies at once, also in combat, and to all your characters.

## Limits

- It needs the game's own player frame. The marker lies on that frame's mana bar and hides with it, so with another addon's player frame in its place you see none. The same holds with the game's player frame turned off.
- If the game lacks something the marker needs, none appears and the player frame stays as it is.
- A spell that another spell triggers may report a mana cost you did not pay, and starts the marker early.

## Questions

**Why is there no number of seconds?** The marker is meant to be read at a glance: the part of the bar to its left is the time left.

**Has this been tried in the game?** Not yet. It is checked against Forever's interface source and with simulated tests.
