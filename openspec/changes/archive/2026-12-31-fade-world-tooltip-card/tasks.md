# Tasks

## 1. Reproduce the dismissal

- [x] 1.1 Extend the mock in `tests/world_tooltips.lua` with `FadeOut` and a world-cursor dismissal in the game's order (`SetOwner`, `ClearHandlerInfo`, `FadeOut`, a later `Hide`), and replace the assertion that accepts a visible native fade; verify that the new test fails against the current module because the card is hidden and suppression is off.
- [x] 1.2 Trace `self:FadeOut();` in `GameTooltip.lua` through `tools/forever-source.ps1`; verify that the script exits 0 against the installed build.

## 2. Fade the card

- [x] 2.1 In `DeckCentered_Tooltip/WorldTooltip.lua`, remember a presented card at dismissal, hook `FadeOut`, resume suppression and fade the panel; verify that the test from 1.1 passes, that suppression ends on the native hide, and that the card finishes its fade when either fade ends first.
- [x] 2.2 Cover interruptions in `tests/world_tooltips.lua`; verify that a new inspection shows at full opacity, that a UI tooltip and switching the card off remove it at once, and that a hide without a fade removes it at once.
- [x] 2.3 Cover the native paths in `tests/world_tooltips.lua`; verify that an ineligible subject keeps its native fade, that a unit frame's later `FadeOut` neither suppresses it nor revives a card, that a missing `FadeOut` raises no error, and that a refused animation leaves no card and no suppression.
- [x] 2.4 Update `DeckCentered_Tooltip/README.md` to say that the card fades out when inspection ends; verify the statement against the spec's scenarios.

## 3. Integration verification

- [x] 3.1 Run `powershell -NoProfile -File tools/check.ps1`; verify exit 0.
- [x] 3.2 Run `openspec validate fade-world-tooltip-card --strict`; verify that it passes and that `design.md` records any decision changed during implementation.
