# Proposal

## Why

Spending mana on a spell pauses Spirit regeneration for five seconds, and the game shows nothing about it. A player who can see how much of that time is left can judge whether to hold the next spell. The display should look like a part of the game's own player frame.

## What Changes

- Add an optional module, DeckCentered: Five Second Rule. After a spell that costs mana, the marker of the game's current cast bar moves from right to left along the mana bar of the game's player frame for five seconds, then disappears.
- Start the marker again when another spell costs mana. Casts without a mana cost leave it alone.
- Show the marker only while that bar shows the player's mana, so not in a druid's bear or cat form.
- Enable it by default, with one account-wide switch in the DeckCentered settings.

Out of scope: seconds as a number, sound, a flash at the end, a separate bar, regeneration ticks or amounts, energy ticks, and other addons' player frames.

## Capabilities

### New Capabilities

- `five-second-rule`: when the pause in Spirit regeneration is shown on the player frame, how it moves, and how the player turns it off.

### Modified Capabilities

None.

## Impact

- Adds the package `DeckCentered_FiveSecondRule`, which requires DeckCentered, and lists it in `tools/packages.ps1`.
- Adds one frame of our own above the mana bar of the game's player frame. The game's frames, textures and settings are not changed.
- Adds the relied-on client names to `tools/forever-source.ps1`.
