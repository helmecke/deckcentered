# Design

## Context

`DeckCentered.lua` creates the settings window lazily through `OpenWindow`.
General currently has no rows. `SettingsInput.lua` requires multiple tabs
and yields to `GamepadRadial` and native UI focus. A first Menu press may
open that radial before the addon observes the button. Treating every
visible radial as a blocker would reject the very gesture we want.

## Goals / Non-Goals

**Goals:** Reuse the existing window, preserve native single-press timing,
and keep the preference reachable with only DeckCentered installed.

**Non-Goals:** A general gesture framework, a replacement radial, global
focus management, or coordination with DeckKit.

## Decisions

1. **Observe instead of intercepting Menu.** Follow [ADR 0005](../../adr/0005-menu-double-tap.md).
   Verify the Forever input observation mechanism and Menu mapping before
   use. DeckKit's installed `Menu.lua` uses `IsKeyDown("PADFORWARD")` and
   350 ms; this is a timing reference, not evidence that a specific physical
   key always represents the player's Menu action. Do not bind over Menu or
   delay its first press to disambiguate a double tap.
2. **Recognize a bounded sequence.** Track the last eligible gameplay state
   before the first down edge, its timestamp, a release and a second down
   edge. Ignore held repeats. Consume the pair once if the elapsed time is
   at most 350 ms. Clear pending state on timeout, opt-out, window opening,
   device changes or interruption. Require a release before rearming.
3. **Separate the handoff from navigation.** Distinguish the radial that
   appeared with this first press from an already focused menu. On the next
   frame after a valid pair, recheck the gesture generation, availability
   and native focus. Call `OpenWindow` once only after the native transition
   has safely finished. Never force-hide a protected frame or change the
   focus stack ([ADR 0004](../../adr/0004-local-settings-focus.md)). If the
   client cannot distinguish the transition or retains focus, abort without
   retry. A failed normal handoff blocks acceptance; `/dc` stays usable.
4. **Use a built-in General row.** Initialize the preference after saved
   variables load; only an explicit `false` disables it. Reuse the host's
   toggle rendering and activation for General rather than exposing a new
   provider category ([ADR 0001](../../adr/0001-settings-registration.md),
   [ADR 0002](../../adr/0002-settings-navigation.md)). Determine active
   controls from available actions. Refresh temporary bindings and hints
   together when late registration adds another tab. Keep the gesture
   observer independent of window creation and of the toggle's own controls.

## Forever 16001 observation check

The [Forever UI source](https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns)
(1.60.1, 71427) defines `OPENRADIAL` in `Blizzard_Gamepad/Bindings.xml`.
`Core.lua` activates `Enum.BindingContext.GamepadModeInGameCore`.
Use `GetBindingKey("OPENRADIAL", nil, context)` as in
`Blizzard_Settings_Shared/Blizzard_Keybindings.lua`, not a fixed `PADFORWARD`.
`Utility/Bindings/HoldBindings.lua` polls bound keys with `IsKeyDown` and
`OpenRadial` toggles `GamepadRadial` outside cinematics. The Forever API
index (70959) confirms `IsKeyDown`, `GetTime` and
`C_KeyBindings.IsBindingContextActive`; `GetBindingKey` is source-verified.

Require a prior clear gameplay sample with Menu released. Correlate a
mapped down edge with `Gamepad.ShowMainMenu`, then a release and second
down with `Gamepad.HideMainMenu` (`UI/Radials/GamepadRadial.lua`).
Sample at the callbacks as well as on update. An already visible radial,
missing mapping, missed edge or unmatched transition cannot qualify.
OnHide can restore native focus **after** the hide event; recheck
`GamepadRadial:IsShown()` and `FrameControlsManager.isUIFocused` next
frame. Discard uncertainty without hiding anything or retrying; use `/dc`
or the AddOns launcher. Event timing still requires client verification.

## Risks / Trade-offs

- **Event order and missed taps** → Verify first-press state, release edges
  and radial transitions on the actual client, including at low frame rates.
  Drop ambiguous pairs rather than opening over another UI.
- **Protected interaction errors** → Check targeting and looting after closing
  the window, then inspect a fresh error capture. Lua tests alone cannot
  prove that the transition is safe.
- **Two addons handle Menu** → Document DeckKit's opt-out. Never inspect or
  write its preferences to arbitrate ownership.

## Migration Plan

Existing accounts get the default without resetting other `DeckCenteredDB`
keys. Test with and without DeckClock. The player can disable the listener
under General and use `/dc` to restore it. Rolling back to the previous
addon version leaves the additional preference unused.
