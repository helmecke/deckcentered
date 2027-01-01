# Proposal

## Why

The user's goal is that all addons match Blizzard's visual style, such as the window glow. Six places still differ from the game, and rules that hold for every module are written down in one module's spec each, so a new module has nothing to follow.

## What Changes

- The controller list glows as the game's menus do.
- The wheels sound as the game's radial does: appearing, disappearing, turning a page and aiming. One switch on the Quick wheel's subpage silences them, on by default and account-wide. Empty slots stay without sound and mark.
- A disabled wheel slot gets the game's disabled art and a greyed mark when aimed at. So does the Addons entry of the radial in combat. Used-up items and empty worn slots, which can still be picked, get no disabled art.
- Button hints and unit states use the game's own words: Select, Back, Close, No, Dead, Offline. In English and German they read as before; other languages get the game's words. Previous, Show on map, Answer and Leave field stay DeckCentered's. Where the client lacks a word, the controller list and My Journey show their own instead of not opening or raising an error.
- Pointing at a DeckCentered party frame shows the game's tooltip for that member, without a buff list beside it. Where the game restricts what it tells about the member, the tooltip is left out rather than risk an error in combat.
- The icon of the Addons radial entry shrinks from 48 to 38, the size of the radial's other icons.
- DeckCentered: Tooltip stops drawing a card. The game's own tooltip of world units and objects, unchanged in look and fade, appears at the place set on the module's subpage, which keeps its switch and placement and their saved values. All other tooltips stay where the game puts them.
- Move the shared rules to one home each: taking and giving back the controller, switches, missing parts, and staying on the screen. Module specs keep their particulars and refer to them. No behavior changes by the moving.

Out of scope: other differences from the game than those above, and any change to the look of the game's tooltip.

## Capabilities

### New Capabilities

- `controller-input`: how DeckCentered's windows and lists take the controller and give it back.

### Modified Capabilities

- `native-look`: the controller list glows; the game's words.
- `controller-wheel`: sounds and their switch; disabled slots.
- `party-frames`: tooltip under the pointer; switches and positions refer to the shared rules.
- `addon-drawer`: radial entry size and disabled art; controller handling and switches refer to the shared rules.
- `addon-family`: switches and missing parts.
- `screen-placement`: what DeckCentered places stays on the screen.
- `controller-hints`: the footer's words refer to `native-look`.
- `questie-journey`: controller handling and switch refer to the shared rules.
- `action-bar`, `minimap-experience`, `five-second-rule`, `party-casting`, `quick-wheel`: switches refer to the shared rule.
- `world-tooltips`: the game's own tooltip, moved, in place of the card; switch and placement refer to the shared rules.
- `settings-navigation`: restoring the Tooltip subpage names no card.

## Impact

- `DeckCentered`: `Glow.lua`, `List.lua`, `Wheel.lua`, `SecureWheel.lua`, `WheelRing.lua`, `Locales.lua`, `DeckCentered.lua`.
- `DeckCentered_Questie`, `DeckCentered_PartyFrames`, `DeckCentered_Minimap` and `DeckCentered_Tooltip`, with their tests.
- `tools/forever-source.ps1` and the documentation. One new saved value, the wheel sound switch. No new package or dependency.
- The wheels' sounds, art and the tooltip lean on names of Forever 1.60.1 (71619).
