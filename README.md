# DeckCentered

DeckCentered adds a small native-style settings window to World of Warcraft Forever.

## What it does

- Opens one centered DeckCentered window from `/dc` or the AddOns settings page.
- Starts closed with a General side tab and “No settings available yet.”
- Keeps the General tab selected; it does not capture gamepad input while there is only one tab.
- Does not change Blizzard's Gamepad UI state, bindings, or other settings. Multi-tab gamepad navigation is deferred until a selective, exclusive-focus input route is verified.

## How to use the addon

1. Install the folder as `.../_forever_/Interface/AddOns/DeckCentered/` and enable it in the AddOns list.
2. Type `/dc` or select **Open DeckCentered** under **Settings > AddOns > DeckCentered**.
3. Use the General tab on the right-side rail. Close with Blizzard's X or Escape.

## Questions

DeckCentered has no settings to configure yet. Multi-tab controller navigation is not active yet. Its manifest targets Forever interface `16001`.
