# Keep settings focus local

Forever attributed three forbidden `SetPreferredGamepadInteractTarget` calls
to DeckCentered. There was no stack trace or direct call in the addon. The
previous settings window entered Blizzard's shared navigation state through
`FrameShown` and `FrameHidden`, a suspected taint path.

Keep `/dc` out of the native focus stack. Observe native focus only to yield
input, and use temporary, addon-owned bindings while the window is eligible.
This trades native frame cycling for isolation. Verify by closing `/dc`,
changing interaction targets and looting, then checking the error witness
after a reload. A passing Lua simulation cannot establish taint safety.

## In-game verification

On 2026-12-15 the player reported no recurrence with local focus. The latest
`wowaddons errors DeckCentered --json` capture also contained no errors.
This supports the change but does not prove the original taint path.
