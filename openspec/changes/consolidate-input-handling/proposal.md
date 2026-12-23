# Proposal

## Why

The settings window and the wheel each build their own combat-safe override
bindings, and five files decide for themselves when input is blocked and which
DeckCentered surface to cancel. A fix to one copy can miss the others.

## What Changes

- One module creates the combat-safe binding owner used by the settings window
  and the wheel.
- One module holds input eligibility: gamepad mode, blocked native input, the
  native radial, and which DeckCentered surface is active and cancels others.
- No player-visible behaviour, public API or saved variable changes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This is a refactor (`skip_specs: true`).

## Impact

`SettingsInput.lua`, `Wheel.lua`, `MenuDoubleTap.lua`,
`NativeWheelSettings.lua`, `DeckCentered.lua`, two new files listed in
`DeckCentered.toc`, their tests and `ARCHITECTURE.md`.
