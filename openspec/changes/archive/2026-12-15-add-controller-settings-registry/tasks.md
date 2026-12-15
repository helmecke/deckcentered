# Tasks

Retrospective for `247e13a`. Checked items describe completed work and the
specific evidence available for that milestone.

## 1. Registration and rendering

- [x] 1.1 Expose version 1 registration, validate contributions atomically and isolate failing callbacks.
- [x] 1.2 Render populated categories, source attribution and a scrolling row selection in `/dc`.
- [x] 1.3 Add the independent DeckClock example with two account-wide switches and `/deckclock`.

## 2. Controller and HUD

- [x] 2.1 Support tab and row navigation, activation, close and contextual prompts.
- [x] 2.2 Replace native settings focus registration with local temporary bindings that yield on interruptions.
- [x] 2.3 Retain native HUD editing, remove the separate preview and improve contextual legend placement.
- [x] 2.4 Document the decisions in ADRs 0001–0004 and link them from `ARCHITECTURE.md`.

## 3. Verification

- [x] 3.1 Run `tests/settings_sync.lua` for load order, standalone behavior, saved preferences and failure isolation.
- [x] 3.2 Run `tests/settings_input.lua` and `tests/editmode_lifecycle.lua` for controller ownership and native editor behavior.
- [x] 3.3 Check Lua syntax, run WowAddons checks scoped to the two packages and dry-run each addon.
- [x] 3.4 Record player confirmation of `/dc`, tab changes, D-pad selection, activation, closing, `/deckclock` and persistence in `README.md`.
- [x] 3.5 Record the first local-focus retest and clean error capture in ADR 0004.

The Lua models cover both load orders and combat transitions. The in-game
reports do not establish coverage of every load order, long lists, every HUD
position or every possible protected interaction.
