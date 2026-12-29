DeckCentered: Party Frames brings classic portrait party frames to World of Warcraft Forever's Gamepad UI, in a row or a column.

## What it does

With the Gamepad UI on, the game shows raid-style party frames. This module shows Blizzard's party portraits and bars for the other party members instead: name, health, power, "Dead" or "Offline", and a yellow mark on the member you target. There is no frame for yourself or for pets, and no buff or debuff icons. A click targets a member, a right click opens their menu.

Party targeting with the D-pad works as before. In the row you move with left and right, in the column with up and down. You and your pets can still be selected, past the ends of the frames: you before the first member, pets after the last. The targeting cursor shows on a member's frame only; for yourself and pets, your target tells you what is selected.

## How to use the addon

1. Copy the `DeckCentered` and `DeckCentered_PartyFrames` folders to `World of Warcraft/_forever_/Interface/AddOns/` and start the game. The module is on by default.
2. Open `/dc` → **Extensions** to switch **Classic party frames** off for all your characters, or to choose **Party frames in a column**.
3. Move the row and the column with their **Horizontal offset** and **Vertical offset** rows. Each press moves one step further and wraps around; **Reset placement** returns the default.

## Limits

The game's own party frames stay, unchanged:

- with the Gamepad UI off, in Edit Mode and in raids;
- while the game's option to hover over raid and party members when targeting is on;
- if a game update changes the frames or targeting this module relies on.

Changes that the game forbids in combat wait until the fight ends: moving or switching the frames, turning them on or off, and recentering after someone leaves or joins. Until then the row can be off center.

The same changes also wait while party targeting is open, and apply when you close it.

While the classic frames show, the game's ready check marks and controller button prompts on its party frames are hidden with them. The buttons themselves work as before.

## Questions

**Where are my raid frames?** Unchanged. In a raid this module does nothing.

**Can I use it with another party frame addon?** It was not made for that. It hides Blizzard's compact party frame.
