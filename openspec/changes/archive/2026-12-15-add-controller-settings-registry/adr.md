# Architecture decision review

## Applicable ADRs reviewed

Reviewed `247e13a` and the design against the [architecture index](../../../../ARCHITECTURE.md).

- [0001](../../../adr/0001-settings-registration.md): DeckClock owns its preferences and registers directly. Both load orders pass the Lua model.
- [0002](../../../adr/0002-settings-navigation.md): the host renders shared categories and owns row navigation. The player confirmed operation with two switches.
- [0003](../../../adr/0003-native-edit-mode.md): WoW owns the layout. DeckCentered provides input and contextual hints, with no second draft.
- [0004](../../../adr/0004-local-settings-focus.md): settings yield to native focus without joining its stack. The first client retest and error capture were clean; the original cause remains unproven.

## New decisions

None needed. The four existing records cover the delivered design. ADR 0005
describes a later launcher gesture and is outside this review.
