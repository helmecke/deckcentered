# Tasks

All runtime verification uses Lua 5.1 tests with client mocks; they cannot prove client behavior.

## 1. Signed offset setting

- [x] 1.1 Add the `"offset"` type and `supportsOffset` to `DeckCentered/SettingsRegistry.lua`; verify new cases in `tests/settings_registry.lua` cover stepping, off-step values, reset, rejection and existing types.
- [x] 1.2 Document the offset type under Settings providers in `DEVELOPMENT.md`; verify field names and steps match the tests.

## 2. Module and frames

- [x] 2.1 Create `DeckCentered_PartyFrames` (TOC, Lua, README, account-wide defaults, enabled and vertical toggles, two offset items, German and English labels) and add it to `tools/packages.ps1`; verify `tests/party_frames.lua` covers defaults, persistence and an older core, and `tools/check.ps1` passes the package.
- [x] 2.2 Verify the atlas names, the secret-boolean widget method and each unit API with `forever_api` and the pinned source; record names, build and any substitution in `DEVELOPMENT.md`.
- [x] 2.3 Implement the four secure buttons with art, contents and clicks; verify tests cover existence, each displayed state, secret values and no aura, pet or player frame.
- [x] 2.4 Implement row and column layout, offsets and screen fitting; verify tests assert positions for one to four members, gaps, saved values unchanged by fitting, and no protected call in combat.

## 3. Targeting and lifecycle

- [x] 3.1 Implement compact frame suppression and restoration with the fallback check; verify tests compare every touched value before and after for Gamepad UI off, switch off, Edit Mode, raid, reapply after Blizzard setup, hover mode, each missing dependency and the native fallback.
- [x] 3.2 Implement proxies, cursor anchors, cursor visibility and the target-only path; verify tests with a model of Blizzard's grid navigation cover: every natively selectable unit, including self and pets, reached and returned to; row left/right only and column up/down only; sort order; roster and reassignment in combat; cursor visible only on the selected unit's frame; missing anchors with fitting and unfitting native arrangements; restoration.
- [x] 3.3 Implement the single state update with combat deferral; verify tests cover every activation input changing in combat and applying once, with the latest value, afterwards.
- [x] 3.4 Update `README.md` and `ARCHITECTURE.md` with behavior, limits and the Blizzard internals relied on; verify the statements match the specs.

## 4. Integration

- [x] 4.1 Run `powershell -NoProfile -File tools/check.ps1` and `openspec validate add-gamepad-party-frames --strict`; verify both exit 0.
- [x] 4.2 Run `.openchamber/copy-to-forever.ps1 -WhatIf -Package DeckCentered,DeckCentered_PartyFrames`; verify the listed files are the package contents. Do not deploy as part of verification.
- [x] 4.3 Verify the party wheel tests still pass and a diff review shows no write to raid frames, bindings, game settings or presets.

## 5. Review fixes

- [x] 5.1 Keep grid, cursor anchors and frames unchanged while party targeting is open and apply the latest state after it closes, also across combat; verify tests with a cached grid and cursor cover layout switch, disable, enable and roster change.
- [x] 5.2 Keep Blizzard's frames for a session latched in hover mode and re-evaluate when it closes; verify tests latch hover independently of the option.

## 6. Player feedback

- [x] 6.1 Hide Blizzard's prompt legend with the compact frame (design decision 13); verify tests find no visible legend part with targeting closed and open, no mouse, and the legend unchanged while the module is inactive.
