# Design

## Context

See proposal.md for motivation. In the Forever 71619 source (`wow-ui-source` 2b3f093, `Blizzard_GameTooltip/Mainline/GameTooltip.lua:978–1022`), `SetWorldCursor` ends an inspection in this order:

1. `SetOwner`, through `GameTooltip_SetDefaultAnchor` for the default anchor.
2. Read the previous info. With new data it calls `ProcessInfo` and stops here.
3. Without data, and with previous world info: `ClearHandlerInfo` then `FadeOut` for the default anchor, or `Hide` for the cursor and nameplate anchors.

`WorldTooltip.lua` hooks `SetOwner`, `ClearHandlerInfo`, `OnTooltipCleared` and `OnHide` with one `Clear`, which hides the card and stops the suppression animation. Both therefore end at step 1, before the native fade begins. `FadeOut` is not hooked.

`FadeOut` is implemented in the game engine. The UI source shows neither its duration nor how it changes alpha. `UnitFrame_OnLeave` calls it too, so the call alone does not identify a world tooltip.

## Goals / Non-Goals

**Goals**

- Give the card and the native suppression separate ends.
- Leave the handling of UI tooltips and the native fallback as it is.

**Non-Goals**

- A fade-in, a setting for the fade, or a match to the native fade's exact length.
- Changes to the native tooltip's base alpha, scripts or fade.

## Decisions

### Decision record

| Who | Decision | Reason and conditions |
| --- | --- | --- |
| User | Reported that the card does not fade and the game's tooltip shows for the fade time. | Sets the outcome: a fading card and no native tooltip during it. |
| User | Asked for the recommended approach to be captured as `fade-world-tooltip-card`. | Follows the explored proposal below. Covers planning artifacts only, not implementation. |
| User | Approved the implementation, in the current checkout instead of a worktree. | Extends the planning-only approval above. Deploying and pushing were not included. |
| User | Asked to sync the spec and archive the change. | The recommended in-game look at the engine's fade had not been reported at that point. |

### Hook `FadeOut` and remember the dismissed card for one frame

`SetOwner` clears the state before `FadeOut` runs. When clearing ends an inspection whose card was presented, keep a record of it with `GetTime()`. A later clear in the same dismissal does not overwrite the record. `ProcessInfo` and `OnHide` drop it.

The `FadeOut` hook acts only if the record is from the current frame and the tooltip has no primary info. It then starts suppression again and fades the card. The steps run in one call without a frame drawn between them, so the brief release is not visible. The frame check keeps a unit frame's later `FadeOut` from reviving an old card.

Alternative: skip clearing in the `SetOwner` hook. Rejected, because that hook is what releases the shared tooltip to UI elements.

### Separate the two ends

Suppression ends when the native tooltip hides or is reused. The card ends when its own fade finishes. `OnHide` during the card's fade releases suppression and leaves the card to finish. `SetOwner`, `ProcessInfo` and a settings refresh stop both at once. `OnTooltipCleared` and `ClearHandlerInfo` do too, except while the card is fading and the tooltip is not shown: that clear belongs to the hide. A `Hide` without a preceding `FadeOut` still removes the card immediately.

Revised after implementation: the first version let `OnTooltipCleared` and `ClearHandlerInfo` always stop both. An independent review of the diff found that `GameTooltip_OnHide` calls `self:ClearHandlerInfo()` (`GameTooltip.lua:421`) before the addon's `OnHide` hook runs, so a native fade that ended first cut off the card's fade. The mock's `Hide` lacked that call, so the test passed wrongly. The client may also fire `OnTooltipCleared` on a hidden tooltip; the same guard covers it.

### Give the card its own fade

Use an alpha animation group on the addon's panel, from 1 to 0 over about 0.3 seconds, that hides the panel when finished. Stopping it returns the panel to full opacity for the next inspection. If the animation does not start, hide the panel.

Alternatives: copying the native alpha each frame was rejected because the suppression animates that same alpha, so the value may be unreliable, and it needs a per-frame update. Suppressing the native fade alone was rejected because the card would still vanish abruptly.

### Fail towards the current behavior

If the tooltip has no `FadeOut`, skip the hook. If suppression cannot start again, hide the card and leave the native fade visible, so that two tooltips never compete.

## Risks / Trade-offs

- [The engine's fade may override the suppression animation] → The source cannot settle this. Recommend an in-game look after implementation. The worst case is today's native fade beside a fading card.
- [The native tooltip might stay shown after `FadeOut`] → Suppression ends on any reuse as well as on hide, so a later tooltip is never invisible.
- [The mock could again differ from the game] → Model the dismissal order from the source and trace the names it relies on in `tools/forever-source.ps1`.

## Open Questions

- The fade length of about 0.3 seconds is a tuning value and can change without affecting the approach.
