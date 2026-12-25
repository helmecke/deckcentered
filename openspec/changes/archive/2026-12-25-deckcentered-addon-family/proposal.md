## Why

The addons of this checkout do not look like one family: the core sits at the repository root, two modules hide under `addons/`, and their names (DeckParty, DeckTooltip) do not say that they belong to DeckCentered. Modelled on [ImprovedForever](https://github.com/markgravity/ImprovedForever), each addon gets its own root folder, a "Family: Module" title and a shared group in the AddOns list.

## What Changes

- Root folders `DeckCentered/`, `DeckCentered_Party/` and `DeckCentered_Tooltip/`; TOC and entry Lua names match their folders.
- **BREAKING** The module packages are renamed, so their installed folders and SavedVariables files are renamed. Copying the old settings file and removing old folders is a manual step; no migration code is added. SavedVariables global names, slash commands, provider IDs, wheel IDs, binding names and frame names stay.
- Titles "DeckCentered: Party" and "DeckCentered: Tooltip", used in the AddOns list and in `/dc`; `## Group: DeckCentered` and an icon from the game's art for the core and modules.
- **BREAKING** The modules require DeckCentered.
- **BREAKING** DeckCentered_Tooltip no longer has its own page under Options → AddOns; its controls are in `/dc` only.
- The example addons stay optional providers; their titles and group mark them as DeckCentered examples.

## Capabilities

### New Capabilities
- `addon-family`: names, grouping and dependencies of the addons in this family.

### Modified Capabilities
- `world-tooltips`: requires DeckCentered; settings only in `/dc`.
- `party-casting`: ships as a module of the family that requires DeckCentered.

## Impact

Repository layout, TOCs, package list, check and source-trace scripts, tests and documentation. The public registration API for other authors is unchanged apart from one added member used by our own modules.
