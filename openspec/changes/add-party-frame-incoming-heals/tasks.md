# Tasks

## 1. Incoming heals on the party frames

- [x] 1.1 Extend `tests/lib/party_frames_mock.lua` with the heal calculator (only the three methods used, setters rejecting secrets), `UnitGetDetailedHealPrediction` filling it from per-unit heals and clamping to missing health, all four results secret in combat, the two color globals, and what the new bars call (width, frame level, points on a fill texture). Verify `tests/party_frames.lua` and `tests/party_targeting.lua` still pass
- [x] 1.2 Add `DeckCentered_PartyFrames/Heals.lua` with the two bars per button, list it in the TOC, keep the health mask on the button, call it from `Refresh`, register `UNIT_HEAL_PREDICTION` and raise the mark frame one level, as in design.md. Verify in `tests/party_frames.lua`: own only, others only, both, overheal, full health, heal ending, health changing without a prediction event, dead and offline giving zeros, a roster change, secret results in combat without error, anchors on the health fill with the mask, frame levels, and no `SetClipsChildren`
- [x] 1.3 Verify with tests that the frames work without an error when the calculator function, the detailed prediction function, a calculator method is missing, and that no heal event is registered then; a missing color global takes the module's own color
- [x] 1.4 Add the account-wide switch `heals` with its German label after the aura switch, on by default, and verify tests for off, on while a heal is reported, reload, the disabled state with the frames off, and switching in combat and under open party targeting without a blocked action

## 2. Documentation and checks

- [x] 2.1 Update the module README (heal segments, colors, switch, the limit that only heals the game reports are shown, heals over time among the likely missing), the party frame paragraph of the root `README.md`, `ARCHITECTURE.md` and the verified names in `DEVELOPMENT.md`, and verify each mentions incoming heals without promising heals over time
- [x] 2.2 Trace the used heal prediction names, atlas and color globals in `tools/forever-source.ps1` and verify the script runs through against the installed client
- [x] 2.3 Run `powershell -NoProfile -File tools/check.ps1` and `openspec validate add-party-frame-incoming-heals --strict` and verify both pass
