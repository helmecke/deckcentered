# WoW Forever addon

## Design philosophy

- Improve the Steam Deck experience, especially controller interaction and small-screen readability. Prioritize controller usability when these conflict; remain compatible with conventional PCs where practical.
- Remove friction with the least invasive effective change, and respect the player's chosen in-game Classic or Enhanced preset.
- Keep addons independent. Use the [optional provider contract](DEVELOPMENT.md#settings-providers-v1) for settings integration (ADRs 0001–0002).
- Enable improvements by default, with individual opt-outs exposed through the game's AddOns settings where possible. Keep preferences account-wide.

## Architecture decisions

1. Before every implementation, including fixes and refactors, read `ARCHITECTURE.md` and the applicable decisions linked there. Identify the constraints and how to verify them before editing code.
2. Record each new architectural decision and its rationale in `openspec/adr/NNNN-topic.md` and link it from `ARCHITECTURE.md` in the same change. Resolve conflicts before implementing a departure. When replacing a decision, explain why in the successor and update the index.
3. Before reporting completion, check the diff and tests against the applicable decisions. Report the ADR numbers, evidence and any remaining in-game checks.

## Roles and handoff

- Start in Plan (default). Establish scope, evidence, decisions and acceptance criteria. Hand authorized implementation to Build. Use Explore for bounded, local, read-only searches.
- Give read-only Review the intended behavior, exact diff (including new files), revision, API and source evidence, test commands, scopes and results. Review checks the supplied evidence and requests gaps from Build; it has no shell or MCP access. Return findings to Build and recheck the revised diff with fresh evidence.
- Use Lead only by opt-in for multi-session coordination. Follow [Lead's instructions](.opencode/agents/lead.md): set `ownWork: true` and an explicit `agent: "plan"` or `agent: "build"` on every child session. Give Build workers disjoint files. Name one Build owner to deploy the integrated package and coordinate the player test.

## Project skills

Load the applicable skills from [.opencode/skills](.opencode/skills):

- `wow-addon` before changing or validating addon code or TOCs.
- `wow-api-research` for uncertain APIs, events, bindings, FrameXML or client updates. Follow the [build and source checks](DEVELOPMENT.md#verify-the-forever-build).
- `wow-controller-style` for controller UI design, implementation and review. Follow its confirmation workflow for new reusable patterns. Apply ADR 0004 even to window-only controller changes.
- `review-wow-addon` for read-only addon reviews.
- `wow-ingame-debugging` for deployment, client reproductions, taint and post-reload captures.

## Development

- This repo is the DeckCentered addon: `DeckCentered.toc` loads `DeckCentered.lua`; keep those names and TOC load order aligned.
- The slash command is `/dc`; document any command changes in `README.md`.
- The manifest targets Forever interface `16001` and Lua 5.1; verify the installed client/API after client updates.
- Run [checkout checks](DEVELOPMENT.md#check-the-checkout) with `powershell -NoProfile -File tools/check.ps1` for addon changes. Report missing tools, configured and isolated results separately.
- For changes needing [in-game verification](DEVELOPMENT.md#verify-in-game), the deployment owner must copy the complete current package after each change before requesting a test. Include the separate DeckClock example for settings or registration. Report player observations, fresh captures and untested cases separately from simulations.
- Publishing or external sharing requires explicit user approval.
