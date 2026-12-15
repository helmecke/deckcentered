# Architecture decision review

## Applicable ADRs reviewed

Reviewed the [design](design.md) against the [architecture index](../../../ARCHITECTURE.md).

- [0001](../../adr/0001-settings-registration.md): the host owns its own switch. External registration and provider storage stay unchanged.
- [0002](../../adr/0002-settings-navigation.md): General becomes actionable without an extension. The initial prototype excluded controller launch only from its first test; the current change extends that scope.
- [0003](../../adr/0003-native-edit-mode.md): an active native editor blocks the gesture.
- [0004](../../adr/0004-local-settings-focus.md): the handoff must yield to native focus. An unsafe handoff cancels the gesture; it does not justify rejoining the native focus stack.
- [0005](../../adr/0005-menu-double-tap.md): the gesture opens rather than toggles, preserves single presses and provides an account-wide opt-out.

## New decisions

None needed. ADR 0005 already records the interaction. The 350 ms interval
is a testable timing choice based on the reference behavior. If client tests
show that reliable opening requires changing focus ownership, stop and
revisit ADR 0004 before changing the design.
