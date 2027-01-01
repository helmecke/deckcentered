## 1. Absorb shields on the party frames

- [x] 1.1 Extend `tests/lib/party_frames_mock.lua` with the damage absorb clamp enum and the two calculator methods (unit fields for the shield, results secret in combat), the absorb event, the shield color global and the texture calls the new parts use; verify `tests/party_frames.lua` and `tests/party_targeting.lua` still pass
- [x] 1.2 Write the failing tests in `tests/party_frames.lua` (shield alone, with heals, larger than missing health, full health, used up, dead and offline, roster change, secret results, anchors, mask, levels, colors and fallback, a static check of how results are used), then implement the bars, stripes and glow in `Heals.lua` and raise the mark frame level until they pass
- [x] 1.3 Verify with tests that without the damage absorb method, clamp setter or enum the heals work and no absorb event is registered, and that without the calculator nothing is made
- [x] 1.4 Rename the switch to cover absorbs, English and German, with its tooltip, and verify tests for off, on, reload and switching in combat and under open party targeting

## 2. Documentation and checks

- [x] 2.1 Update the module README, the party frame paragraph of the root `README.md`, `ARCHITECTURE.md` and the verified names in `DEVELOPMENT.md`, and verify they describe the shield and do not promise Weakened Soul
- [x] 2.2 Trace the new names in `tools/forever-source.ps1` and verify the script runs through against the installed client
- [x] 2.3 Verify `tools/check.ps1`, `openspec validate add-party-frame-absorbs --strict` and `copy-to-forever.ps1 -Package DeckCentered_PartyFrames -WhatIf` pass

## 3. Weakened Soul in the debuff line

- [x] 3.1 Extend the mock's aura container (negated filters, crowd control, candidate filters, sort direction) and write failing tests in `tests/party_frames.lua` (Weakened Soul shown once, longer and non-player debuffs left out, narrowing, limits, one centered line in both layouts, unseen member, switch, combat), then add the second debuff group in `Auras.lua` until they pass
- [x] 3.2 Update the module README, the root `README.md`, `ARCHITECTURE.md`, `DEVELOPMENT.md` and `tools/forever-source.ps1`, and verify they describe what else can show and no longer say there is no such icon
- [x] 3.3 Verify `tools/check.ps1`, `tools/forever-source.ps1`, `openspec validate --strict` for the change and the specs and `copy-to-forever.ps1 -Package DeckCentered_PartyFrames -WhatIf` pass
