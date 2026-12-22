# Tasks

## 1. Standalone package and placement

- [x] 1.1 Create `addons/DeckTooltip/` with an Interface 16001 TOC, optional DeckCentered dependency, addon namespace, and account-wide defaults. Verify a clean start enables the feature with neither DeckCentered nor ImprovedForever loaded and that the TOC only lists packaged files.
- [x] 1.2 Reuse `ScreenPlacement.lua`, apply the `TOP` default and saved insets, and recompute fitting on card size, display size, and UI scale changes. Extend `tests/screen_placement.lua` to check copy parity and verify that fitting preserves saved values.

## 2. Tooltip card and lifecycle

- [x] 2.1 Adapt the compatible card, diamond, portrait, level, and text rendering code described in `design.md`. Package the full MIT notice and trace reused code to its source. Verify with Lua fixtures that unit and object snapshots produce the correct card, level and portrait details clear when the subject changes, and long localized text either fits or requests native fallback.
- [x] 2.2 Verify the chosen observation and suppression APIs against Forever 71542, then connect the card to native world inspection. Suppress the native tooltip only after the replacement is ready; release suppression on hide, reuse for an ordinary UI tooltip, unusable data, or disable. Cover world unit and object updates, a selected target after inspection ends, shared-owner UI tooltip reuse, restricted data, and an unrepresentable interaction prompt in a Lua lifecycle regression.

## 3. Settings and documentation

- [x] 3.1 Expose the opt-out in the game's AddOns settings and register the same preference plus placement and reset under Display in `/dc`. Verify both DeckCentered load orders, toggle-only hosts, live disable, reset, and saved placement after reload without the host using the repository's settings test patterns.
- [x] 3.2 Document installation and the controls in the package README. Check that the instructions distinguish the standalone opt-out from optional `/dc` placement and describe the first-version scope for other world tooltip replacements.

## 4. Package verification

- [ ] 4.1 Stage DeckTooltip in `tools/check.ps1`, including the MIT notice, and add its isolated dry run. Run `powershell -NoProfile -File tools/check.ps1`; inspect Lua 5.1 syntax, test results, and installed versus isolated WowAddons results. Verify the isolated package starts without DeckCentered, ImprovedForever, or Spoken and contains the files it uses.
