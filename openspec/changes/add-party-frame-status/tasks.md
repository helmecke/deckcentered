# Tasks

Start after `add-party-frame-incoming-heals` is implemented and committed.

## 1. Range fading

- [x] 1.1 Extend `tests/lib/party_frames_mock.lua` with `UnitInRange` (both results secret), `C_CurveUtil.EvaluateColorValueFromBoolean` accepting secrets, `UnitPhaseReason`, `RegisterUnitEvent` and the events `UNIT_IN_RANGE_UPDATE` and `UNIT_PHASE`, with a secret alpha staying secret. Verify the existing party tests still pass
- [ ] 1.2 Add `DeckCentered_PartyFrames/Status.lua` with fading as in design.md, list it in the TOC, call it from `Attach` and `Refresh`. Verify in `tests/party_frames.lua`: in range, out of range, unchecked, offline, plain and secret phase, the event updating only its frame, secret results in combat without error or blocked action
- [ ] 1.3 Add the switch `range` with its German label after `heals`, on by default. Verify with tests: off and on while a member is out of range, reload, disabled with the frames off, switching in combat and under open party targeting
- [ ] 1.4 Verify with tests that the frames work and no range or phase event is registered when `UnitInRange`, the curve call or `UnitPhaseReason` is missing
- [ ] 1.5 Describe fading and its switch in the module README and verify the text matches the spec

## 2. Status marks

- [ ] 2.1 Extend the mock with `GetReadyCheckStatus`, `UnitHasIncomingResurrection`, `C_IncomingSummon`, `UnitThreatSituation` (each able to return a secret), `SetIgnoreParentAlpha` on the new frame and the new events. Verify the existing party tests still pass
- [ ] 2.2 Add the mark frame with slot and badge and the ready check to `Status.lua`. Verify with tests: the three states, a confirm, finish with an unanswered member, removal after 10 s, a new check during the wait, a roster change, a secret answer without error, place, size and ignored parent alpha
- [ ] 2.3 Add summon and resurrection to the slot. Verify with tests: each summon state, a resurrection starting and ending on a dead member with "Dead" staying, the order ready check, summon, resurrection, the lower one returning, secret results without error
- [ ] 2.4 Add the aggro badge. Verify with tests: states nil, 0, 1, 2, 3 and secret, dead and offline, the event, and the target mark unchanged
- [ ] 2.5 Add the switch `marks` with its German label after `range`, on by default. Verify with tests: off and on while marks apply, during a ready check, reload, disabled with the frames off, switching in combat and under open party targeting
- [ ] 2.6 Verify with tests that each missing call drops only its own mark and registers none of its events
- [ ] 2.7 Update the module README (marks, switch, that switching them off leaves no ready check marks, replace the sentence that ready check marks are hidden), the party frame paragraph of the root `README.md`, `ARCHITECTURE.md` and the verified names in `DEVELOPMENT.md`, and verify each mentions the new displays

## 3. Checks

- [ ] 3.1 Trace the used calls, events and atlases in `tools/forever-source.ps1` and verify the script runs through against the installed client
- [ ] 3.2 Run `powershell -NoProfile -File tools/check.ps1` and `openspec validate add-party-frame-status --strict` and verify both pass

## Workflow follow-up

- Archive after `add-party-frame-incoming-heals`, so that "Core information only" keeps both changes.
