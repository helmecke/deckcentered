# Proposal

## Why

DeckCentered shows its options in a window of its own, where every row is a button that steps through values. Blizzard's Settings panel in Forever already offers checkboxes, dropdowns and sliders with controller navigation, so players should find DeckCentered's options there, organized as Questie does it: one entry with subpages.

## What Changes

- Add a DeckCentered entry under Settings > AddOns with a short introduction and one subpage per registered addon.
- Show options as native controls: switches as checkboxes, anchors as dropdowns, distances as sliders on today's steps, resets as buttons.
- Indent and grey out options that currently have no effect, as Blizzard does.
- Let providers register sliders and dropdowns, and give any option an explanation, a default and a dependency.
- Choose the party frame layout in a Row/Column dropdown. The saved choice carries over.
- `/dc` opens the DeckCentered page. In combat, where the game refuses addons, it says so in chat.
- **BREAKING**: remove the DeckCentered window with its tabs, input handling and prompts.
- **BREAKING**: remove the Menu double tap and the entry in Blizzard's gamepad wheel, with both switches.
- **BREAKING**: a provider's `category` is still required but no longer groups options. Existing version 1 registrations otherwise keep working.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `settings-navigation`: native pages and controls replace the window, its input and both gamepad shortcuts.
- `settings-registration`: native controls for existing types; new slider and dropdown types; explanations, defaults and dependencies.
- `screen-placement`: anchor dropdown and inset sliders replace the stepping rows.
- `addon-family`: a module's subpage carries its title.
- `controller-wheel`: Menu handling no longer mentions the double tap.
- `party-casting`: the switch moves to the module's subpage.
- `party-frames`: the layout becomes a named choice.
- `world-tooltips`: the controls move to the module's subpage.

## Impact

- Core: `SettingsRegistry.lua`, `DeckCentered.lua`, `InputState.lua`, `Locales.lua` and the TOC change. `SettingsWindow.lua`, `SettingsInput.lua`, `MenuDoubleTap.lua` and `NativeWheelSettings.lua` go.
- Modules and `examples/DeckClock`: registrations gain explanations, defaults and dependencies.
- Public contract: `DeckCentered:RegisterSettings` version 1 grows additively and advertises `supportsControls`.
- Tests for the window, its input and the shortcuts are replaced by tests against a mock of the native settings API.
- Documentation: `README.md`, module READMEs, `DEVELOPMENT.md` and `ARCHITECTURE.md`.
- Saved module preferences are unchanged. The two shortcut preferences are deleted.
- The Custom wheel, addon wheels and party wheel keep working as they do now.
