## Context

See proposal.md. The game reads `## Group`, `## IconTexture` and `## IconAtlas` from TOCs (`Blizzard_AddOnList/AddonList.lua`, wow-ui-source 2b3f093, 1.60.1.71619); a group value must equal the parent's folder name.

## Goals / Non-Goals

**Goals:** one root folder per family addon, shared naming, modules that rely on the core.

**Non-Goals:** splitting the wheel out of the core, release packaging, migrating settings or removing old installed folders, renaming example folders.

## Decisions

Decided by the parent agent on behalf of the owner:

- Layout, names, titles, group and required dependency as in proposal.md, following ImprovedForever.
- Saved variable names, commands, IDs, binding and frame names stay. DeckCentered_Tooltip therefore keeps the literal provider ID `DeckTooltip`, which used to be its folder name.
- Examples keep behaviour, `OptionalDeps` and DeckClock's own placement copy.

Technical decisions by the implementing agent:

- `DeckCentered.ScreenPlacement` exposes the core's `resolve` and `apply` for our modules. It is not part of the contract for other authors, whose addons must keep working without the core.
- Icons are textures that Forever 71619 client code itself references: `inv_gizmo_03` (core), `INV_SideTab_GroupFinder_c60` (Party), `inv_misc_spyglass_03` (Tooltip).
- DeckCentered_Party keeps refusing quietly when the core has no party wheel, since the folders are copied separately and can differ in age.

## Risks / Trade-offs

- Renamed folders start with default settings until the player copies the old SavedVariables files → documented in the module READMEs and the hand-over.
- Old installed folders would run beside the new ones and hook the same things → the player removes them.
- Icon art and grouping are shown only by the client → verified from client source, not seen in game.

## Open Questions

None.
