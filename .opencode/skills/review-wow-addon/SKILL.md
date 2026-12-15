---
name: review-wow-addon
description: Review a supplied DeckCentered or WoW Forever addon diff and test evidence for regressions, ADR compliance, Lua 5.1, controller behavior and in-game risks. Use for read-only addon reviews.
---

# Review a Forever addon change

Work directly and read-only. Do not delegate, invoke another review workflow, edit, deploy, publish or run checks. Use the caller's diff (including supplied new files), intended behavior and test evidence. Identify the revision or snapshot under review. If the diff is missing, request it from the caller; never substitute unrelated working-tree changes. If evidence is incomplete, review what is present and mark the gaps.

With restricted review permissions, check the Build agent's supplied API and source evidence against the diff. Use only the restricted-review section of `wow-api-research`. Do not call MCP, Git, ghq or the web, even for read-only lookups. Request missing or mismatched evidence from Build by symbol and target build; mark the claim unverified and continue reviewing the available material.

Read `ARCHITECTURE.md`, the applicable ADRs and surrounding definitions needed to trace changed behavior. Compare the before and after paths. Check only affected areas:

- **Loading and contracts:** TOC paths/order, Lua 5.1, cold login and late loads, account-wide defaults, opt-out and cleanup. For ADRs 0001–0002 trace both DeckClock load orders, each addon alone, invalid registrations, provider-owned values, callback failures and row refresh.
- **Client safety:** compare uncertain calls with the supplied signatures and source excerpts. Check payloads, nil/secret values, combat transitions, protected operations, taint, repeated handlers and stale bindings. A blocked action attributed to an addon does not establish its cause.
- **Interaction:** use `wow-controller-style` for affected acceptance cases. Check preset, mapping and device changes, tab/row reachability, prompts, fallback launchers and input release. Apply ADR 0003 to native Edit Mode, 0004 to every controller/window change and 0005 to Menu gestures.
- **Evidence:** match the caller's commands, tested files/build and results to this diff and `AGENTS.md`. Separate installed versus isolated checks, Lua simulations, actual player observations and fresh post-reload captures. Check whether a regression test would fail before the fix. Treat missing evidence as a gap, not a proven defect.

Lead with actionable regressions ordered by impact. For each give severity, changed `file:line`, triggering state or reproduction, expected versus actual effect, evidence and a focused correction or test. Identify the applicable ADR numbers. Keep hypotheses and pre-existing issues separate. If none are substantiated, say so and list remaining checks; never imply that supplied tests were run by the reviewer.
