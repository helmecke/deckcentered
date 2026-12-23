# Design

## Context

See proposal.md - Why. The settings window and the wheel share the mechanics of
temporary bindings but differ in policy. The Menu gesture and the native wheel
shortcut must keep observing while the native radial is shown.

## Goals / Non-Goals

**Goals:** one owner factory; one home for blocking rules.

**Non-Goals:** no event bus or surface framework; no change to when input is
taken or released; no in-game test tasks.

## Decisions

Decided by the lead (assignment): refactor only, spec deltas only if required,
one small module for bindings, one home for eligibility, rules differ by
consumer. Decided by the author:

- `BindingOwner.lua`: `ns.NewBindingOwner(prefix, controls)` owns the secure
  frame, the click buttons, the override check and release. The caller says
  which controls it wants and whether held keys must be released first. A
  foreign override releases everything and returns false. The wheel keeps the
  launcher-key exclusion and cancels; settings keep their failed latch.
  Alternative: passing policy callbacks into the module; rejected as larger.
- `InputState.lua`: blocking predicates per consumer, plus a three-entry
  surface table (window, wheel, gesture) registered by their owners.
  Alternative: one `Blocked(consumer)` switch; rejected because the rules share
  little beyond the native checks.

## Risks / Trade-offs

- [Lua mocks cannot show secure behaviour] → keep the same frame template,
  state driver and call order.

Recorded after implementation (author):

- When the settings window's wanted set only grows (a second row or tab), the
  missing controls are now added without first clearing the others. A shrinking
  set still releases and rebinds. The resulting bindings are the same as before.
- The settings window's menu tracking moved into `InputState.lua` as
  `WatchSettingsBlockers`.
