# Proposal

## Why

The classic party frames do not say who leads the group or who tanks and heals, which Blizzard's party frames show. They also ignore the game option "Replace Player Frame Portraits", so a player who chose class icons sees faces again as soon as the module is on.

The user asked on 2026-12-30: "Add Leader and role icons and respect blizzard setting "replace player frame portaits"".

## What Changes

- A leader icon on the frame of the group leader, with Blizzard's guide icon instead where the group is restricted by the group finder.
- A role icon (tank, healer, damage) on the frame of a member who has a role. Without a role there is no icon.
- With the game option "Replace Player Frame Portraits" on, a member's portrait is their class icon, as on Blizzard's party frames.
- The portrait gets Blizzard's circle mask.
- The existing switch "Party frame status marks" also turns the leader and role icons off. No new switch.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `party-frames`: the frames show leadership, role and, by the game option, class portraits; the status marks switch covers the two icons.

## Impact

- `DeckCentered_PartyFrames/`: main file, a new file for the two icons, TOC and README.
- `tests/party_frames.lua`, `tests/lib/party_frames_mock.lua`.
- `tools/forever-source.ps1`, `ARCHITECTURE.md`, `DEVELOPMENT.md`, root `README.md`.
- Clicks, D-pad party targeting and the wait for the end of combat are unchanged.
