# Proposal

## Why

Independent addons can contribute settings to DeckCentered, but cannot reuse a controller wheel or give Steam Deck players a common way to open their windows. A shared wheel gives addons both options without requiring them to build their own controller UI.

## What Changes

- Add a public DeckCentered wheel API for titled, ordered groups of icon entries that invoke permitted Lua callbacks. DeckCentered supplies the ring at Blizzard's main gamepad radial position, pagination and controller interaction.
- Ship one built-in **Custom** wheel as a consumer of that API. A separate public registry lets addons opt in their windows; Custom shows those windows alphabetically without player setup and explains when no windows are registered.
- Expose a WoW key binding for Custom, unbound by default and assignable to keyboard or controller. Offer a player-created macro for native controller crossbar slots. The right stick selects and commits when it returns to center; shoulders page, and B or either launcher cancels. Wheels cannot open or activate in combat.
- Preserve the existing Menu double tap. Leave player editing and dedicated spell, item and macro actions out of scope.

## Capabilities

### New Capabilities

- `controller-wheel`: Shared wheel presentation and input, the public addon wheel and window registration contracts, and the built-in Custom window launcher.

### Modified Capabilities

## Impact

- Adds core wheel and launcher code, a WoW binding, and public methods on the existing `DeckCentered` table. Independent addons can opt in; their window behavior stays theirs.
- Reuses compatible MIT-licensed code from ImprovedForever_Wheel with attribution; requires neither ImprovedForever addon at runtime.
- Adds independent integration examples targeting WoW Forever 1.60.1, with Lua regressions and package checks.
