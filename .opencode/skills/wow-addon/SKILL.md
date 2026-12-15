---
name: wow-addon
description: Create, fix, refactor or validate WoW Forever addon code and TOCs (Interface 16001, Lua 5.1). Also use for addon translations, GoblinGPS guides or explicitly requested publishing.
---

# World of Warcraft Forever addon

## Before changing code

Read `AGENTS.md`, `ARCHITECTURE.md` and the applicable ADRs. Identify the
player-visible result, constraints and verification before editing. For new
features include first use without saved data; for fixes identify the failing
path. Load `wow-controller-style` for controller UI and apply ADR 0004 to all
controller changes.

Read WowAddons MCP `addon_guide` once or use [the guide](https://wowaddons.gg/agents.md).
Check new or uncertain calls and events with `forever_api` before relying on
them. Use `wow-api-research` for build checks, signatures, bindings or conflicting
evidence. Forever uses Lua 5.1 and Interface 16001; neither Retail nor Classic
is a substitute. Check `InCombatLockdown()` before changing secure frames.

### Forever 16001 traps

- Never hide a removed or deprecated API behind `if OldFunc then`; use its
  Forever replacement and verify the replacement signature first.
- Query the WorldMap pin frame-level manager; arbitrary low frame-level offsets
  can bury pins behind zone maps.
- Resolve player state lazily, not at file load; cold login can return `nil`.
- Unit, aura, and chat values can be secret. Guard with `issecretvalue()` before
  arithmetic, comparison, formatting, indexing or `Ambiguate`; skip affected
  updates. Check `C_ChatInfo.InChatMessagingLockdown()` before sending chat.
- Guard combat-protected operations, including `CheckInteractDistance` and
  stopping active drags.
- Never silently change player CVars. Get consent for gameplay-impacting CVar
  changes. Respect Classic/Enhanced and provide account-wide feature opt-outs.
- Forever character names can contain first and surname separated by spaces.
  Keyring is `Enum.BagIndex.Keyring` (`-1`); loot source results are alternating
  GUID/quantity pairs. Taxi discovery and vehicle/flight HUD behavior have
  Forever-specific caveats; check the API docs before implementing them.

## Package and validate addon changes

Keep the existing package and namespace conventions. Align the folder, TOC
and entry point (`DeckCentered.toc` loads `DeckCentered.lua`); list files in
dependency order. Initialize saved variables after the addon's `ADDON_LOADED`
or at `PLAYER_LOGIN`. Keep internals local, share `local name, ns = ...` and
expose only intentional globals such as the public registration interface.

Follow `AGENTS.md` for required checks and deployment. Use Lua 5.1 `luac -p`
on changed Lua files and run each `tests/*.lua` separately from the root.
With the installed CLI run `wowaddons check --json` and
`wowaddons try DeckCentered --json` against the current files. For unrelated
findings repeat `check` with `WOWADDONS_DIR` set to an isolated AddOns folder
containing only affected packages. Report both scopes. For settings or
registration also run `wowaddons try DeckClock --json` with the separate
example and follow the README clock test. Report missing tools; installing
the optional WowAddons app requires permission.

Compare the diff and results with the ADRs. For client tests use
`wow-ingame-debugging` to deploy the complete package, reproduce and verify
fresh evidence. For a read-only review supply `review-wow-addon` with the
diff and test results. Report ADR numbers, checks and open in-game cases.

## Only when relevant

### Game data

Never invent coordinates, IDs, drop rates, or levels. Use Wowhead Forever
tooltips, QuestieDB Forever data, or the client at runtime, and cite the source
in a nearby code comment. Mark estimates as estimates.

### Localization

Support the game's locales with a `Locales.lua` table and English fallback.
Use names from the client or localized Wowhead tooltip data; do not guess
translations. Lua 5.1 `string.format` has no positional `%1$s` arguments.

### New package or player documentation

Use accurate metadata. Omit `Author` unless it is the player's creator name.
Document `/dc` changes in the repository README. For a new listing include
a player-facing `README.md` beginning with a searchable one-sentence
description, then `## What it does`, `## How to use the addon`, and
`## Questions`. Add localized README files and localized TOC notes as
appropriate.

### Listing screenshot

Use a real in-game screenshot, never a mockup or edited image. Tell the player
that chat and character names may be visible before sharing a capture publicly.

### Publishing

Publishing requires explicit user direction. Follow account linking and publish
steps in `https://wowaddons.gg/agents.md`; do not expose account tokens. Raise
the addon version before publishing an update. External sharing also requires
the user's approval.

### Guides

Step-by-step guides should use GoblinGPS rather than drawing their own arrow or
panel. See [GoblinGPS](goblingps.md) for its API and example.
