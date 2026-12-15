# Open settings with a Menu double tap

Accepted and implemented. Players should reach the existing `/dc` window
without typing. Preserve the immediate native response to a single press,
even if the game menu briefly appears before the second press.

Only accept a gesture begun in normal gameplay. Do not interrupt combat,
dialogs, Edit Mode or an already focused game menu. Never queue a deferred
opening after an interruption. If DeckCentered is open, do nothing: this
gesture opens rather than toggles the window.

Enable the gesture by default with an account-wide opt-out under General.
Keep `/dc` available. Players using DeckKit can disable its equivalent under
`/deckkit` → Controls → Menu. Never modify another addon's preferences.

## In-game verification

On 2026-12-15 the player confirmed the native Menu transition, interruption
handling, selection preservation, account-wide opt-out and both fallback
launchers. Switching interaction targets and looting worked after closing
settings. The fresh post-reload capture showed no DeckCentered errors (ADR 0004).
