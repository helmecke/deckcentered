# Design

## Context

Source evidence only, from Gethe/wow-ui-source at `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac` (Forever 1.60.1 71619). Nothing below was observed in the client. Paths are under `Interface/AddOns/`; `API/` is `Blizzard_APIDocumentationGenerated/`, `AC/` is `Blizzard_AuraContainer/`.

Filters:

- `Blizzard_FrameXMLUtil/AuraUtil.lua:273`: `PLAYER` is auras "cast by the player, or by the player's pet or vehicle".
- `AuraUtil.lua:274`: `RAID` is "helpful auras the player can apply and harmful auras the player can dispel". `AuraUtil.lua:545` and `Blizzard_UnitFrame/Shared/PartyMemberFrame.lua:143` use `HARMFUL|RAID` for the game's own "only dispellable" display.
- `AuraUtil.lua:284`: `RAID_PLAYER_DISPELLABLE` is "auras someone in the player's raid can dispel".

Secrecy:

- `API/SecretPredicatesDocumentation.lua:80-87`: aura data is secret in combat, encounters, Mythic+ and PvP matches; spells flagged never or always secret override that.
- `API/UnitAuraDocumentation.lua:208-222`: aura data by index is secret then. `:647`: the `UNIT_AURA` payload (unit, `isFullUpdate`, added auras, updated and removed instance ids; `API/UnitConstantsDocumentation.lua:56-64`) is secret then. `:475` and `:515` (instance ids, filtered-out test) carry `RequiresUnitAuraAccess`.
- `API/SimpleTextureBaseAPIDocumentation.lua:604-606` and `API/SimpleFontStringAPIDocumentation.lua:664-667`: addon code may pass secrets to `SetTexture` and `SetText`. `API/FrameAPICooldownDocumentation.lua:281-285` and `:308-311`: it may not pass them to `SetCooldown` or `SetCooldownFromDurationObject`. So addon code cannot draw the sweep in combat.

Engine-driven container, usable by addons:

- `AC/Blizzard_AuraContainer.toc:7`: its Lua runs in the secure environment; `AC/Blizzard_CustomAuraContainer.xml:4-5` allows addons to create it.
- `AC/Blizzard_CustomAuraContainer.lua:286-328`: `AddAuraGroup(key, filter, options)` takes a filter string, a frame limit, a sort method and an `initializeFrame` callback.
- `AC/Blizzard_CustomAuraButton.lua:87-249`: icon, stack count, cooldown and dispel-type border are regions the addon hands over; the engine writes the secret values.
- `AC/Blizzard_AuraContainer.lua:40-48,157-181`: it follows one unit's `UNIT_AURA` while visible and refreshes on show.
- `AC/Blizzard_AuraContainerShared.lua:105-108` and `AC/Blizzard_AuraContainerFrameProviders.lua:75-91`: frames come in batches of 10, `initializeFrame` runs first, then tainted code is denied access while auras are secret.
- `AC/Blizzard_ManagedAuraContainer.lua:63-65`: `UpdateAllAuras` only marks the container dirty. Without the processing policy the container does not refresh on a roster change by itself (`AC/Blizzard_CustomAuraContainer.lua:589-639`).

Blizzard reference: the classic party frame shows 15-unit icons with a 17-unit dispel border, hanging below the frame from `x=48, y=-43` (`Blizzard_UnitFrame/Shared/PartyFrameTemplates.xml:5-27`, `Mainline/PartyFrameTemplates.xml:369-374`), limited to 4 debuffs, with buffs only in a tooltip (`Shared/PartyMemberFrame.lua:5-6,26-27`). Compact frames use 11 units on a 72x36 frame (`Shared/CompactUnitFrame.lua:11-13`). Dispel colors come from `AuraUtil.SetAuraBorderAtlas`.

Space: frames are 120x53 with 4 units between neighbors. From the Gamepad UI preset (`Blizzard_EditMode/Mainline/EditModePresetLayouts.lua`), the action bar frame is 656x202 at bottom center `y=110` (`:1281-1285`, `Blizzard_GamepadActionBars/MainActionBarFrame.xml:4`), the cast bar sits 20 above it, and player and target frames start at `y=295`, 185 either side of center.

Reference only: the installed EllesmereUIRaidFrames 10.2.7 creates `CustomAuraContainerTemplate` containers in this client and turns mouse input off on aura buttons at creation, noting they come click-enabled. Its license does not permit reuse.

## Goals / Non-Goals

**Goals:** see proposal.md. No aura data read or compared by addon code.

**Non-Goals:** tooltips, duration numbers, canceling or removing auras by click, a choice of filters or sizes, pet, player or raid auras, weapon enchants.

## Decisions

### Decision log

