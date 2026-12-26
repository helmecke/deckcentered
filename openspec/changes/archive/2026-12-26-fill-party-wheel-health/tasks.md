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
- [x] 3.3 Run `powershell -NoProfile -File tools/check.ps1`; verify exit 0.

## 4. Smooth edges

- [x] 4.1 Add `tools/wheel-art.lua`, commit its pictures to `DeckCentered/Art` and package them; verify in Lua that it reproduces the committed files byte for byte, that the shapes keep to the radii and gap of `WheelRing.lua` with soft edges, and that the staged package holds them.
- [x] 4.2 Draw the fill with the share pictures and circle masks, ending inside the ring art's inner border, light the aimed share's border with the stock highlight in turned pieces, and remove the quad code; verify for two to five people the picture and turn per share, the mask radius per level, one visible level, the tint, the lit pieces on the aimed share only and on its dividers, no new layout on health events, and unchanged eight-slot wheels.
- [x] 4.3 Update `DEVELOPMENT.md` and `tools/forever-source.ps1`; verify the trace exits 0 against the installed build.
- [x] 4.4 Render the committed files offline at the screenshot's scale, five shares with mixed health and one aimed, next to the old quads; verify smooth edges, even gaps and the lit border on the inner border.
- [x] 4.5 Run `powershell -NoProfile -File tools/check.ps1`; verify exit 0.

## 5. Review fixes

- [x] 5.1 Mask the lit border to everything but the aimed share with a generated complement picture; verify that the mask turns with the share and that it and the share picture add up to full alpha at every pixel.
- [x] 5.2 Fall back to the gold lines when the highlight or its mask does not load; verify with a `SetTexture` that returns false.
