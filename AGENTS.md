# WoW Forever addon

## Design philosophy

- Improve the Steam Deck experience, especially controller interaction and small-screen readability. Prioritize controller usability when these conflict; remain compatible with conventional PCs where practical.
- Remove friction with the least invasive effective change, and respect the player's chosen in-game Classic or Enhanced preset.
- Keep addons independent. Use the [optional provider contract](DEVELOPMENT.md#settings-providers-v1) for settings integration.
- Enable improvements by default, with individual opt-outs exposed through the game's AddOns settings where possible. Keep preferences account-wide.

## OpenSpec verification

- Keep player in-game tests out of OpenSpec changes, including tasks, checklists, and playtest logs. Use agent-runnable verification for completion. After all tasks are done, give the player a short optional “Recommended in-game checks” list in the final reply.

## Commits

- Commit each completed task or meaningful milestone separately. Stage only files belonging to that task or milestone, and preserve unrelated worktree changes.
