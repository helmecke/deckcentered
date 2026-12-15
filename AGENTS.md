# WoW Forever addon

## Design philosophy

- Improve the Steam Deck experience, especially controller interaction and small-screen readability. Prioritize controller usability when these conflict; remain compatible with conventional PCs where practical.
- Remove friction with the least invasive effective change, and respect the player's chosen in-game Classic or Enhanced preset.
- Work independently rather than coordinating behavior with other addons.
- Enable improvements by default, with individual opt-outs exposed through the game's AddOns settings where possible. Keep preferences account-wide.

## Architecture decisions

1. Before every implementation, including fixes and refactors, read `ARCHITECTURE.md` and the applicable decisions linked there. Identify the constraints and how to verify them before editing code.
2. Record each new architectural decision and its rationale in `openspec/adr/NNNN-topic.md` and link it from `ARCHITECTURE.md` in the same change. Resolve conflicts before implementing a departure. When replacing a decision, explain why in the successor and update the index.
3. Before reporting completion, check the diff and tests against the applicable decisions. Report the ADR numbers, evidence and any remaining in-game checks.

## Development

- When a reusable controller UI design pattern emerges, load the `wow-controller-style` skill and follow its confirmation and maintenance workflow.
- Before changing addon code, load the `wow-addon` skill; it contains the Forever API, validation, and publishing workflow.
- This repo is the DeckCentered addon: `DeckCentered.toc` loads `DeckCentered.lua`; keep those names and TOC load order aligned.
- The slash command is `/dc`; document any command changes in `README.md`.
- The manifest targets Forever interface `16001` and Lua 5.1; verify the installed client/API after client updates.
- Validate changes with `wowaddons check --json` and `wowaddons try DeckCentered --json` when the CLI is installed. If unrelated installed addons produce findings, also run `check` with `WOWADDONS_DIR` pointing to a temporary AddOns directory containing only the affected packages. Report the scope of each result.
- With Lua 5.1, run `luac -p` on changed Lua files and run each `tests/*.lua` separately from the repository root. For registration or settings changes, use `examples/DeckClock` as a separate addon, run `wowaddons try DeckClock --json` and follow the README's clock test.
- For controller changes, check ADR 0004 even when only editing window behavior. After the player's `/reload`, check `wowaddons errors DeckCentered --json` and verify the capture is fresh. Distinguish simulated checks, player observations and unverified cases.
- After every addon code change that needs in-game testing, copy the complete current addon into `<Forever>/_forever_/Interface/AddOns/DeckCentered/` before asking for a test. Include the manifest and every file it references, including any new Lua modules or assets. Create the addon folder if needed. A new folder requires a client restart; edits to an existing folder can be tested with `/reload`.
- Publishing or external sharing requires explicit user approval.
