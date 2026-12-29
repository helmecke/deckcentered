# Right-side vertical tabs

The confirmed standard for tabbed windows is a vertical tab bar on the right edge. Arrange multiple tabs top to bottom, show which page is active, and provide controller and mouse access. Account for the bar and its artwork when keeping the window on-screen; show actual controller bindings in contextual help.

## Lua pattern

DeckCentered has no tabbed window anymore: its settings are pages in Blizzard's panel. The last implementation is `DeckCentered/SettingsWindow.lua` at commit `1ae3d43`. It used the native `LargeSideTabButtonTemplate` for every tab, with no fallback template, grouped rows by purpose and shrank the tabs to the window height by scaling each one, so anchor offsets are divided by that scale. It anchored the first tab to the window and each later tab to its predecessor:

```lua
if i == 1 then
    tab:SetPoint("TOPLEFT", window, "TOPRIGHT", 0, -top / scale)
else
    tab:SetPoint("TOPLEFT", tabs[i - 1].button, "BOTTOMLEFT", 0, -gap / scale)
end
```

The window also raised each tab's frame level above its border and extended its clamp rectangle for the tab and selected-art overhang. Read that source for the sizes and clamp constants rather than treating this excerpt as a complete widget.

Tab selection wrapped at the ends and updated the selected art, page visibility and rows. A mouse press selected the tab, and the shoulder buttons selected its neighbor through the same function, so both paths agreed. Each page owned its row cursor. Check selection and scrolling when returning to a page or adding one while open. Keep input local.

## Verification limits

This is past repository behavior, not a public template contract. Check template support on the target build. Use the [Steam Deck matrix](steam-deck-acceptance.md) and report unexercised branches separately.
