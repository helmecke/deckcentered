DeckCentered: Tooltip moves World of Warcraft Forever world inspection tooltips to a readable card near the top center of the screen.

## What it does

Inspect a world unit or object with the mouse or controller as usual. The module shows its name and details, with a diamond portrait and level for units when available. The card goes away when inspection ends, even if a target is still selected. When the card cannot show the details or interaction prompt, the game shows its regular tooltip.

## How to use the addon

1. Copy the `DeckCentered` and `DeckCentered_Tooltip` folders to `World of Warcraft/_forever_/Interface/AddOns/` and start the game. The card is enabled by default.
2. Type `/dc` and select the **DeckCentered: Tooltip** subpage. There you can turn off **Show world tooltip card**, adjust the card's anchor and insets, or select **Reset placement** to return it to the top center.

Settings apply across characters.

## Questions

**Can I run this alongside another world tooltip replacement?** This version is designed to be the only world tooltip replacement in use. Turn off the other addon's world tooltip replacement before using this module.

**Where did the card design come from?** The diamond and rows adapt markg's ImprovedForever Immersion 0.16.1 `HeaderSlot.lua`, `Card.lua` and `Tooltip.lua`. The tooltip alpha animation adapts ImprovedForever 0.21.6 `Focus.lua`. See the [MIT notice](IMPROVEDFOREVER-MIT.txt).
