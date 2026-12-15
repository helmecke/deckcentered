# Right-side vertical tabs

The confirmed standard for tabbed windows is a vertical tab bar on the right edge. Arrange multiple tabs top to bottom, show which page is active, and provide controller and mouse access. Account for the bar and its artwork when keeping the window on-screen; show actual controller bindings in contextual help.

## Existing Lua implementation

In [DeckCentered.lua](../../../../DeckCentered.lua), `CreateWindow` creates General and selects `LargeSideTabButtonTemplate` or the `PanelTabButtonTemplate` fallback. `SyncCategories` adds populated Display and Extensions categories via `AddCategory`, including late registrations. Group by purpose, not by provider (ADRs 0001–0002). `AddCategory` anchors each subsequent tab to its predecessor:

```lua
tab:SetPoint("TOPLEFT", tabs[index - 1].button, "BOTTOMLEFT", 0, -4)
```

The existing implementation also sets the frame level and extends the window's clamp rectangle for the tab and selected-art overhang. Its selection function updates the selected visual and shows the corresponding page. Read the actual source for the fallback, selection logic, and clamp constants rather than treating this excerpt as a complete widget.

`StepTab` accepts a single step in either direction. `SelectTab` wraps at the ends, updates selection and page visibility, refreshes rows and requests an input update. Mouse and controller paths should agree. Each entry owns its row cursor. Check selection and scrolling when returning to a page or registering a provider while open. Keep input local per ADR 0004.

## Verification limits

This is repository behavior, not a public template contract. Check template and fallback support on the target build. Use the [Steam Deck matrix](steam-deck-acceptance.md) with General alone, DeckClock's Display row and an unknown category in Extensions. Report unexercised branches separately.
