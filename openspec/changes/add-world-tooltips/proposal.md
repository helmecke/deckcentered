# Proposal

## Why

The default world tooltip sits in the bottom-right corner, away from the view the player is using to inspect units and objects on Steam Deck. ImprovedForever shows a more readable card, but places it in a sidebar shared with quests.

## What Changes

- Add a standalone WoW Forever addon that shows a compact tooltip near the top center while the player inspects a world unit or object with a controller or mouse.
- Use the ImprovedForever card style: a prominent name, readable details, and a diamond portrait and level where applicable. Keep ordinary UI tooltips and the quest tracker on their existing paths.
- Enable the replacement by default and provide an account-wide opt-out. When DeckCentered is installed, expose account-wide anchor and inset controls and a reset in `/dc`.
- Reuse compatible DeckCentered and MIT-licensed ImprovedForever code. Running the new addon requires neither ImprovedForever nor DeckCentered.

## Capabilities

### New Capabilities

- `world-tooltips`: A configurable, passive tooltip for native world inspection, with optional DeckCentered settings.

### Modified Capabilities

## Impact

- Adds an independently installable package and extends the repository's isolated addon checks.
- Consumes the existing settings registration and screen placement contracts. No DeckCentered host changes are required.
- A second addon replacing the same world tooltip is outside first-version compatibility.