"Player" is the addon's owner, whose choice reached the planner through the lead session. "Planner" is the planning agent (Sonnet 5.6); its choices are not confirmed by the player.

| # | Decision | By | Reason | Conditions / supersedes |
| --- | --- | --- | --- | --- |
| 1 | Show on each teammate only debuffs the player can remove and buffs the player cast | Player, 2026-12-29 | Controller play needs both | Must work in combat. Supersedes decision 7 of `add-gamepad-party-frames` (no auras) |
| 2 | No pet frame, no player frame, no other auras | Player | Scope | |
| 3 | "Buffs I cast" includes long and permanent passive buffs | Planner, on the lead session's request to settle it | Decision 1 sets no duration limit | |
| 4 | Use Blizzard's aura container, one per frame | Planner | Only way to select and draw secret auras, sweep included; least code | Alternative: own icons from `C_UnitAuras`, rejected: no sweep and secret handling in addon code |
| 5 | Filters `HARMFUL|RAID` and `HELPFUL|PLAYER` | Planner | Engine-side meaning matches decision 1 | `PLAYER` includes pet and vehicle casts; kept as the engine defines it |
| 6 | Icons 20x20 units, 2 apart; at most 5 buffs and 5 debuffs | Planner | A third larger than Blizzard's 15 for the Steam Deck screen, and five fit the 120-wide frame | |
| 7 | Buffs in the lower line, removable debuffs in the line above; an empty line collapses | Planner | The rare second line is the one that reaches higher | |
| 8 | Row: above each frame, centered, 2 above it. Column: right of each frame, 4 away, bottoms 5 above the frame's | Planner | Neighbors are only 4 apart along the layout axis; below the row lie the action bars | Supersedes Blizzard's below-the-frame placement |
| 9 | Buffs sorted by remaining time, permanent last | Planner | Short buffs are the ones to watch | Beyond five, the longest drop out |
| 10 | No tooltips, no mouse | Player (no click blocking), planner (no tooltips) | Controller use | |
| 11 | Extra switch "Party frame buffs and debuffs", on by default | Planner | Family rule: individual opt-outs | |

### Container per button

Each secure button gets one `CreateFrame("AuraContainer", nil, button, "CustomAuraContainerTemplate")` at load, with `SetUnit("partyN")`, a 1x1 start size, anchor point bottom left, growth right and up, and two groups: `HELPFUL|PLAYER` (sort `ExpirationOnly`, limit 5) then `HARMFUL|RAID` (limit 5, `forceNewLine`, 2 line spacing). Its unit never changes. Visibility follows the button, so unit watch and the raid driver need nothing extra.

The limits stay below the batch of 10, so every icon frame exists after load. `initializeFrame` does all setup, because addon code cannot touch the frames later: size, icon, stack count, reversed cooldown without numbers, for debuffs a `Border` dispel-type texture, and `SetMouseClickEnabled(false)` and `SetMouseMotionEnabled(false)`.

The module calls `UpdateAllAuras` on every container on `GROUP_ROSTER_UPDATE` and `PARTY_MEMBER_ENABLE`.

If the container globals are missing, no icons are created and the frames work as before.

### Deferral and the switch

The containers are not protected. Anchors are set in the existing layout step, so they change together with the frames and wait exactly as long. The switch only shows or hides the containers and applies at once.

## Risks / Trade-offs

- [`RAID` is evaluated in the engine; whether it follows learned spells, pet abilities such as Devour Magic, or totems is not visible in source] → Use the game's own meaning. EllesmereUI treats `RAID_PLAYER_DISPELLABLE` as the class-based filter, against Blizzard's source comment; if the client shows wrong debuffs, that is the one-string alternative.
- [`PLAYER` includes the player's pet, for example an Imp's Blood Pact] → Accepted; excluding by spell id would need a maintained list.
- [Auras flagged nameplate-only are left out by both filters] → Accepted, as Blizzard's frames leave them out.
- [With four members in the row, the debuff line reaches the lower edge of the player and target frames' area on the outer frames, 22 units above the buff line] → Only while removable debuffs and own buffs coincide; the row offset moves it.
- [Offsets pushed to a screen edge can put icons off screen; fitting considers only the frames] → Accepted.
- [Preset positions may differ from the player's own Edit Mode layout] → Offsets stay adjustable.
- [A client update changes the container interface] → Trace the used names in `tools/forever-source.ps1`.
- [Access rules after `initializeFrame` cannot be run outside the client] → The mock denies access to aura buttons once set up.

## Migration Plan

Deploy the updated module; one new saved key with a default. Rollback: switch the icons off, or deploy the previous version.

## Assumptions

- The pinned source matches the installed client.
- `Blizzard_AuraContainer` is loaded in Forever; its TOC has no load-on-demand or game-type limit.

## Open Questions

None block implementation. The planner decisions above await the player's confirmation.
