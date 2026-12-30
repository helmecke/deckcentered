# Tasks

## 1. Class portraits

- [ ] 1.1 Extend `tests/lib/party_frames_mock.lua` with `UnitClass` (may return nothing or a secret), `UnitIsHumanPlayer`, `GetClassAtlas`, the CVar `ReplaceOtherPlayerPortraits` and atlas and portrait calls that replace each other. Verify the existing party tests still pass
- [ ] 1.2 Show the class icon by the CVar, mask the portrait with `CircleMask` and follow `CVAR_UPDATE` and `PORTRAITS_UPDATED`. Verify in `tests/party_frames.lua`: off, on, switched at once also in combat, own-portrait CVar without effect, non-player, secret and missing class, dead and offline greying, missing `GetClassAtlas`

## 2. Leader and role icons

- [ ] 2.1 Extend the mock with `UnitIsGroupLeader`, `HasLFGRestrictions`, `UnitGroupRolesAssignedEnum` and `Enum.LFGRole`, each answer able to be secret. Verify the existing party tests still pass
- [ ] 2.2 Add `DeckCentered_PartyFrames/Roles.lua` with both icons, list it in the TOC and refresh it with the frame and on `PARTY_LEADER_CHANGED` and `PLAYER_ROLES_ASSIGNED`. Verify with tests: leader, guide, passing leadership in combat, each role, no role, secret answers, dead and offline, fading with the frame, places clear of name, bars, auras, slot and badge, no mouse, each missing call
- [ ] 2.3 Let the switch `marks` cover both icons and name them in its tooltip in both languages. Verify with tests: off and on, reload, in combat and under open party targeting, class portrait unaffected
- [ ] 2.4 Describe icons, portraits and the switch in the module README, the root `README.md`, `ARCHITECTURE.md` and the verified names in `DEVELOPMENT.md`, and verify each mentions them

## 3. Checks

- [ ] 3.1 Trace the used calls, events, CVar and atlases in `tools/forever-source.ps1` and verify the script runs through against the installed client
- [ ] 3.2 Run `powershell -NoProfile -File tools/check.ps1`, `openspec validate add-party-frame-roles --strict` and `.openchamber/copy-to-forever.ps1 -Package DeckCentered_PartyFrames -WhatIf` and verify they pass
