# Proposal

## Why

With the Gamepad UI on, Forever forces raid-style party frames. The player wants Blizzard's default party frames there too, in a horizontal row like Ellesmere's, without losing controller targeting.

## What Changes

- Add the module `DeckCentered_PartyFrames` ("DeckCentered: Party Frames"). It requires the core, is on by default and has an account-wide opt-out. It acts only while the Gamepad UI is on.
- Show classic portrait-and-bar party frames for `party1` to `party4` with Blizzard art: portrait, name, health, power, dead or offline state and current target. No player frame, pets or aura icons.
- Lay them out horizontally near the bottom center by default, or vertically from the bottom left growing upward, with saved X and Y offsets for each layout.
- Keep Blizzard's compact party frame shown but invisible, so its D-pad targeting keeps every choice it offers today, including yourself and navigable pets. A row moves with left and right only, a column with up and down only. The current target mark is the feedback; a targeting cursor shows only where it is accurate.
- Keep Blizzard's native frames whenever correct navigation cannot be preserved.
- Restore Blizzard's normal behavior when the Gamepad UI is off, the module is disabled or Edit Mode is open.
- Add a signed screen offset setting type to the core's settings contract.
- Leave raid frames, the party wheel, direct targeting bindings and interface presets unchanged.

## Capabilities

### New Capabilities

- `party-frames`: classic party frames under the Gamepad UI, their layouts, targeting and restoration.

### Modified Capabilities

- `settings-registration`: providers can also register a signed screen offset.

## Impact

- New package `DeckCentered_PartyFrames/`, added to `tools/packages.ps1`.
- Core: `DeckCentered/SettingsRegistry.lua` gains the offset setting type.
- Tests under `tests/`; `README.md`, `DEVELOPMENT.md` and `ARCHITECTURE.md`.
- Relies on Blizzard UI internals of Forever 1.60.1 (compact party frame and smart navigation). Nothing has been verified at runtime.
- No code is taken from Ellesmere; it is a behavior reference only.
