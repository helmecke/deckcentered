# Tasks

## 1. Health fill

- [x] 1.1 Model step curves, `UnitHealthPercent`, `SetAlpha`, `UnitClass` and class colors in `tests/lib/secure_mock.lua`, with secret results that fail on any use other than passing them on; verify with a self-check in `tests/secure_party.lua` for 0, 3, 4, 50, 99 and 100 percent.
- [x] 1.2 Replace the health bar in `WheelRing.lua` with the 25 fill levels per share; verify in Lua for two to five people that exactly one level shows per living member, its depth matches their health, 99% stops short of the rim, and every quad stays within the rims and off the dividers.
- [x] 1.3 Color the fill by class, with green when the class is secret or missing; verify each case in Lua.
- [x] 1.4 Follow both health events only while the wheel is open; verify with secret values in and out of combat, and that neither a health event nor reopening with the same count lays anything out again.
- [x] 1.5 Show dead members with no fill, a grey portrait and "Dead", and members who left with no fill; verify both, and that a dead member can still be picked.

## 2. Border, names and aim

- [x] 2.1 Order fill, outline, portrait and text by frame level, and make names white with a dark outline; verify the levels, font flags and positions in Lua, and that the layout still fits 1280x800.
- [x] 2.2 Replace the gold tint with the gold outline; verify for two to five people that it lies just inside the aimed share only, moves with the aim, disappears without one, and tints no share.
- [x] 2.3 Remove the code left unused by the bar and the gold rows; verify that eight-slot wheels opened after a party wheel show nothing left over, and that the plain ring without the atlas still draws.

## 3. Documentation and integration

- [x] 3.1 Update the health wording in `DEVELOPMENT.md` and `DeckCentered_Party/README.md`; verify that neither still describes a party health bar as current behavior.
- [x] 3.2 Add the relied-on curve, health and alpha functions to `tools/forever-source.ps1`; verify it exits 0 against the installed build.
- [ ] 3.3 Run `powershell -NoProfile -File tools/check.ps1`; verify exit 0.
