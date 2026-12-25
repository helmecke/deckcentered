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

## Goals / Non-Goals

**Goals**

- Follow secret health without reading it.
- Lay geometry out only when the number of shares changes; a health event only sets alpha.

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
| Scope summary | Confirmed, including: "profile" is the round portrait and "border" the rims and dividers; the small bar goes; depth measures health, so 50% reaches halfway out; white names with a dark outline; today's green when the class is withheld; no setting, numbers or low-health warning; casting, aiming and other wheels unchanged; the fill grows in small steps. | Closes the interview. |

### Implementation choices

- **Levels.** Each share gets 25 frames, one per 4% of health. Level k holds the whole fill from the hub to k/25 of the way to the rim. Its step curve is 1 only from k/25 up to the next level, so exactly one level shows. Level 1 also covers anything below 4%, and level 25 needs full health, so a small loss is always visible. Rejected: stacked rings that each switch on, whose edges can leave seams and whose overlaps darken a translucent color; and a `StatusBar`, which cannot fill outward.
- **Setting the level.** On `UNIT_HEALTH` and `UNIT_MAXHEALTH`, pass `UnitHealthPercent(unit, true, curve)` straight to each level frame's `SetAlpha`. The 25 curves are created once and shared by all shares. The translucency, about 0.75 so the wheel's art shows through, belongs to the textures, not to the frame's alpha.
- **Shape.** A level is a row of plain-colored quads placed with `SetVertexOffset`, as the ring already does, each at most 12 degrees wide. The chord then misses the true curve by about 1.2 units at the rim. The side edges run parallel to the dividers at `FILL_GAP`, within `FILL_INNER` and `FILL_OUTER`, so the border stays clear. This gives about 30 quads per level and 750 in all, created with the first party wheel and reused. Rejected: a circle mask, because how masks behave on textures with moved corners is unverified, and it cannot cut the round hub edge.
- **Aim outline.** Draw it once for the aimed share from the same quads: two arcs and two sides, 5 units wide, opaque gold. It replaces the gold rows and `ShareStrip`. `Row` stays for the plain ring used when the atlas is missing.
- **Order.** From back to front: ring art, fill, outline, then portrait, name and "Dead" on their own frame. Set frame levels explicitly, since all of it uses one draw layer.
- **Text.** Names are white with the font's outline flag, aimed or not. "Dead" sits over the portrait. Without the bar, portrait and name move to the middle of the share's depth.
- **Color.** Take `UnitClass`'s second result. If it is secret or missing, or has no class color, use today's green (0.1, 0.8, 0.2). Otherwise use `C_ClassColor.GetClassColor`. Set it when the wheel opens.
- **Dead or gone.** Hide all levels of that share. A withheld death state counts as alive, as today.

## Risks / Trade-offs

- [`SetAlpha` with a secret curve result has not been tried in the client] → The documentation allows it, and the mock enforces that values are only passed on. If the client refuses, no other way to fill outward is known; ask the user for another direction instead of guessing.
- [750 textures may cause a short hitch at the first opening] → Create them once and never lay them out again for an unchanged count. If a hitch shows, use fewer levels or wider quads.
- [Up to 25 `SetAlpha` calls per health event] → Only while the wheel is open, and only for the member who changed.
- [The outer half of a share has more area, so 50% health colors less than half of it] → Follows from measuring health by depth, which the user confirmed.
- [A gold outline has little contrast on a yellow Rogue or orange Druid] → The outline is opaque and the fill translucent.

## Assumptions

Not observed in the client:

- The fill shows no visible seams between quads.
- The colors and white names are readable at 1280x800.
