# DeckCentered architecture

## Status and goal

DeckCentered is a controller-first extension of the native
World of Warcraft Forever interface. It should work well on a Steam Deck while
remaining usable with a mouse and keyboard.

The goal is a modular addon with a consistent settings interface. Separate addons
can explicitly register their own settings with DeckCentered without giving up
control of their functionality or data.

## Accepted decisions

Use this index before implementation. The records explain why; the README
describes what players can use and what still needs in-game verification.

- [0001: Direct, optional settings registration](openspec/adr/0001-settings-registration.md) — extension contracts, loading, storage and failures.
- [0002: Organize settings by purpose](openspec/adr/0002-settings-navigation.md) — categories, rendering, focus and input ownership.
- [0003: Use native Edit Mode for the HUD](openspec/adr/0003-native-edit-mode.md) — layout ownership and controller support.
- [0004: Keep settings focus local](openspec/adr/0004-local-settings-focus.md) — gamepad input and protected interaction state.
- [0005: Open settings with a Menu double tap](openspec/adr/0005-menu-double-tap.md) — implemented and tested in Forever.
- [0006: Anchor independent addon elements to the screen](openspec/adr/0006-screen-placement.md) — scope, units, fitting and provider-owned preferences.

## Core and modules

The core provides shared capabilities as actual modules need them: registration,
settings presentation, controller focus and navigation, and common UI controls.
It does not depend on specific feature modules.

Feature modules own their behavior and can be individually enabled or disabled
where practical. They use sensible defaults, respect the player's Classic or
Enhanced preset, and build on native behavior where possible. Dependencies
between modules must be explicit; unrelated modules should remain independent.
Disabling a module should undo its changes where the game permits it. If a
change requires a reload or cannot be safely undone, the UI should say so.

Internal modules and external extensions should use the same public mechanisms
where practical. The core may still have private implementation details.
Develop common infrastructure from real needs rather than building a general
framework before its first consumers exist.

## Extension interface

The first public prototype is `DeckCentered:RegisterSettings(spec)`.
See [DeckClock](examples/DeckClock/DeckClock.lua) for the independent consumer.
Module lifecycle, window and action registration remain future options,
not public contracts.

Two integration cases should be possible:

- **DeckCentered extension:** depends on DeckCentered and can use its shared
  module lifecycle and other public capabilities.
- **Independent addon:** remains usable without DeckCentered and optionally
  registers settings with it. The addon owns its behavior and data; integration
  must not be required for its normal operation.

Registration is opt-in. DeckCentered does not discover, modify, or coordinate
other addons without their explicit participation. Optional integrations must
account for load order and late-loaded addons as specified in ADR 0001.

Extensions should be isolated from one another where practical. In particular,
an error in an extension's settings callbacks should not make unrelated
settings inaccessible. WoW runtime restrictions may limit isolation.

## Shared settings UI

Modules and participating addons should describe ordinary settings
declaratively. The shared UI renders the controls and handles layout, scrolling,
focus, controller navigation, contextual prompts, and mouse and keyboard
interaction. It should remain readable on a small screen.

The initial set of controls should follow real needs, for example headings,
toggles, and sliders. Each setting needs a label, a value, and a way to update
it; descriptions, ranges, and defaults apply where appropriate.

DeckCentered-owned modules can use shared account-wide storage and defaults.
Independent addons can retain their own storage and provide getter and setter
callbacks instead. Reset behavior and the ownership of defaults must be
explicit for each setting. A participating addon should not have to migrate
its data into DeckCentered to appear in the settings UI.

The host supports toggles and provider-declared screen placement. Custom
controls and additional field types need concrete use cases before they
become part of the interface.

## Packaging and implementation

DeckCentered remains usable as a standalone addon. Larger features may later
be packaged as separately installable extensions when that improves choice or
maintenance; separate packages are not required for every module.

Implement incrementally:

1. Identify a concrete feature and its settings and controller requirements.
2. Introduce the smallest shared mechanism that serves it.
3. Add a second real consumer, including an external extension when practical,
   and refine the registration seam from both use cases.
4. Document and test the public interface before treating it as stable.

Reference addons can inform the design, but copying code requires checking the
relevant license and preserving any required attribution.
