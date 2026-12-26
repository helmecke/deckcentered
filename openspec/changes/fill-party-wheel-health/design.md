# Design

## Context

See [proposal.md](proposal.md) for motivation and the [controller-wheel delta](specs/controller-wheel/spec.md) for behavior.

`CreateShares` in `DeckCentered/WheelRing.lua` draws the portrait, name, a `StatusBar` and the gold highlight, which is made of 2-unit rows. `CreatePartyRing` draws the stock ring art in turned sectors with `SetVertexOffset`.

In combat, party health is secret: addon code can pass it to widgets but cannot calculate or compare with it. So no script can work out how far a fill reaches. A `StatusBar` accepts secret values but only fills in a straight line.

Static evidence, from Forever `1.60.1 (71619)`, revision `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`:

- `UnitHealthPercent(unit, usePredicted, curve)` returns the curve's result for the health percentage, which may be secret (`UnitDocumentation.lua`). Blizzard's `CurveConstants.lua` uses 0 to 1 as the input range.
- A curve of type `Enum.LuaCurveType.Step` holds each point's value until the next point and changes on an exact match (`LuaCurveObjectConstantsDocumentation.lua`, `Blizzard_AuraContainerShared.lua`).
- `Frame:SetAlpha` accepts secret values from addon code (`SimpleFrameAPIDocumentation.lua`).
- `UnitClass` may return secret values, or nothing.

The first build drew each level and the outline as plain-colored quads. On 2026-12-25 the user tried it in the game: the fill follows health, but "edges look shoppy can we move the prerendered border graphic over the fill?" The game does not antialias the edges of textures with moved corners, and 12-degree chords add to it.

## Goals / Non-Goals

**Goals**

- Follow secret health without reading it.
- Lay geometry out only when the number of shares changes; a health event only sets alpha.
- Smooth edges at the rim, hub, dividers, health edge and outline.

**Non-Goals**

- A perfectly smooth fill, or a fill for other wheels.

## Decisions

### Confirmed by the user

All on 2026-12-25.

| Topic | Decision | Reason, conditions and what it supersedes |
| --- | --- | --- |
| Goal | "I want heal in party wheel to fill the compartment instead of simple health bar, it should use class colors and leave border intact name and profile should still be visible" | Supersedes the name and health bar chosen for `add-party-wheel`. |
| Fill direction | Hub outward. | Chosen from a sketch over bottom to top, clockwise and left to right. |
| Missing health | The plain wheel background. | Chosen over a dim class color and dark red. |
| Aimed share | A gold outline just inside the border. | Lead's recommendation: a tint changes class colors. Supersedes the gold fill of `add-party-wheel`. Accepted cost: a thinner mark. Chosen over dimming the others. |
| Dead member | Empty share, grey portrait, "Dead". | Lead's recommendation: a grey-filled share could read as full health. |
| Smooth edges (after the first in-game try, screenshot of five shares) | Keep the stock art below the fill and draw the fill, the health edge and the outline from our own soft-edged pictures. | The user asked to move the border graphic over the fill, to stop the jagged edges. Not done: the stock atlas holds the border and the near-black plate in one picture, so on top it would hide the fill, and cutting the border out with quads would give the same hard edges again. Supersedes the quad shape and quad outline below. |
| Scope summary | Confirmed, including: "profile" is the round portrait and "border" the rims and dividers; the small bar goes; depth measures health, so 50% reaches halfway out; white names with a dark outline; today's green when the class is withheld; no setting, numbers or low-health warning; casting, aiming and other wheels unchanged; the fill grows in small steps. | Closes the interview. |

### Implementation choices

