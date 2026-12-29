# Tasks

## 1. Registration

- [x] 1.1 Change `SettingsRegistry.lua` to turn valid providers into control descriptions for toggles, placements and offsets, with position lists that include the provider's default; verify `tests/settings_registry.lua` covers atomic rejection, unchanged version 1 registrations, steps in both directions, values between steps, centered axes and resets
- [x] 1.2 Add the slider and dropdown types, `tooltip`, `default`, `parent`, `parentValue` and `supportsControls`; verify `tests/settings_registry.lua` covers every valid and invalid scenario of the settings-registration delta

## 2. Native pages

- [x] 2.1 Add `SettingsPages.lua` and the introduction template: main page, one subpage per provider, proxy settings, native controls and queued or late registration; verify a new `tests/settings_pages.lua` checks pages, control kinds, order and unique variable names against a mock that follows the Forever source named in design.md
- [x] 2.2 Refresh the page after each write, apply dependencies across several levels, and keep callback failures local; verify `tests/settings_pages.lua` covers anchor changes, resets, refused values, chained dependencies, Defaults with and without a known default, and throwing or mistyped callbacks
- [x] 2.3 Make `/dc` open the DeckCentered page, with chat messages for combat and for a missing settings API; verify `tests/settings_pages.lua` covers all three cases and that nothing opens after combat

## 3. Removal

- [x] 3.1 Remove the window, its input, the Menu double tap, the wheel entry, `ns.AddFeature` and everything in `InputState.lua`, `Locales.lua` and the TOC that only they used, and delete their two preferences from `DeckCenteredDB` while keeping `stickSetting`; delete or trim their tests, including the `settings_sync.lua cold` run in `tools/check.ps1`; verify a search finds no leftover references and the wheel, secure wheel and binding owner tests still pass
- [x] 3.2 Update `ARCHITECTURE.md` for the native pages, the presenter and the removed parts; verify every file and function it names exists

## 4. Modules and example

- [ ] 4.1 Give Party, Tooltip and Party Frames explanations in English and German, defaults and dependencies, and make the party frame layout a Row/Column dropdown over the saved boolean; verify `tests/party_casting.lua`, `tests/world_tooltips.lua` and `tests/party_frames.lua` cover the registered items, a saved column and an older core without `supportsControls`
- [ ] 4.2 Give DeckClock explanations, defaults and dependencies without making it need DeckCentered; verify its tests cover both load orders, standalone use and an older host
- [ ] 4.3 Update `README.md` and the module READMEs to the new path and name the removed shortcuts; verify a search finds no mention of the old window, tabs or double tap in player documentation
- [ ] 4.4 Update the settings provider contract in `DEVELOPMENT.md` with the new types, fields and `supportsControls`; verify its example registers successfully in `tests/settings_registry.lua`

## 5. Integration

- [ ] 5.1 Run `powershell -NoProfile -File tools/check.ps1` and `openspec validate move-settings-to-blizzard-panel --strict`; verify both exit 0 with no new lint findings
- [ ] 5.2 Preview the deployment with `.openchamber/copy-to-forever.ps1 -WhatIf`; verify it adds the new files and deletes the removed ones

## Workflow follow-up

- When archiving, change the Purpose of `openspec/specs/settings-navigation/spec.md`, which still describes a window.
- After completion, give the player a short list of optional in-game checks: controller navigation, greyed options, `/dc` in and out of combat, Defaults, and saved positions.
