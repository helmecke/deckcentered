# Tasks

## 1. Aura icons on the party frames

- [x] 1.1 Extend `tests/lib/party_frames_mock.lua` with an aura container: groups with filter, limit, sort and `initializeFrame`, a simulated engine that selects from per-unit auras, secret aura fields in combat, icon frames that reject any addon access once set up, and a `C_UnitAuras` that errors on any call. Verify the existing party frame tests still pass
- [x] 1.2 Add one aura container per button as in design.md and verify in `tests/party_frames.lua`: the two filters and limits, sort order with a permanent buff dropped first, foreign buffs and unremovable debuffs absent, icons without mouse input, secret auras changing in combat without error, `UpdateAllAuras` after a roster change, and frames still working without the container globals
- [x] 1.3 Anchor the containers per layout in the layout step and verify tests for row and column positions, a layout switch in combat and under open targeting waiting as the frames do, and no icon rectangle of a full row or column overlapping a frame or another icon
- [ ] 1.4 Add the account-wide switch "Party frame buffs and debuffs" with its German label, on by default, and verify tests for off, on, reload, and switching in combat without a blocked action

## 2. Documentation and checks

- [ ] 2.1 Update the module README (icons, placement, switch, limits including pet casts), `ARCHITECTURE.md` and the verified names in `DEVELOPMENT.md`, and verify the README no longer says there are no aura icons
- [ ] 2.2 Trace the used aura container and filter names in `tools/forever-source.ps1` and verify the script runs through against the installed client
- [ ] 2.3 Run `powershell -NoProfile -File tools/check.ps1` and `openspec validate add-party-frame-auras --strict` and verify both pass
