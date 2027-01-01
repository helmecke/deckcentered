DeckCentered: Tooltip moves World of Warcraft Forever world inspection tooltips to a readable card near the top center of the screen.

## What it does

Inspect a world unit or object with the mouse or controller as usual. The module shows its name and details on a plate like the game's button hints, divided by a gold line. A unit's name sits on the target frame's strip in its reaction color, beside a round portrait with the level in a small ring; portrait and level show when available. As on the target frame, the level of a unit you can attack has the game's difficulty color, every other level is gold. Objects have no portrait and no strip. Where the game does not tell the reaction or difficulty, the strip stays untinted and the level gold. When inspection ends, the card fades out while the game's tooltip stays hidden, even if a target is still selected. Where the game removes its tooltip without a fade, the card disappears at once. When the card cannot show the details or interaction prompt, the game shows its regular tooltip.

## How to use the addon

1. Copy the `DeckCentered` and `DeckCentered_Tooltip` folders to `World of Warcraft/_forever_/Interface/AddOns/` and start the game. The card is enabled by default.
2. Type `/dc` and select the **Tooltip** subpage. There you can turn off **Show world tooltip card**, adjust the card's anchor and insets, or select **Reset placement** to return it to the top center.

Settings apply across characters.

## Questions

**Can I run this alongside another world tooltip replacement?** This version is designed to be the only world tooltip replacement in use. Turn off the other addon's world tooltip replacement before using this module.

**Where did the card design come from?** The look is DeckCentered's, built from the game's own art. The rows and the reading of the tooltip adapt markg's ImprovedForever Immersion 0.16.1 `Card.lua` and `Tooltip.lua`. The tooltip alpha animation adapts ImprovedForever 0.21.6 `Focus.lua`. See the [MIT notice](IMPROVEDFOREVER-MIT.txt).
