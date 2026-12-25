# WoW Forever addon

## Design philosophy

- Improve the Steam Deck experience, especially controller interaction and small-screen readability. Prioritize controller usability when these conflict; remain compatible with conventional PCs where practical.
- Remove friction with the least invasive effective change, and respect the player's chosen in-game Classic or Enhanced preset.
- Our addons form one family: each is a DeckCentered module named `DeckCentered_<Module>`, has its own root folder and requires the core. Demos live in `examples/`. Outside authors integrate through the [optional provider contract](DEVELOPMENT.md#settings-providers-v1).
- Enable improvements by default, with individual opt-outs exposed through the game's AddOns settings where possible. Keep preferences account-wide.

## OpenSpec verification

- Keep player in-game tests out of OpenSpec changes, including tasks, checklists, and playtest logs. Use agent-runnable verification for completion. After all tasks are done, give the player a short optional “Recommended in-game checks” list in the final reply.

## Verification and deployment

- Run `powershell -NoProfile -File tools/check.ps1` before committing code or tooling changes.
- Deploy with `.openchamber/copy-to-forever.ps1`; preview with `-WhatIf`. It deletes files a package does not contain.
- Add new addon packages to `tools/packages.ps1`.

## Skills

- Where upstream `wow-*` skills differ from this file, the specs, `DEVELOPMENT.md` or the skills in `.opencode/skills`, follow the project's own guidance.

## Commits

- Commit each completed task or meaningful milestone separately. Stage only files belonging to that task or milestone, and preserve unrelated worktree changes.
