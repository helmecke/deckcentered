# Tasks

## 1. Text around the ring

- [x] 1.1 Show the top block (`header`, `headerBar`, `groupLabel`, dots, shoulder prompts) in `WheelRing.lua` only for wheels with more than one page, and never on a party wheel; verify in Lua for the open method, a registered wheel and Custom with one and with several pages, and that switching between them and a party wheel leaves nothing over.
- [x] 1.2 Remove `footerBar`, `selected`, `prompts`, the `close` argument, the close-hint code in `Wheel.lua` and `SecureWheel.lua` and the strings `wheelAim` and `wheelLauncherClose`; verify in Lua that no wheel draws the bottom bar, an aimed name or a hint, that the aim is still marked, that B and the launcher still close, and by search that nothing refers to the removed names. Update the assertions that read the removed texts, among them in `tests/secure_wheel.lua`, `tests/secure_custom.lua` and `tests/secure_party.lua`. Keep the `FIT_*` values and correct their comment, which names the header and footer.
- [x] 1.3 Draw the empty message in the middle of the ring; verify in Lua for Custom without windows, an empty page of a wheel with several pages and a custom `emptyText` on the open method, and that it clears on the next page with entries.

## 2. Spell in the middle

- [x] 2.1 Pass the spell from `SecureWheel.lua` to the party drawing and show its icon and name (at most two lines) in the middle; add `C_Spell.GetSpellTexture` to the mocks in `tests/lib/secure_mock.lua` and `tests/party_casting.lua`; verify in Lua in and out of combat, on a switch to another spell, without a texture, that icon and text box lie within 73 units of the center, and that other wheels show neither.
- [x] 2.2 Add `GetSpellTexture` and `GetSpellName` to `tools/forever-source.ps1`; verify it exits 0 against the installed build.

## 3. Documentation and integration

- [x] 3.1 Update `README.md` (the Custom wheel's "prompts", how to aim and close) and `DeckCentered_Party/README.md` (spell in the middle), and `DEVELOPMENT.md` (when `title`, group titles and `emptyText` show, and the source-lineage rows that name the header, footer and selected label); verify that none describes removed text as current behavior and that `ARCHITECTURE.md` needs no change.
- [x] 3.2 Run `powershell -NoProfile -File tools/check.ps1`; verify exit 0.

## 4. Round, centered hub icon

- [x] 4.1 Draw the hub's spell icon with the gamepad action bar's round mask and rim in `WheelRing.lua`; verify in Lua the mask, the rim, both hidden on other wheels and without a texture, and a round icon without the rim atlas. Add the art to `tools/forever-source.ps1` and verify it exits 0.
- [x] 4.2 Center icon and name together from the measured text height; verify in Lua for one and two lines, unusable measures, icon alone and name alone, all within 73 units.
- [x] 4.3 Describe the round icon in `DEVELOPMENT.md` and `DeckCentered_Party/README.md`, run `tools/check.ps1` and `openspec validate --strict`; verify both pass.