- **Levels.** Each share gets 25 frames, one per 4% of health. Level k holds the whole fill from the hub to k/25 of the way to the rim. Its step curve is 1 only from k/25 up to the next level, so exactly one level shows. Level 1 also covers anything below 4%, and level 25 needs full health, so a small loss is always visible. Rejected: stacked rings that each switch on, whose edges can leave seams and whose overlaps darken a translucent color; and a `StatusBar`, which cannot fill outward.
- **Setting the level.** On `UNIT_HEALTH` and `UNIT_MAXHEALTH`, pass `UnitHealthPercent(unit, true, curve)` straight to each level frame's `SetAlpha`. The 25 curves are created once and shared by all shares. The translucency, about 0.75 so the wheel's art shows through, belongs to the textures, not to the frame's alpha.
- **Art.** `tools/wheel-art.lua` writes white pictures with an antialiased alpha channel to `DeckCentered/Art`: per party size 2 to 5 one share shape and one outline shape, centered at the top, and one filled circle. Its radii, divider gap and outline width are read from `WheelRing.lua`. They are 32-bit RLE TGA files, which the client documents as supported ([TextureBase:SetTexture](https://warcraft.wiki.gg/wiki/API_TextureBase_SetTexture)); together they are far smaller than the 8 MB uncompressed ones would take. Shares are 512 pixels for 512 units, one pixel per unit at the screenshot's scale; the circle is 256 pixels. Rejected: stock circle masks, whose resolution and soft edge are not ours to choose, and any art taken from the game or other addons.
- **Shape.** A level is the share picture, turned with `SetRotation` for its share, tinted with `SetVertexColor` and cut by the circle mask at the level's radius. The picture has the hub arc, the rim arc and the two sides, so the mask only shapes the health edge; level 25's mask lies beyond the rim, so the rim is not softened twice. This replaces about 750 quads with 125 textures and their masks.
- **Aim outline.** One texture with the outline picture, turned to the aimed share and tinted opaque gold, 5 units wide. `Row` stays for the plain ring used when the atlas is missing.
- **Edges against the border.** Measured on the user's screenshot (1 unit is about 1 pixel), the stock bevels with their dark outlines are: hub lit to 71.5 and outline to about 72.5; divider lit within 1.5 of its line and outline to 3.5; rim brown inner face from 224 to 228.5, outline to 231, lit from there. The fill now runs from 72.5 to 228 and stays 3.5 off a divider line (before: 73, 226, 4). Each dark outline and lit band stays uncovered. The fill covers most of the rim's flat inner face, which showed as a dark gap wider than at the other edges.
- **Order.** From back to front: ring art, fill, outline, then portrait, name and "Dead" on their own frame. Set frame levels explicitly, since all of it uses one draw layer.
- **Text.** Names are white with the font's outline flag, aimed or not. "Dead" sits over the portrait. Without the bar, portrait and name move to the middle of the share's depth.
- **Color.** Take `UnitClass`'s second result. If it is secret or missing, or has no class color, use today's green (0.1, 0.8, 0.2). Otherwise use `C_ClassColor.GetClassColor`. Set it when the wheel opens.
- **Dead or gone.** Hide all levels of that share. A withheld death state counts as alive, as today.

## Risks / Trade-offs

- [`SetAlpha` with a secret curve result has not been tried in the client] → The documentation allows it, and the mock enforces that values are only passed on. If the client refuses, no other way to fill outward is known; ask the user for another direction instead of guessing.
- [Masks on a turned texture, and the addon's own TGA files, have not been tried in the client with this wheel] → Both are documented and the mask is round, but the first try should look at all five shares.
- [The gap to the border is measured on one screenshot, to about a unit] → Change the constants in `WheelRing.lua` and run the generator again.
- [Up to 25 `SetAlpha` calls per health event] → Only while the wheel is open, and only for the member who changed.
- [The outer half of a share has more area, so 50% health colors less than half of it] → Follows from measuring health by depth, which the user confirmed.
- [A gold outline has little contrast on a yellow Rogue or orange Druid] → The outline is opaque and the fill translucent.

## Assumptions

Not observed in the client:

- The soft edges look as smooth in the client as in an offline rendering of the same files.
- The colors and white names are readable at 1280x800.
