# Proposal

## Why

The user's goal is that all addons match Blizzard's visual style, such as the window glow. Six places still differ from the game, and rules that hold for every module are written down in one module's spec each, so a new module has nothing to follow.

## What Changes

- The controller list glows as the game's menus do.
- The wheels sound as the game's radial does: appearing, disappearing, turning a page and aiming.
- A disabled wheel slot gets the game's disabled art and a greyed mark when aimed at. So does the Addons entry of the radial in combat.
- Button hints and unit states use the game's own words: Select, Back, Close, No, Dead, Offline. In English and German they read as before; other languages get the game's words.
- Pointing at a DeckCentered party frame shows the game's tooltip for that member.
- The icon of the Addons radial entry shrinks from 48 to 38, the size of the radial's other icons.
- Move the shared rules to one home each: taking and giving back the controller, switches, missing parts, and staying on the screen. Module specs keep their particulars and refer to them. No behavior changes by the moving.

Out of scope: the look of the world tooltips, which is being designed separately and stays **open**, and other differences from the game than the six above.

This change builds on `add-questie-journey-controller`, which is not merged. It modifies capabilities which that change creates, so that change has to be archived first.

## Capabilities

### New Capabilities

- `controller-input`: how DeckCentered's windows and lists take the controller and give it back.

### Modified Capabilities

- `native-look`: the controller list glows; the game's words.
- `controller-wheel`: sounds; disabled slots.
- `party-frames`: tooltip under the pointer; switches and positions refer to the shared rules.
- `addon-drawer`: radial entry size and disabled art; controller handling and switches refer to the shared rules.
- `addon-family`: switches and missing parts.
- `screen-placement`: what DeckCentered places stays on the screen.
- `controller-hints`: the footer's words refer to `native-look`.
- `questie-journey`: controller handling and switch refer to the shared rules.
- `action-bar`, `minimap-experience`, `five-second-rule`, `party-casting`, `quick-wheel`: switches refer to the shared rule.
- `world-tooltips`: switch and placement refer to the shared rules.

## Impact

- `DeckCentered`: `Glow.lua`, `List.lua`, `Wheel.lua`, `SecureWheel.lua`, `WheelRing.lua`, `Locales.lua`.
- `DeckCentered_Questie`, `DeckCentered_PartyFrames` and `DeckCentered_Minimap`, with their tests.
- `tools/forever-source.ps1` and the documentation. No new package, saved value or dependency.
- The wheels' sounds, art and the tooltip lean on names of Forever 1.60.1 (71619).
