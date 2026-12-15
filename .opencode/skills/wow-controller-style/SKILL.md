---
name: wow-controller-style
description: Design, implement, or review controller-accessible World of Warcraft Forever addon interfaces, including window focus, contextual button prompts, gamepad navigation, and Steam Deck readability.
---

# WoW Forever controller interface style

Use this skill when designing, implementing, or reviewing a Forever addon UI for controller use. Apply the project's requirements and the player's bindings; the conventions below are the desired style, not a claim that every Blizzard screen already follows them.

## Maintaining patterns

When a new reusable controller UI design pattern emerges, propose its behavior, scope, and exceptions to the user and ask for explicit confirmation that it should become a standard. A one-off implementation choice or implicit acceptance is not confirmation. Once confirmed, update this skill and its relevant implementation reference in the same task, reconcile any conflicting guidance, and report the update. Include a Lua implementation or example with its dependencies and verification status; if a safe implementation is not yet verified, document the gap rather than inventing APIs. If confirmation is declined or not received, leave the pattern out of the skill.

## Workflow

1. Inspect affected windows, controls, input-mode detection, `ARCHITECTURE.md` and applicable ADRs. Load `wow-addon` before code changes and `wow-api-research` for uncertain APIs, bindings and client-specific behavior.
2. For each controller-focusable window, identify how it gains focus from an unfocused state, how focus moves within it, available actions, and how the player exits or returns. Account for modal dialogs, disabled actions, switching input devices, and focus restoration.
3. For window hints use [the Lua state selector](references/window-hints.lua); for tabs use [the category implementation](references/right-side-tabs.md). Verify the indicated action actually reaches the window.
4. Apply the [Steam Deck acceptance matrix](references/steam-deck-acceptance.md) to affected paths. For reviews compare supplied evidence and report gaps; for client testing use `wow-ingame-debugging`.

## DeckCentered takes precedence

[ADR 0004](../../../openspec/adr/0004-local-settings-focus.md) overrides generic focus advice, community examples and native patterns. Keep `/dc` local: observe native focus to yield input only. Never register settings with Blizzard's focus stack through `FrameShown`, `FrameHidden` or equivalent paths. Use temporary addon-owned bindings only while eligible; release them on interruption or close. A native focus-cycle glyph would promise an unavailable action. Pass `focusActionUsable = false` to the hint selector unless an actual usable focus route exists. Menu double tap opens settings; it does not refocus an open window.

Keep passive overlays out of focus navigation. Native Edit Mode owns HUD selection and saving (ADR 0003). Follow ADR 0005 for Menu timing, interruption and opt-out behavior.

## Window hints

These are this skill's prescribed conventions, inspired by native Forever windows; they are not an assertion that Blizzard applies them universally.

- In controller mode, every visible, controller-focusable window displays contextual help while focused. Use a compact, dark, bordered footer beneath the window in the native visual style, adapting placement to screen edges and available space.
- Show the actual current binding and device-appropriate glyph for the most relevant available actions, with concise labels. Update the footer as focus, context, bindings, or device changes. Provide a discoverable way to reach remaining actions if they do not fit; never imply an unavailable action is usable.
- While such a window is unfocused, replace the footer with a native-style focus hint, normally a centered circular glyph below the window. It must represent a working route to focus that window, not merely a decorative icon.
- Hide the focus hint temporarily if its action is unbound or cannot currently be used, such as when a modal blocks it; restore it when the action becomes usable. Avoid presenting a misleading active prompt. Windows that cannot receive controller focus do not need a focus hint.
- Do not force controller prompts into keyboard-and-mouse mode. Keep hints readable and on-screen without obscuring essential content, and adjust for scale, localization, and short screen height.

## Interaction and visual rules

- Place tabs in a vertical bar on the right side of a tabbed window. Keep the active tab clear, make the pages accessible by controller and mouse, and preserve space for the bar at screen edges. Follow `references/right-side-tabs.md` for the existing Lua pattern and its verification limits.
- Make every interactive element reachable and give the focused element a clear, persistent highlight distinct from selection, hover, and disabled states. Choose predictable spatial navigation and a sensible initial focus; avoid dead ends and accidental destructive actions.
- Make primary, secondary, Back/close, tabs, pages, and scrolling discoverable where applicable. Respect the game's current mappings and the player's custom bindings rather than assuming a fixed Xbox layout. Use device-appropriate glyphs and avoid color as the only cue.
- Return focus to a sensible prior location when a dialog closes or a window reopens. A modal owns navigation while active; background windows must not capture its input. Handle controller disconnects and input-mode transitions without leaving stale prompts or trapped focus.
- Prefer native visual language and existing player-selected UI presets. Keep text, focus indicators, spacing, and hit targets legible on a Steam Deck; test long localized labels and narrow layouts. Preserve practical keyboard-and-mouse access.
- Do not fabricate Forever APIs, claim native focus integration exists merely because a prompt can be drawn, or represent a community reverse-engineered mechanism as a stable public contract. Recheck client-specific behavior after updates.

## Sources and evidence

- [Blizzard's Forever gamepad overview](https://news.blizzard.com/en-us/article/24316974/explore-wow-forever-with-a-gamepad) documents Change Focus Frame, device icons, and contextual footers; it says not every screen has a footer and gamepad support is in beta.
- [Forever API index](https://wowaddons.gg/forever-api) is a starting point for verifying the current client API. Do not infer arbitrary window-focus registration from the existence of `C_GamepadUI`.
- [Community controller support skill](https://github.com/JBurlison/WoWAddonAPIAgents/blob/main/plugins/wow-addon-dev/skills/wow-controller-support/SKILL.md) discusses focus acquisition, navigation, and testing across clients; verify its applicability to Forever.
- [Community Forever gamepad HUD research](https://github.com/zyaga/wow-forever-japanese/blob/main/docs/adr/040-gamepad-hud.md) describes source-observed prompt layout and hooks. Treat those details as client-version-sensitive and check their in-game status before relying on them.
