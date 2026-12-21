# Developing DeckCentered

## Settings providers (v1)

An independent addon can register settings without a core edit. The provider
owns defaults, account-wide storage and behavior. DeckCentered owns layout,
source labels, focus and input. Version 1 is experimental (ADRs
[0001](openspec/adr/0001-settings-registration.md) and
[0002](openspec/adr/0002-settings-navigation.md)).

Follow [DeckClock's TOC](examples/DeckClock/DeckClock.toc) and
[loader](examples/DeckClock/DeckClock.lua):

1. Declare `## OptionalDeps: DeckCentered` and your own `## SavedVariables`.
   Initialize preferences on your addon's `ADDON_LOADED`. Keep the addon
   functional when DeckCentered or its registration method is absent.
2. Once initialized, call `DeckCentered:RegisterSettings(spec)` if available.
   Also handle DeckCentered loading later: DeckClock defers the attempt with
   `C_Timer.After(0, RegisterSettings)` after DeckCentered's `ADDON_LOADED`.
   Stop retrying after success.
3. Pass `version = 1`, a unique provider `id`, a nonblank display `name` and
   `settings`, a nonempty dense array starting at 1. Each row needs a unique
   `id` within the provider, `type` (`"toggle"` or `"placement"`), nonblank `label` and `category`,
   and functions `get()` and `set(value)`. Both kinds of ID must match
   `^[%w_%-]+$` (letters, digits, underscore or hyphen).

`"display"` selects Display; every other valid category goes to Extensions.
The [registry](SettingsRegistry.lua) returns `true` on success, including
late registrations while the window is open. Invalid or duplicate submissions
return `false, reason` without adding any rows.

For toggles, `get()` must return a boolean. On activation the host calls `set` with the
inverse value, then reads back the provider's value. Apply and save the change
in `set`; its return value is ignored. A thrown callback error or nonboolean
read marks that row as erroneous. Reopening the category reads external
changes, such as `/deckclock`, from the same storage.

### Screen placement

A `type = "placement"` item describes one independently placed element.
Only include this item when `DeckCentered.supportsPlacement == true`.
Earlier v1 hosts accept toggles and reject any contribution containing a
placement item, so register your toggles with those hosts.
Provide `defaults = { anchor = "TOP", x = 0, y = 8 }` (substitute your defaults)
and `editable = { anchor = true, x = true, y = true }` with at least one editable
field. Anchors use the nine WoW `FramePoint` names, such as `TOPRIGHT` and
`CENTER`. Distances must be finite and nonnegative. They are in UIParent units,
which the settings display calls `px`.

`get()` reads the provider's override table (`anchor`, `x`, `y`), or `nil`
for defaults. On activation the host reads and updates the setting through
`set(overrides)`; on reset it calls `set(nil)`. Apply and save the value
account-wide. The anchor row cycles all nine anchors and restores both
provider-default distances on each change. Inset rows cycle 0, 8, 16, 24, 32,
48, 64, 96, 128, 192 and 256 px and show **Centered** without applying changes
on centered axes. Keep your getter and setter usable regardless of whether
the element is currently visible.

The private [placement helper](ScreenPlacement.lua) resolves preferences
and applies one same-point anchor to an addon-owned, unrestricted frame.
Supply `width` and `height` as local dimensions, or measure content and supply
the measured dimensions with optional `minWidth`, `minHeight`, `maxWidth` and
`maxHeight`. The minimum defaults to the requested size (after caps), so
content owners should supply smaller minimums to allow shrinking before
inset reduction. Optional local `left`, `right`, `top` and `bottom` outsets
reserve room for attached elements. Keep native HUD placement in Edit Mode.

The helper returns the fitted dimensions, leaving content overflow and
layout refresh timing with the caller. Reapply on content, frame scale, and
screen size changes as appropriate. DeckClock includes a matching private
copy so it can also apply placement standalone. Keep both copies in sync;
the checkout regression test checks parity.

## Verify the Forever build

Use the installed client for the target version and runtime behavior. Interface
`16001` alone does not identify a build. For public API contracts, read the
WowAddons MCP `addon_guide` once, find candidates with `forever_api_search`
and check uncertain names with `forever_api`. Record the index build separately.
For bindings, load order and UI internals, trace the matching Forever source.
Blizzard implementation details do not establish public API support. Community
examples and other clients are leads only. Flag conflicts for client testing.

From the repository root in PowerShell, clone the source once if missing:

```powershell
ghq get https://github.com/Gethe/wow-ui-source
```

After a client update, refresh the Forever ref while leaving the checkout on
`live`. The helper reads the installed executable and requires a unique exact
version/build match on `origin/forever`:

```powershell
$src = ghq list -p -e github.com/Gethe/wow-ui-source
if (!$src) { throw 'Missing Gethe/wow-ui-source clone' }
git -C $src fetch origin refs/heads/forever:refs/remotes/origin/forever
powershell -NoProfile -File tools/forever-source.ps1
```

Use `-WowExe` for another installation or `-Version` to replay a four-part
version without checking the installation. `-Since` takes a previous full SHA
to list changes in watched areas. Inspect files only at the matching full SHA:
`git -C $src show "${rev}:Interface/AddOns/Blizzard_Gamepad/Bindings.xml"`
after assigning that SHA to `$rev`. If no match exists, report the gap rather
than using `live` or the branch tip. The helper checks text anchors, not input
delivery or protected behavior.

Example on 2026-12-15: installed `1.60.1 (71427)` matched
`28a0b3411eda620d36866662e04400b8d27cdd2f`; the MCP index reported `70959`.
Resolve both builds anew after updates. No additional MCP server or language
server is required; `wowlua-ls` is optional editor support.

## Check the checkout

From the repository root with Windows PowerShell 5.1+, Lua 5.1 (`lua` and
`luac` on PATH) and the WowAddons CLI for full coverage:

```powershell
powershell -NoProfile -File tools/check.ps1
```

The script runs `luac -p`, each `tests/*.lua` in a separate process and
`tests/settings_sync.lua cold`. It checks both manifests and copies their
listed files into separate temporary addon folders. It runs
`wowaddons check --json` against the configured AddOns directory and again with `WOWADDONS_DIR`
pointing to the isolated packages, then `wowaddons try DeckCentered --json`
and `wowaddons try DeckClock --json` there. Report both scopes. Treat findings
for unrelated installed addons as warnings. Report DeckCentered or DeckClock
findings and unexpected process failures separately, even if the isolated run
passes. Exit `0` means checkout success, `1`
a failed check and `2` incomplete coverage. This does not deploy to the game.

## Verify in game

1. One deployment owner copies the integrated TOC, all referenced files and
   assets to `<Forever>/_forever_/Interface/AddOns/DeckCentered/` after each
   relevant change. Create the folder if needed. For settings or registration,
   install `examples/DeckClock` alongside it as `DeckClock`. Verify the files
   before asking the player to restart for new folders or `/reload` for edits.
2. Follow the [clock test](README.md#try-the-optional-clock) for providers.
   Check both load orders and each addon alone; mark any simulation-only case.
   For controller changes use the [Steam Deck checks](.opencode/skills/wow-controller-style/references/steam-deck-acceptance.md).
   Close `/dc`, change interaction targets and loot before the saving reload
   ([ADR 0004](openspec/adr/0004-local-settings-focus.md)).
3. After reproducing, ask the player to `/reload` again to save the session.
   Run `wowaddons errors DeckCentered --json` and, if involved,
   `wowaddons errors DeckClock --json`. Compare `saved_seconds_ago` with the
   reload time and prior capture. Report missing or stale evidence as
   inconclusive. Record player observations separately: an empty capture
   cannot establish correct input or taint safety.
