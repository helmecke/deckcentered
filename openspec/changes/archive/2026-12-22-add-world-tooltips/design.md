# Design

## Context

Forever 1.60.1 (71542, Interface 16001) documents `WORLD_CURSOR_TOOLTIP_UPDATE` and `C_TooltipInfo.GetWorldCursor()`. In [the matching Blizzard UI source](https://github.com/Gethe/wow-ui-source/blob/d3c9f5a2632e742b0314bd01ac547abf30d4b8f5/Interface/AddOns/Blizzard_GameTooltip/Mainline/GameTooltip.lua#L978), `GameTooltip:SetWorldCursor` processes that data and fades or hides the tooltip when inspection ends. It uses `UIParent` as an owner for some world paths; other Blizzard UI tooltips can also use that owner.

The installed ImprovedForever Immersion tooltip reads text and color from the native tooltip and renders a separate card. Its tooltip content is independent of its quest cards, though its renderer docks the cards together. DeckCentered already accepts optional settings providers, and DeckClock applies screen placement without the host.

## Goals / Non-Goals

**Goals**

- Follow the native inspection lifecycle while drawing a passive, readable card owned by the new addon.
- Make the most of reusable code without requiring ImprovedForever, Spoken, or DeckCentered at runtime.
- Preserve native presentation whenever the addon cannot render a usable replacement.

**Non-Goals**

- New targeting, bindings, gamepad focus, quest presentation, or changes to the chosen Classic or Enhanced preset.
- Support for two replacements competing for the native world tooltip, or changes to DeckCentered's provider contract.

## Decisions

### Confirmed scope and revisions

| Who | Decision | Reason and conditions |
| --- | --- | --- |
| User | Show the tooltip only while inspecting a unit or object. | Keep the native transient behavior. A selected target alone does not keep a card open. |
| User | Cover world units and world objects. | Match the reference's world coverage while leaving unit-frame and other ordinary UI tooltips native. |
| User | Make the addon standalone with optional `/dc` placement controls. | Use DeckCentered's existing controller-friendly anchor, inset, and reset controls. Saved placement remains effective without the host; standalone placement controls in the native AddOns settings were not selected. |
| User | Scope the first version to the new tooltip on its own. Initially use ImprovedForever only as inspiration and never as a dependency. | Keep the addon DeckCentered-focused. Supporting both tooltip replacements together or coordinating Immersion's settings is outside scope. |
| User | Confirm the design and reuse as much existing code as possible from DeckCentered and ImprovedForever. | Supersedes the inspiration-only restriction. Reuse compatible, licensed code with attribution; the no-dependency and coexistence boundaries still apply. |
| User | Commit the pending configuration deletions before creating the proposal worktree. | The worktree starts from committed local `master` because the repository has no remote. |

### Follow the world-tooltip path, not the owner or target

Use the native world-tooltip update and resulting tooltip state to identify the current inspection. Tie replacement state to that presentation so that a hide, reuse for a UI tooltip, or rebuild with unusable data clears the card and releases native suppression. An owner match alone, the selected target, and raw `mouseover` events each miss part of the world-tooltip lifecycle or can identify an unrelated tooltip. Verify the observer and any refresh hooks against Forever 71542 before using them; Blizzard's `TooltipDataProcessor.AddTooltipPostCall` is present in matching FrameXML even though the API index does not list it. Prefer bounded processing on tooltip lifecycle changes over copying the upstream per-frame tooltip scan.

### Reuse the standalone parts of the card

Start with `ImprovedForever_Immersion` 0.16.1 `Card.lua` (tile integration, level badge, rows and layout), `HeaderSlot.lua:Tile` (diamond art), and `Tooltip.lua` (portrait, level, and text/color extraction). Keep reusable code with minimal changes where it fits. Replace sidebar docking and the external Spoken subtitle texture with screen placement and a subdued local backdrop. Exclude buff behavior, key glyphs, header management, and transitions that can leave old content on screen. Preserve readable native text and meaningful styling; avoid relying on an English level prefix when deduplicating the level text. Omit an unavailable portrait or level without inferring one from the selected target.

For native suppression, evaluate the addon-owned alpha animation in ImprovedForever core 0.21.6 `Focus.lua:62–105`. Both installed modules carry markg's MIT notice. Borrow compatible suppression code if the client path supports targeting the native tooltip without modifying its base alpha or protected state. If suppression cannot be established safely, leave the native tooltip visible and the replacement hidden. Do not copy the upstream fallback that creates its animation group on the native region without separately verifying it. Package the full MIT notice and record the source and destination of reused blocks. Use Blizzard assets or addon-owned substitutes for any art whose redistribution rights are unclear.

### Reuse settings and placement without a host dependency

Ship `addons/DeckTooltip/` as a separate installable package. Follow DeckClock's optional TOC dependency, account-wide storage, one-time registration, delayed host initialization handling, and placement capability check. Reuse the private `ScreenPlacement.lua` helper in the package and include the copy in the existing parity check. Measure and fit the card with its actual decoration bounds so the helper can reduce the effective inset or size without rewriting preferences.

Use `TOP` with an inward inset sized for the default top HUD. Add an enable switch in the game's AddOns settings and under Display in `/dc`; both edit the same saved value. Keep anchor, inset, and reset controls in `/dc` only. Disable releases native suppression immediately. The card never takes focus or assigns bindings.

## Risks / Trade-offs

- **A native UI tooltip replaces the world tooltip in the same frame.** Release suppression on repurpose as well as hide; an earlier world event or a shared owner is insufficient evidence.
- **Secret values, world-loot prompts, or insufficient room make the card incomplete.** Preserve native presentation when essential content cannot be read, represented, or fitted legibly. Guard restriction checks before formatting or comparing values.
- **Native suppression can affect restricted tooltip processing.** Observe the native pipeline without replacing its scripts or mutating tooltip data, and keep suppression local, reversible, and conditional on a ready replacement.
- **Long localized content can change the card's dimensions substantially.** Wrap and fit based on the displayed text and art bounds; use the native fallback if fitting would hide essential details.

## Migration Plan

The package starts from new account-wide defaults and imports no settings from other addons. Disabling the feature restores the native tooltip; disabling the DeckCentered host retains the tooltip addon's settings.

## Open Questions

- The exact default inset and card dimensions are tuning values. Keep the approved top-center position and verify fitting across representative display sizes.
- The source and API establish a world-tooltip path, but do not by themselves establish controller event timing or the live client's suppression behavior. Keep the native fallback when either prerequisite is absent.
