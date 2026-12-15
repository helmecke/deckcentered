# Design

## Context

This is the design shipped in `247e13a` for Forever 16001 and Lua 5.1.
The host and example load as separate addons. The client can restrict gamepad
operations even when a standalone Lua run succeeds.

## Goals / Non-Goals

**Goals:** Keep the host independent of provider identity, allow late
registration and share one navigation path across providers.

**Non-Goals:** A general plugin lifecycle, arbitrary widgets, custom HUD
storage and a controller gesture for launching `/dc`.

## Decisions

- [ADR 0001](../../../adr/0001-settings-registration.md): `SettingsRegistry.lua`
  validates a complete contribution before committing any rows. Protected
  getter and setter calls isolate callback failures. DeckClock initializes
  its own saved variables on `ADDON_LOADED` and retries registration if the
  host loads later. This avoids a fixed provider catalog and duplicate state.
- [ADR 0002](../../../adr/0002-settings-navigation.md): `DeckCentered.lua`
  groups rows by purpose rather than provider. It reuses five visible buttons
  per category, retains a cursor per tab and reads values on refresh. The
  footer identifies the provider without requiring a tab per addon.
- [ADR 0003](../../../adr/0003-native-edit-mode.md): `EditMode.lua` derives the
  legend from available overrides, measures it at the editor's scale and
  scores placement against chat and the settings dialog. A second preview
  could not apply its drafts, so the native editor owns the layout.
- [ADR 0004](../../../adr/0004-local-settings-focus.md): `SettingsInput.lua`
  observes native focus instead of registering the window with Blizzard's
  manager. It checks effective override ownership and releases input on
  interruption. A secure state driver clears bindings when combat begins.

## Risks / Trade-offs

- The settings window cannot participate in native focus cycling. The
  original forbidden interaction had no stack trace. A clean retest supports
  local focus, but does not establish causality or rule out future taint.
- External preference changes become visible on refresh or reopening. Version
  1 has no live subscription mechanism. Providers must return booleans.
- Geometry and device glyphs depend on the client. Lua tests cover simulated
  layouts and input; check actual screen placement and input after client updates.
