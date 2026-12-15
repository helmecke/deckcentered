# Proposal

## Why

Steam Deck players can navigate DeckCentered with a controller but still
need a chat command or the AddOns settings launcher to get there. A Menu
double tap should open the same window without delaying WoW's single press.

## What Changes

- Open the existing settings window on two quick Menu presses from normal
  gameplay. Leave an already open DeckCentered window alone.
- Preserve the immediate native response to a single press. Cancel interrupted
  gestures instead of opening later or dismissing an unrelated window.
- Enable the gesture by default with an account-wide switch under General.
  Keep that switch controller-accessible even when no extension is installed.
- Keep `/dc` and the AddOns launcher available. Explain how players can
  disable DeckKit's competing gesture themselves.

## Capabilities

### New Capabilities

None. The gesture is an entry point to existing settings navigation.

### Modified Capabilities

- `settings-navigation`: add the Menu gesture and its preference, and base
  controller access on usable settings rather than the number of tabs.

## Impact

The change affects the settings launcher, General page, local input handling,
localized text, `DeckCenteredDB`, regression tests and player instructions.
It requires a Forever client check for protected interactions. No new addon
dependency, public registration contract or native HUD behavior is required.
