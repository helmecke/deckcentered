# Right-side vertical tabs

The confirmed standard for tabbed windows is a vertical tab bar on the right edge. Arrange multiple tabs top to bottom, show which page is active, and provide controller and mouse access. Account for the bar and its artwork when keeping the window on-screen; show actual controller bindings in contextual help.

## Existing Lua implementation

In [SettingsWindow.lua](../../../../DeckCentered/SettingsWindow.lua), `Create` adds the General tab and `SyncCategories` adds populated Display and Extensions categories via `AddCategory`, including late registrations. Every tab uses the native `LargeSideTabButtonTemplate`; there is no fallback template. Group rows by purpose. `FitTabs` shrinks the tabs to the window height by scaling each one, so anchor offsets are divided by that scale. It anchors the first tab to the window and each later tab to its predecessor:

```lua
if i == 1 then
    tab:SetPoint("TOPLEFT", window, "TOPRIGHT", 0, -top / scale)
else
    tab:SetPoint("TOPLEFT", tabs[i - 1].button, "BOTTOMLEFT", 0, -gap / scale)
end
```

`AddCategory` sets the frame level, and `Create` extends the window's clamp rectangle by `TAB_OUTSET` for the tab and selected-art overhang. Read the actual source for the sizes and clamp constants rather than treating this excerpt as a complete widget.

`SelectTab` wraps at the ends, updates the selected art and page visibility, refreshes rows and requests an input update. A mouse press calls it with the tab's index. [SettingsInput.lua](../../../../DeckCentered/SettingsInput.lua) calls `view.step(-1)` or `view.step(1)` for the shoulder buttons, which calls `SelectTab` with the neighboring index, so both paths agree. Each entry owns its row cursor. Check selection and scrolling when returning to a page or registering a provider while open. Keep input local.

## Verification limits

This is repository behavior, not a public template contract. Check template support on the target build. Use the [Steam Deck matrix](steam-deck-acceptance.md) with General alone, DeckClock's Display row and an unknown category in Extensions. Report unexercised branches separately.
