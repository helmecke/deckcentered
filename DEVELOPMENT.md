# Developing DeckCentered

## Settings providers (v1)

An independent addon can register settings without a core edit. Our own
modules use the same contract but require DeckCentered, so they declare
`## Dependencies: DeckCentered` and register without the fallbacks below. The provider
owns defaults, account-wide storage and behavior. DeckCentered shows each
provider on its own subpage of the game's Settings panel, which owns layout,
input and search. Version 1 is experimental.

Follow [DeckClock's TOC](examples/DeckClock/DeckClock.toc) and
[loader](examples/DeckClock/DeckClock.lua):

1. Declare `## OptionalDeps: DeckCentered` and your own `## SavedVariables`.
   Initialize preferences on your addon's `ADDON_LOADED`. Keep the addon
   functional when DeckCentered or its registration method is absent.
2. Once initialized, call `DeckCentered:RegisterSettings(spec)` if available.
   Also handle DeckCentered loading later: DeckClock defers the attempt with
   `C_Timer.After(0, RegisterSettings)` after DeckCentered's `ADDON_LOADED`.
   Stop retrying after success.
3. Pass `version = 1`, a unique provider `id`, a nonblank display `name`, which
   titles the subpage, and `settings`, a nonempty dense array starting at 1.
   Each item needs a unique `id` within the provider, a `type`, a nonblank
   `label` and `category`, and functions `get()` and `set(value)`. Both kinds of
   ID must match `^[%w_%-]+$` (letters, digits, underscore or hyphen).

The types are `"toggle"`, `"dropdown"`, `"slider"`,
[`"placement"`](#screen-placement) and [`"offset"`](#screen-offsets). Items
appear in registration order. `category` is required for older hosts and does
not affect where an item appears.

```lua
local spec = { version = 1, id = "MyAddon", name = "My Addon", settings = {
    { id = "enabled", type = "toggle", category = "extensions", label = "Show meter",
        tooltip = "Shows the meter near your unit frame.", default = true,
        get = function() return MyAddonDB.enabled end,
        set = function(value) MyAddonDB.enabled = value end },
} }
-- Sliders and dropdowns need a host that knows them.
if DeckCentered and DeckCentered.supportsControls then
    spec.settings[#spec.settings + 1] = { id = "style", type = "dropdown", category = "extensions",
        label = "Style", default = "bar", parent = "enabled",
        options = { { value = "bar", label = "Bar" }, { value = "number", label = "Number" } },
        get = function() return MyAddonDB.style end,
        set = function(value) MyAddonDB.style = value end }
    spec.settings[#spec.settings + 1] = { id = "width", type = "slider", category = "extensions",
        label = "Bar width", min = 50, max = 200, step = 10, default = 100,
        format = function(value) return value .. " px" end,
        parent = "style", parentValue = "bar",
        get = function() return MyAddonDB.width end,
        set = function(value) MyAddonDB.width = value end }
end
if DeckCentered and DeckCentered.RegisterSettings then DeckCentered:RegisterSettings(spec) end
```

A `"toggle"` reads and writes a boolean. A `"dropdown"` needs a nonempty ordered
`options` list, each option with a nonblank `label` and a unique `value`; all
values are strings or all are finite numbers. A `"slider"` needs finite `min`,
`max` and `step`, with `min` below `max`, a positive `step` and a whole number of
steps between them; `format(value)` may return the text beside it. Sliders and
dropdowns exist only when `DeckCentered.supportsControls == true`; an older host
rejects the whole contribution that contains one.

Any item may give a nonblank `tooltip`. A toggle, slider or dropdown may give a
`default` that is valid for its type; the panel's Defaults button restores only
options with a default (placements and offsets have theirs). `parent` names an
earlier toggle or dropdown of the same provider: the item is indented and only
changeable while that toggle is on, or that dropdown has the value given as
`parentValue`, and the parent is changeable itself. Older hosts ignore
`tooltip`, `default`, `parent` and `parentValue`.

The [registry](DeckCentered/SettingsRegistry.lua) returns `true` on success,
also for registrations after Settings has been opened. Invalid or duplicate
submissions return `false, reason` without adding anything.

The host calls `set` with the player's choice, then shows what `get()` returns,
so a setter may refuse a value by leaving it unchanged. Apply and save the
change in `set`; its return value is ignored. A thrown callback error or a value
of the wrong type from `get` greys the option out and says so in its tooltip.
Thrown errors also go to WoW's error handler: every time when changing a
setting, once per option when reading it. Reopening the subpage reads external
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
for defaults. The host shows an anchor dropdown, an inset slider per editable
axis and a reset button. It writes changes through `set(overrides)`, and calls
`set(nil)` on reset or when the result equals your defaults. Apply and save the
value account-wide. Choosing another anchor restores both provider-default
distances. Inset sliders step through 0, 8, 16, 24, 32, 48, 64, 96, 128, 192
and 256 px and your default, and are greyed out as **Centered** on centered
axes. A saved value between two steps is shown as it is. Keep your getter and
setter usable regardless of whether the element is currently visible.

The [placement helper](DeckCentered/ScreenPlacement.lua) resolves preferences
and applies one same-point anchor to an addon-owned, unrestricted frame.
Supply `width` and `height` as local dimensions, or measure content and supply
the measured dimensions with optional `minWidth`, `minHeight`, `maxWidth` and
`maxHeight`. The minimum defaults to the requested size (after caps), so
content owners should supply smaller minimums to allow shrinking before
inset reduction. Optional local `left`, `right`, `top` and `bottom` outsets
reserve room for attached elements. Keep native HUD placement in Edit Mode.

The helper returns the fitted dimensions, leaving content overflow and
layout refresh timing with the caller. Reapply on content, frame scale, and
screen size changes as appropriate. Our modules call it as
`DeckCentered.ScreenPlacement.resolve` and `.apply`; it is no contract for other
authors. DeckClock includes a matching private copy so it can also apply
placement standalone. Keep both copies in sync; the checkout regression test
checks parity.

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
Resolve both builds anew after updates.

### Optional WoW Lua diagnostics

Run `wowlua_ls check .` from the repository root with
[wowlua-ls](https://github.com/TradeSkillMaster/wowlua-ls/releases) on PATH. The
root `.wowluarc.json` targets Forever, enables nil checking and excludes
`tests/`, whose client mocks are not real API use. Use the root scan for
DeckClock as well: a standalone scan of `examples/DeckClock` skips the root
config and cannot see the `DeckCentered` provider global.

The checkout has no warnings, and `tools/check.ps1` prints any finding without
failing. Fix it, or suppress it with `---@diagnostic disable-next-line: <code>`
when the matching Forever source shows the linter is wrong.

OpenCode 2 runs no language servers. The project plugin
`.opencode/plugins/wowlua-lint.ts` instead appends findings to the result of an
agent's `edit`, `write` or `patch` call on a `.lua` or `.toc` file. It does not
see edits made through the shell.

### Local agent setup

`.opencode/opencode.json` is not tracked. For a fresh clone, run
`ghq get https://github.com/JBurlison/WoWAddonAPIAgents` and create it (adjust
the path if your ghq root differs):

```json
{
  "$schema": "https://opencode.ai/config.json",
  "skills": ["~/Git/github.com/JBurlison/WoWAddonAPIAgents/plugins/wow-addon-dev/skills"],
  "permissions": [
    { "action": "skill", "resource": "wow-addon-development", "effect": "deny" },
    { "action": "skill", "resource": "wow-curseforge-packaging", "effect": "deny" }
  ],
  "mcp": {
    "servers": {
      "wowaddons": { "type": "remote", "url": "https://wowaddons.gg/mcp" }
    }
  }
}
```

### Screen offsets

A `type = "offset"` item moves an element by signed distances from a position
your addon chooses, for example left or right of a centered one. Only include
it when `DeckCentered.supportsOffset == true`; older v1 hosts reject any
contribution that contains one.

Provide `defaults = { x = 0, y = 220 }`, both finite and possibly negative.
`get()` returns your override table (`x`, `y`) or `nil` for defaults. The host
shows a horizontal slider, a vertical slider and a reset button. The sliders
step through 0, 8, 16, 24, 32, 48, 64, 96, 128, 192, 256, 384 and 512, their
negatives and your default, without wrapping. Moving one calls `set` with both
values, or `set(nil)` when both equal the defaults; the button calls `set(nil)`.
Values are UIParent units, shown as `px`. Fit them to the screen yourself
without changing what is saved.

## Party frames: verified names

DeckCentered: Party Frames was checked against Forever **1.60.1 (71619)**,
Interface 16001, the WowAddons index of **2026-12-22** and
`Gethe/wow-ui-source` `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`. This is
static evidence: nothing here was observed in the client, and an atlas name in
the source does not prove the client's art data holds it.

- Atlases: `UI-HUD-UnitFrame-Party-PortraitOn` with `-Status`,
  `-Bar-Health`, `-Bar-Health-Mask`, `-Bar-Mana-Mask` and `-Bar-Mana` or the
  `PowerBarColor` element name (`Rage`, `Energy`, `Focus`) from
  `Blizzard_UnitFrame/Mainline/UnitFrame.lua`. Layout from
  `Mainline/PartyFrameTemplates.xml` and `Camelot/PartyMemberFrame.lua`.
- Secret booleans: `Region:SetAlphaFromBoolean` exists, so a secret
  `UnitIsUnit` result needs no substitute.
- Pointer tooltip: `UnitFrame_OnEnter`, `UnitFrame_OnLeave` and the
  `UpdateTooltip` they set on the button, from `Mainline/UnitFrame.lua`, and
  `C_Secrets.ShouldUnitIdentityBeSecret`. The words `DEAD` and `PLAYER_OFFLINE`
  are the game's.
- Secret numbers and names pass only into `StatusBar:SetMinMaxValues`,
  `StatusBar:SetValue` and `FontString:SetText`.
- Unit calls: `UnitExists`, `UnitName`, `UnitHealth`, `UnitHealthMax`,
  `UnitPower`, `UnitPowerMax`, `UnitPowerType`, `UnitIsDeadOrGhost`,
  `UnitIsConnected`, `UnitIsUnit` and `SetPortraitTexture`.
- `RegisterUnitWatch`, `RegisterStateDriver` and `SecureUnitButtonTemplate`
  with `togglemenu` are in the Forever source, not in the generated API
  documentation.
- Party targeting keeps state from when it opens: `GroupTargeting.lua` reads
  `GamepadRaidTargetingHoverMode` into `inHoverMode` in `StartTargeting`, and
  `SmartNavigation.lua` caches the grid (`UpdateGrid`) until a roster refresh and
  anchors the cursor only in `SelectButton`. The module therefore changes
  nothing while targeting is open.
- Prompt legends: `PromptedBindingFooter.lua` parents them to the footer's
  frame, here `CompactPartyFrame`. No part of the legend, prompt or icon
  templates ignores parent alpha or takes the mouse, so the frame's alpha hides
  them.
- Aura icons, from `Blizzard_AuraContainer`: `CreateFrame("AuraContainer", ...,
  "CustomAuraContainerTemplate")` with `SetUnit`, `SetFlowLayoutAnchorPoint`,
  `SetFlowLayoutGrowthDirection`, `AddAuraGroup(key, filter, options)` and
  `UpdateAllAuras`; the group options `maxFrameCount`, `sortMethod`
  (`AuraContainerSortMethod.ExpirationOnly`), `initializeFrame(button)` and
  `layout` with `elementSpacing`. A container sizes itself to its icons and is 1
  by 1 when empty. Once it has a group, only a frame that already has its
  `UntrustedLayoutScriptExecution` aspect can be anchored to it, such as another
  container with a group or one made with
  `DisableUntrustedLayoutScriptsTemplate`.
  `SetAuraGroupEnabled` switches a group off.
  On each button `SetIcon`, `SetApplicationCount`, `SetDurationCooldown` and
  `AddDispelTypeTexture` with
  `Enum.CustomAuraButtonDispelTypeTextureStyle.Border`. Regions must be
  descendants of the button.
- Below the row, from the Gamepad UI preset and `Blizzard_GamepadActionBars`:
  the 656 by 202 action bar frame at `y = 110` has its bottom bar from 110 to 196
  (86 high when expanded), its left and right bars from 168 to 254 and its top
  bar from 226 to 312. Player and target frames start at 295.
- The portrait atlas is 120 by 49, anchored at (1, -2). In its pixels (read
  from the client's texture, not the source) the ring and bar frame are solid
  from 5 to 45 units below the button's top; only a soft shadow reaches lower.
- Aura filters `HELPFUL|PLAYER`, `HARMFUL|RAID` and
  `HARMFUL|!RAID|!CROWD_CONTROL` (`AuraUtil.AuraFilters`; `!` negates,
  `AuraFilterNegationPrefix`). `PLAYER` includes pet and vehicle casts. Which
  debuffs the engine counts for `RAID` and `CROWD_CONTROL` is not visible in the
  source. The last group also uses the `candidateFilters`
  `isFromPlayerOrPlayerPet`, `maxDuration` and `excludeDispelTypes`, which apply
  to any unit, and `sortDirection` (`AuraContainerSortDirection.Reverse`).
  Groups of a container flow on one line in the order added, and `maxFrameCount`
  limits one group, not the line.
- Incoming heals: `CreateUnitHealPredictionCalculator`,
  `UnitGetDetailedHealPrediction(unit, "player", calculator)`, the calculator's
  `SetIncomingHealClampMode` (`Enum.UnitIncomingHealClampMode.MissingHealth`),
  `SetIncomingHealOverflowPercent` and `GetIncomingHeals` (`amount`,
  `amountFromHealer`, `amountFromOthers`, `clamped`), the events
  `UNIT_HEAL_PREDICTION` and `UNIT_HEAL_ABSORB_AMOUNT_CHANGED` (heal absorbs
  lower the amount), `StatusBar:SetStatusBarColor` and the atlas
  `UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Status`. The docs do not mark
  the results as secret or not; the module treats them as secret.
- Absorb shields: the same calculator's `SetDamageAbsorbClampMode`
  (`Enum.UnitDamageAbsorbClampMode.MissingHealth`, after incoming heals) and
  `GetDamageAbsorbs` (`amount`, `clamped`), `UNIT_ABSORB_AMOUNT_CHANGED`,
  `Region:SetAlphaFromBoolean`, `Texture:SetHorizTile`, `SetVertTile`, the files
  `Interface\RaidFrame\Shield-Overlay` and `Shield-Overshield`, and
  `HEALTHBAR_TOTAL_ABSORB_COLOR` (client color data, as the heal colors below;
  white stands in).
- Weakened Soul (6788) cannot be selected by spell on a party member: the aura
  container applies spell ID filters to a harmful aura on a unit the player can
  assist only for spells the game marks never secret
  (`Blizzard_AuraContainerUtil.lua`, `CanApplyIdentityCandidateFilters`). Build
  71619 spell data: 15 s, no dispel type; Forbearance (25771) and Recently
  Bandaged (11196) 60 s.
- Range and phase: `UnitInRange` (`inRange`, `checkedRange`, both secret),
  `C_CurveUtil.EvaluateColorValueFromBoolean`, `Frame:SetAlpha` and
  `UnitPhaseReason`, with `UNIT_IN_RANGE_UPDATE` and `UNIT_PHASE` through
  `Frame:RegisterUnitEvent`.
- Status marks: `GetReadyCheckStatus` and `UnitHasIncomingResurrection` (not in
  the generated documentation; Blizzard's unit frames call them),
  `C_IncomingSummon.HasIncomingSummon` and `IncomingSummonStatus` with
  `Enum.SummonStatus`, `UnitThreatSituation(unit)`, `UnitGUID`, the events `READY_CHECK`,
  `READY_CHECK_CONFIRM`, `READY_CHECK_FINISHED`, `INCOMING_RESURRECT_CHANGED`,
  `INCOMING_SUMMON_CHANGED` and `UNIT_THREAT_SITUATION_UPDATE`,
  `Region:SetIgnoreParentAlpha`, and the atlases `UI-LFG-ReadyMark-Raid`,
  `-DeclineMark-Raid`, `-PendingMark-Raid`, `RaidFrame-Icon-Rez`,
  `RaidFrame-Icon-SummonPending`, `-Accepted`, `-Declined` and
  `UI-HUD-UnitFrame-Player-CombatIcon`.
- Class portraits: the CVar `ReplaceOtherPlayerPortraits` ("Replace Player Frame
  Portraits"), `CVAR_UPDATE`, `PORTRAITS_UPDATED`, `UnitIsHumanPlayer`,
  `UnitClass`, `GetClassAtlas` (FrameXML, `classicon-<class>`) and the mask atlas
  `CircleMask`. The CVar name is also in the installed `Wow.exe` 71619.
- Leader and role: `UnitIsGroupLeader`, `HasLFGRestrictions` (not in the
  generated documentation), `UnitGroupRolesAssignedEnum` with `Enum.LFGRole`,
  `PARTY_LEADER_CHANGED`, `PLAYER_ROLES_ASSIGNED`, and the atlases
  `UI-HUD-UnitFrame-Player-Group-LeaderIcon`, `-GuideIcon` (16 by 16) and
  `roleicon-tiny-tank`, `-healer`, `-dps` (Blizzard draws them at 12 by 12).
  `UnitClass`, `UnitIsGroupLeader` and the role call are
  `SecretWhenUnitIdentityRestricted`.
- `HEALTHBAR_MY_HEAL_PREDICTION_COLOR` and
  `HEALTHBAR_OTHER_HEAL_PREDICTION_COLOR`: Blizzard's `UnitFrame.xml` names
  them, but no Lua file defines them. `SharedXMLBase/Color.lua` creates such
  globals from `C_UIColor.GetColors()`, so the source does not prove the client
  has these two; `CreateColor` stands in for a missing one. Which heals the server reports is not visible either.

## Controller wheels (v1)

Use `DeckCentered:OpenWheel(spec)` to display a wheel owned by your addon.
Feature-detect the method before calling it:

```lua
if DeckCentered and type(DeckCentered.OpenWheel) == "function" then
    local opened, reason = DeckCentered:OpenWheel({
        version = 1,
        title = "My tools",
        groups = {
            { title = "Windows", entries = {
                { title = "My window", icon = 134400, activate = ShowMyWindow },
            } },
        },
    })
end
```

`title`, group titles, entry titles and optional `emptyText` must be nonblank
strings. `groups` is a nonempty dense array; each group's `entries` is a dense
array, possibly empty. Entries take an atlas name, texture path or positive
integer texture file ID as `icon`, and a function as `activate`. An optional
boolean `disabled` greys the entry out with the radial's art for a disabled
place: it keeps its slot, is marked greyed while aimed at and never activates.
DeckCentered never disables entries itself. Every wheel sounds as the game's
radial does, unless the player switched **Wheel sounds** off. The renderer
puts the first entry at the top, then fills clockwise. Each group starts on a
new page and overflows at eight entries. An empty group has one nonselectable
page; `emptyText` replaces the default empty message on those pages, shown in
the middle of the ring. Above the ring, only when there is more than one page,
the current group's title shows with page dots and shoulder prompts, laid out as
Blizzard's menu; the wheel's `title` does not show.

The method returns `true` when opened or `false, reason` if the request or input
state is ineligible. An invalid request leaves the current wheel untouched.
DeckCentered snapshots the accepted values. A successful new open replaces an
existing wheel and starts a fresh gesture. The wheel closes and releases its
controls before calling `activate()` without arguments. Callbacks run under
ordinary WoW addon restrictions. A thrown error goes to WoW's error handler.
`OpenWheel` has no spell, item, macro, unit or other secure action type; those
need a [combat-safe wheel](#combat-safe-wheels).

### Combat-safe wheels

A wheel that has to open during a fight, or whose entries cast, use items or
target, is registered ahead of time. WoW only lets prepared secure buttons do
that in combat. Declare `## OptionalDeps: DeckCentered`, feature-detect the
method and register from your own addon:

```lua
if DeckCentered and type(DeckCentered.RegisterWheel) == "function" then
    local registered, reason = DeckCentered:RegisterWheel({
        version = 1,
        id = "MyAddonTools",
        title = "My tools",
        groups = {
            { title = "Actions", entries = {
                { title = "Hearthstone", icon = 134414, item = 6948 },
                { title = "Dance", icon = 134400, macro = "/dance" },
                { title = "My window", icon = 134400, activate = function() print("My window") end },
                { icon = 132212, unit = "party1" },
            } },
        },
    })
    _G["BINDING_NAME_CLICK DeckCenteredWheel_MyAddonTools:LeftButton"] = "My tools wheel"
end
```

`RegisterWheel(spec)` takes the `OpenWheel` shape plus `id`, which must match
`^[%w_%-]+$` and be unique among registered wheels.
`UpdateWheel(spec)` replaces a registered wheel's contents. Both return `true`
or `false, reason`; a rejected request changes nothing. In combat they validate
and return `true`, but the wheel, including a first registration, changes only
when the fight ends, and only the latest spec applies. Outside combat an update
closes that wheel if it is open. Registering adds nothing to the Quick wheel.

Each entry has an `icon` and exactly one action:

| Field | Action |
| --- | --- |
| `activate` | A Lua function, run under ordinary addon restrictions. |
| `spell` | A spell name or ID. |
| `item` | An item name or ID. |
| `macro` | Macro text. |
| `unit` | `player` or `party1` to `party4`. Targets the unit; add `spell` to cast on it instead. |

The player picks as on other wheels: aim with the right stick and let go. The
highlighted entry is the one picked. It moves with the stick's direction keys
and, while the stick only turns under held keys, five times a second.
`spell`, `item`, `macro` and `unit` run from that release under the game's own
rules; `activate` runs one stick poll later, and is dropped if the controller
goes away first. A pick of an empty party position only closes the wheel. While
such a wheel is open, DeckCentered switches the game's
`GamePadStickAxisButtons` setting on and restores it afterwards.

A combat-safe wheel stays open when a fight starts. In combat, the first press
of the Menu button only closes it. Blizzard's wheel, a menu, a dialog or a
disconnect also takes it out of use: it is hidden, or in combat turned
invisible and unable to pick until B, its launcher or the end of the fight
clears it. A stick centered for two of the wheel's 0.2-second ticks, or one
that cannot be read, drops the aim on any wheel. While an invisible wheel still
has an aim (from a direction held at that moment, or pressed later if the game
refuses to switch the stick setting off), it takes the pad's buttons, so it
cannot pick. Opening another wheel replaces the open one without a pick.
So does a controller mapping that moves or removes the right stick during a
fight. A launcher pressed in combat while another UI has the input is treated the same:
it draws and picks nothing, and holds the wheel's buttons with the setting off
until B, the same launcher, Menu or the end of the fight restores the player's
value. A shoulder or Menu key held at open or combat start is taken within about
0.2 seconds of its release; a faster press reaches gameplay.

`title` is required except on unit entries, which then show the unit's name.
`disabled` works as on ordinary wheels.

Each wheel gets its own launcher, the secure button
`DeckCenteredWheel_<id>`. It starts unbound, and DeckCentered never creates a
key binding, macro or action-bar slot. A further press of the same launcher
closes the wheel; another wheel's launcher switches to that wheel. B closes it
and the shoulders turn its pages.

To let players assign a key, add a `Bindings.xml` beside your TOC (WoW loads it
automatically) and set its label as above:

```xml
<Bindings>
    <Binding name="CLICK DeckCenteredWheel_MyAddonTools:LeftButton" category="ADDONS">
    </Binding>
</Bindings>
```

For the gamepad crossbar, a player creates a macro with this line and places it
in a slot. The `Macro` word is required:

```
/click DeckCenteredWheel_MyAddonTools Macro
```

### The Quick wheel's own pages

`QuickWheel.lua` publishes the built-in wheel through the internal
`ns.SetQuickWheel(spec, name, command, others)`, outside the addons' IDs. Its
groups may use options that the public methods neither accept nor keep:

- `fixed = true`: one page of eight slots, with `entries` indexed by slot and
  holes where a slot stays empty. A public list with holes is rejected.
- `emptyText`: the group's own message for a page without entries.
- `key`: names the group's content. The ring keeps the first and last page of
  each key in `w0-<key>-first` and `w0-<key>-last`, and clears those of content
  that is gone.
- `start = true`: the wheel opens on this group's first page instead of page 1.
  The ring keeps that page in `w<number>-start`. The Quick wheel marks its first
  content by priority and orders the other groups around it.

`others` lists further launchers as `{ name, start }`. A launcher with a `start`
key opens the wheel on that content's first page, turns an open Quick wheel to
it and drops the aim, closes the wheel from any page of that content, and does
nothing while the key has no page. Macros name content, not page numbers, so a
new page cannot change what they open.

### Party wheels

A party wheel casts one spell on the player or a party member. Register it with
`layout = "party"` instead of `groups`; DeckCentered supplies the members.
`id` and `title` follow the rules above, and a spec with `groups`, `entries` or
another layout is rejected. All rules for combat-safe wheels apply, with these
differences:

- The wheel opens only for a spell that your secure code names. A click on its
  launcher, key or macro, does nothing.
- The open middle shows that spell as a round gamepad action button, over its
  name; the title does not show.
- It has one page of even shares, the player at the top and the party
  positions clockwise: halves for two people, fifths for five. Shares are
  worked out at each opening, also in combat, and kept until it closes. A pick
  acts on whoever holds the position then; an empty one only closes the wheel.
  With no party member there, it does not open.
- The party's [tank](#the-tanks-share) takes the last share, left of the
  player, out of the order above.
- Each share shows a portrait and the name, and fills with the member's class
  color from the hub to the rim as far as their health goes. The aimed share
  has its inner border lit. A dead member's share is empty and marked with the
  game's word for "Dead".
- A member the named spell cannot reach is greyed out (portrait, fill and name)
  and never lit, also while the wheel stays open. See
  [members out of reach](#members-out-of-reach).

Name the spell through the launcher's `cast` snippet, from your own secure
code. Get the reference outside combat, after `RegisterWheel` has created the
launcher (a registration during a fight creates it when the fight ends):

```lua
if DeckCentered and DeckCentered.RegisterWheel and DeckCentered:RegisterWheel({
    version = 1, id = "MyHeals", title = "Party", layout = "party",
}) then
    local button = CreateFrame("Button", "MyHealsButton", UIParent, "SecureHandlerClickTemplate")
    button:RegisterForClicks("AnyDown")
    SecureHandlerSetFrameRef(button, "wheel", DeckCenteredWheel_MyHeals)
    button:SetAttribute("_onclick", [[
        local wheel = self:GetFrameRef("wheel")
        local answer = wheel:RunAttribute("cast", 2061) -- Flash Heal
    ]])
end
```

`wheel:RunAttribute("cast", spellID, reach)` opens the wheel for that spell and
returns `"opened"`. While the wheel is open, the same spell closes it without a
cast and returns `"closed"`, and another spell stays open for that one, drops
the aim and returns `"opened"`. It returns nil when the wheel cannot be used,
such as without a controller or a mapped right stick, and captures nothing.
`wheel:RunAttribute("close", spellID)` only closes: it returns `"closed"` if
the wheel was open for that spell and nil otherwise, so you can ask before your
own conditions. A pick casts the spell ID, and so that rank, on the member
without changing the target.

#### The tank's share

The tank is the first of these, the earlier party position on a tie: the tank
role; a warrior, druid or paladin without a role, in that order; one of the
damage role, in the same order. A healer is never chosen, and there is none when
the player has the tank role or nobody fits. A withheld class matches no class,
and a member of withheld role is not chosen.

Snippets on 71619 can ask for neither class nor role, so `SecureWheel.lua`
chooses outside combat and writes the party position to the ring, which the
opening snippet puts last if a unit is there. It chooses again on login,
entering the world, roster and role changes, a member's name (with which a
late class arrives) and the fight's end. **In combat** the choice stays: after a
join or a shift the last share may be another member until the fight ends. Each
share still shows and casts on one unit, with no gap or duplicate.

#### Members out of reach

The optional `reach` of `cast` says which members the game can cast the spell
on. DeckCentered keeps no spell lists, so name it with the spell, also when
switching:

| `reach` | Targets |
| --- | --- |
| nil | Living members the game lets the player help. |
| `"harm"` | Also living members the player can attack, for spells that heal or harm. |
| `"dead"` | Also dead and ghost members, for resurrections. |
| `"any"` | Everyone, at any distance, for spells such as Ritual of Summoning. |

Without a reach, a hostile, unassistable, dead or ghost member is refused. A
member is greyed if the reach does not include them, or they are offline or,
except for `"any"`, out of the spell's range, not drawn by the client or in
another phase. A withheld or missing answer counts as reachable. The player's
own share is never greyed.

Under `"dead"`, a released ghost is greyed only if offline: range, visibility
and phase may describe the ghost rather than the corpse, so the game decides.

Letting go on a greyed share casts nothing and leaves the wheel open. The next
aim works at once; until the stick has rested, only an aim more than 135 degrees
from the refused one is ignored, or, where the stick reads too near center to
tell, a direction 90 degrees or more from it. B and naming the same spell again close the
wheel.

**In combat**, only the game's own checks (alive, assistable, attackable) can
refuse a pick: snippets cannot see range, visibility or connection. So for a
drawn member who is a valid target but out of range, the wheel closes and the
pick goes to the game, which is expected to answer with its out-of-range error.
The same happens for a resurrection on a dead member who is not drawn or offline
and for `"any"` on an offline member. A heal on a member who is not drawn,
offline or in another phase is refused in combat only because the game is assumed
to call them unassistable; this is not observed in the client.

An older DeckCentered refuses the `layout = "party"` registration, so test the
result of `RegisterWheel`. [DeckCentered: Party](DeckCentered_Party/DeckCentered_Party.lua) uses
this from Blizzard's gamepad action buttons.

### The controller list

[List.lua](DeckCentered/List.lua) is for DeckCentered modules; it is not an
interface for other authors and may change with the module that uses it.

```lua
local opened, reason = DeckCentered:OpenList({
    anchor = AddonCompartmentFrame, -- the list's top right goes to its bottom left
    rows = {
        { text = "Name", icon = 134400, activate = function(list) end,
          enter = function(row) end, leave = function(row) end },
    },
})
```

`text` and `activate` are required. The list closes, releases its bindings and
only then calls `activate`; `enter` and `leave` follow the selection, with the
row's frame. It glows as the game's menus do, and its footer reads the game's
words for Select and Close. It returns `false, reason` without opening in combat, while another
UI or a wheel has the input, without a controller, when one of its four keys is
taken by another override, or when the client lacks a part of the look.
`DeckCentered:CanUseList()` checks only that last condition. Opening a wheel or
a [module's window](#a-windows-controller-input) closes the list, and so does
everything that blocks it. Its sizes, atlases and
sounds are traced by `tools/forever-source.ps1`.

### A window's controller input

[WindowInput.lua](DeckCentered/WindowInput.lua) is for DeckCentered modules
only; it is not an interface for other authors and may change with the module
that uses it. One session holds controller input for one window, with override
bindings and without joining the game's focus handling. The size, place and
choice of a window's button hints follow the
[`controller-hints` spec](openspec/specs/controller-hints/spec.md), and how a
window or list takes and gives back the controller follows `controller-input`
(in the change `match-blizzard-style` until archived).

```lua
local input = DeckCentered:NewWindowInput({
    frame = window,
    press = { [GAMEPAD_FACE_BOTTOM] = function() end, [GAMEPAD_DPAD_TOP] = function() end },
    scroll = function(y, seconds) end,
    scrollBar = function() return nil end,
    enabled = function() return true end,
    changed = function(active) end,
    yieldTo = "^CLICK OtherAddonButton",
})
input:SetPrompts({ { key = GAMEPAD_FACE_BOTTOM, text = ACTION_LABEL_SELECT } })
input:After(function() end)
input:Mark(window)
```

The session follows `frame`: from the frame after it is shown, or after the
call for a visible one, it takes the keys of `press`. Its footer of `prompts`
hangs below the window, stays on the screen and leaves out a key without an
icon; `changed` reports whether the session has the controller. Each handler runs
when its button goes down, and the game gets neither press nor release. A held
D-pad direction repeats after 0.4 seconds, then every tenth of a second.
`scroll` gets the right stick's `y` (above 0 is up) each frame it points more
than 0.2 up or down, and the camera stays still while the session has the
controller.

`scrollBar` is optional and returns the `MinimalScrollBar` that `scroll` would
move now, or nil. The session asks each frame it has the controller and the
stick can be captured, and shows the game's right stick icon on the bar's
`Track.Thumb`, centred: a frame of the core's from
`GamepadScrollBarHintTemplate`, a child of `UIParent` in the footer's strata and
level, without mouse input. Anchored to the handle it follows it, and it keeps
the game's size, as the
[`controller-hints` spec](openspec/specs/controller-hints/spec.md) asks. There is
no icon while the bar or its handle is hidden, nor without the bar, track,
handle, template or art. The game's shared `GamepadScrollBarHint` is not used.

While it has the controller, the session shows the game's glow around `frame`
(the `native-look` spec),
or around the part given to `Mark`, such as a dialog of the window's
([Glow.lua](DeckCentered/Glow.lua)). It is the game's `FrameGlowTemplate` on a
frame of the core's, so the marked frame is only read, with the colour and
opacity of the game's Gamepad settings. Its `layoutType` chooses the art:
`PortraitFrameTemplate`, or without one `Dialog`; other layouts and a client
without the template or its art show none. It lies at the marked frame's level,
below that frame's children, and goes whenever the footer does.

- A key held as the session would take it stays with the game until let go.
- When the window hides, or `enabled` returns false, the hints go and the
  handlers stop at once. The keys come back to the game once those held are let
  go. `After` does the same for a window that stays open, then calls its
  function and takes the keys again.
- Combat, the radial, a wheel, the list, native focus, a game menu, a blocking
  window, a hidden interface, the controller interface going off and a
  disconnected or disabled controller take the keys at once and drop a pending
  `After`. The release of a button still held then is not caught. The session
  takes the keys again when none of these holds. Opening the window closes an
  open list or wheel.
- A binding set over one of the keys while the session has them is left alone:
  the session takes none until that key's action changes again, or until the
  window is shown again. Only the action the key had before is taken back at
  once, because the game sets its own binding again when it drops a binding
  group.
- A binding that was there first is not told apart from the game's own, and the
  later one is expected to win. `yieldTo` names another addon's actions: while
  one of the keys has such an action, the session takes none.
- After an error in `press`, `scroll` or `scrollBar`, which goes to the game's
  error handler,
  the window is left to the mouse until it is shown again.
- With two such windows open, the one shown last has the controller, unless it
  is switched off or has failed. The other stops at once and hands its keys over
  once those held are let go.

`tests/window_input.lua` covers this with stand-ins. That the keys arrive, the
binding precedence behind `yieldTo`, the stick capture over a long-open window,
and the scrollbar icon's look and place are unverified in the client.

### Register a window in the Quick wheel

Opening your own wheel does not register anything in the Quick wheel. To opt in:

```lua
if DeckCentered and type(DeckCentered.RegisterWindow) == "function" then
    local registered, reason = DeckCentered:RegisterWindow({
        version = 1,
        id = "MyAddon",
        title = "My window",
        icon = 134400,
        open = ShowMyWindow,
    })
end
```

IDs must match `^[%w_%-]+$` and be unique across registered addons. The same
title and icon rules apply, and `disabled = true` shows the window greyed out in
its slot. `open()` takes no arguments and should show your addon's window.
Registration returns `true` or `false, reason`; rejection keeps earlier
registrations intact. The Quick wheel sorts by case-insensitive title, with ID as the
tie-breaker. Registrations are session-local; register again when your addon
loads after a reload.

`DeckCentered:SetWindowDisabled("MyAddon", true)` greys the window out later,
and `false` enables it again. It returns `true` or `false, reason`.

The Quick wheel is a [combat-safe wheel](#combat-safe-wheels): it also opens in combat,
with every registered window. `open()` then runs under WoW's combat
restrictions, so disable a window that cannot open in combat. Registrations and
disabled states change at once outside combat, closing an open Quick wheel, and
after the fight otherwise.

Use `## OptionalDeps: DeckCentered` and retain a way to open the window without
DeckCentered. Register from your own `ADDON_LOADED` handler after initializing,
and try again on DeckCentered's `ADDON_LOADED` if the host loads after you.
[Deck Notes](examples/DeckNotes/DeckNotes.lua) and
[Deck Status](examples/DeckStatus/DeckStatus.lua) each show that pattern.
[Deck Wheel Example](examples/DeckWheelExample/DeckWheelExample.lua) uses the
wheel without contributing a window.

### ImprovedForever source lineage

The installed `ImprovedForever_Wheel` TOC identifies version `0.13.4`.
The original is by markg ([ImprovedForever](https://github.com/markgravity/ImprovedForever)).
Package [the full MIT notice](DeckCentered/IMPROVEDFOREVER-MIT.txt) beside the TOC.

| Installed `Ring.lua` | DeckCentered destination and adaptation |
| --- | --- |
| 18–41, `SlotLayout` | `WheelRing.lua` carries the measured dimensions, spacing and layout math; `Wheel.lua` keeps 8 slots and the 0.25 squared aim threshold. |
| 56–62, 712–777, `HasAtlas`, `Atlas`, `SlotAngle` | `WheelRing.lua` uses the art and fallbacks, header and angles directly; the footer is not carried. The header shows only with several pages and follows `GamepadRadial.xml` and `InputIconTextureFrameTemplate`: the page's title, the dots and prompts of Blizzard's size. The nonsecure frame uses client fonts and fits the available space at Blizzard's radial position. |
| 868–891, 918–922, `SetSlotIcon` (1055–1063) | `WheelRing.lua` carries the masks, icons and label layout, with atlas coordinate reset when reusing an icon on another page. It omits the disabled wedge for unset slots. |
| 1099–1103, 1123–1151, 1175–1182, 1216–1221, 1243–1248 | `WheelRing.lua` carries icon and label visibility, dots, shoulder prompt placement, dot-product aiming, wedge rotation and selected-label emphasis (the aimed slot's label; there is no separate selected name). Dots show pages with a bounded visible range; aim checks all eight directions before testing occupancy. |
| 121–149, 1409–1421, 1509–1525 | `Wheel.lua` adapts mapped state sampling and page slicing. It identifies Forever's `Camera` stick with the documented index-to-name call and gives every named group its own pages. |
| 171–175, 383–406, `SecureButton`, `MakeOpenButton` | The named, off-screen launcher and `Macro` click identifier; since combat-safe wheels, `SecureWheel.lua` creates the Quick wheel's launchers. ImprovedForever `Native.lua:132–136` supplies the macro convention. DeckCentered does not manage macros or slots. |
| 171–706, 778–866, 892–917, 923–1054, 1065–1091, 1185–1209, 1252–1704 except the ranges above | Secure action types, recent-action replay, R3 combos, global CVar changes, crossbar slot management, editor data, unit/cooldown and reagent UI, vibration, and dependency glue apply to ImprovedForever's content and input model. Ordinary wheels use DeckCentered's own temporary control owner and Lua callbacks; the secure path's adaptations are listed below. |

`SecureWheel.lua` adapts the secure model from a later installed copy, which
identifies version `0.13.7`; the ranges below are from that copy.

| Installed `Ring.lua` 0.13.7 | `SecureWheel.lua` adaptation |
| --- | --- |
| 271–277, `SecureButton` | Off-screen buttons with a reference to the ring. `SecureHandlerClickTemplate` replaces the action template, as these buttons only open, page or close. |
| 316–354, `ic-take-pad` | The `take` snippet binds B and, with several pages, the shoulders once released. It leaves the launcher's own keys alone and binds no modifier variants. |
| 508–531, `MakeOpenButton` | One launcher per registered wheel, acting on a key's press or a macro's `/click ... Macro`. It refuses without a readable right stick and switches from another wheel. |
| 786–816 and 828–833, page and close buttons | Paging cycles the open wheel's pages only; B hides the ring. |
| 838–872, ring `OnShow` and `OnHide` wraps | Take the keys on show and clear every binding on hide. DeckCentered's ring also hides itself when its parent hides. |
| 874–881, `takeWatch` | Outside combat, takes a released button without waiting for another press. |
| 539–660, the `aim` button's snippet | `AIM`, on one secure button per stick direction instead of one shared button. It keeps the letting-go rule, but picks the highlighted aim instead of the release's own reading; its guard against a stick springing past center refuses a turn beyond 135 degrees without a new direction press; it picks the nearest of eight slots, or of a party wheel's shares, leaves empty and disabled slots without action, clears an opposite direction whose release went missing, and waits for a stick pushed at opening or paging to be let go. |
| 883–906, `RestoreAxisCVar` and the `OnShow`/`OnHide` hooks | Switches `GamePadStickAxisButtons` on with the wheel and restores the saved value on close or at the next login. It verifies each write by reading it back, retries a refused restore, and switches the setting off early when a wheel loses its input in combat. |

The art and masks are client assets referenced by their stock atlas names and
texture path. DeckCentered does not load either ImprovedForever addon.

### Item classification lineage

`QuickWheelItems.lua` adapts two MIT-licensed addons. Their notices are
packaged beside the TOC: [Controller Companion](DeckCentered/CONTROLLERCOMPANION-MIT.txt)
(fitzsimmons6) and [Easy Controller](DeckCentered/EASYCONTROLLER-MIT.txt)
(moust4ki).

| Installed source | DeckCentered adaptation |
| --- | --- |
| Controller Companion 2.1.0, `Consumables.lua` | Bandages by the item's spell name or subclass, elixirs, flasks and scrolls by subclass, and ranking by item level. Food and drink go by the food and drink spells, else by what the use text says it restores, not by the subclass alone. A potion that restores neither health nor mana is left out instead of counting as a health potion, health wins when both are named, and each kind has one fixed slot instead of a page of its own. ID lists add what no text tells, and rank last what works only in some places. |
| Controller Companion 2.1.0, `QuestItems.lua` | The bag's quest flag or the quest item class with an item spell, and the items quests in the log name through `GetQuestLogSpecialItemInfo`. Quest starters stay out. |
| Easy Controller 1.31.0, `ConsumableWheel.lua` | The healthstone and mana gem IDs, and recognizing buff food by the client's name of the Well Fed spell in its tooltip. |

ControllerForever's license forbids copying, so it served only for comparison.

### Wheel API evidence

Installed executable: Forever **1.60.1 (71619)**, Interface **16001** (reported
by `tools/forever-source.ps1`). Queried WowAddons API index: **1.60.1 (71619)**,
source **2026-12-22**. Matched game UI revision:
[`2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac).
The files cited below are unchanged from 71542.
`tools/forever-source.ps1` also checks the secure templates and restricted
methods the combat-safe wheels rely on.

- `C_GamePad.GetDeviceMappedState` may return nil. `GamePadMappedState` has a
  `sticks` array; `GamePadStick` has `x` and `y`. `C_GamePad.StickIndexToConfigName`
  uses a zero-based index. `Blizzard_GamepadSharedUtility/InputBindingStack/InputAxisBinding.lua:4–18`
  confirms the mapping to the one-based state and `Camera` stick name.
- `Blizzard_Gamepad/Bindings.xml:10–26` uses `runOnUp="true"` and `keystate`
  for press/release. The installed ImprovedForever binding file demonstrates
  an addon entry in `ADDONS`. DeckCentered does not assign a default key.
- `Blizzard_GamepadActionBars/ActionBarButton.lua:1055–1063,1111–1130` runs
  the native slot action on physical down. `Blizzard_ChatFrameBase/Shared/SlashCommands.lua:726–743`
  resolves the named button and defaults the synthetic click's `down` argument
  to false. `SimpleButtonAPI:Click` accepts the supplied button identifier and
  does not depend on physical click registration. The secure launchers act on
  that synthetic up edge for `Macro`, and on the press for a key.
- A binding's script is ordinary code and cannot open a wheel in combat, so
  `QuickWheel.lua` routes the keys assigned to `DECKCENTERED_CUSTOM_WHEEL` to
  the secure launcher with override bindings, refreshed outside combat.
- The Quick wheel was first called the Custom wheel. Two names keep that word,
  because players stored them: the binding `DECKCENTERED_CUSTOM_WHEEL`, since a
  renamed binding would drop the assigned key, and the second launcher
  `DeckCenteredCustomWheelLauncher`, since macros click it.
- The index lists `SetOverrideBindingClick`, `GetBindingAction`,
  `GetBindingKey`, `ClearOverrideBindings`, `RegisterAttributeDriver`, and
  `InCombatLockdown` as runtime globals. The wheels share
  `BindingOwner.lua`'s secure state driver to clear overrides at combat entry;
  `Blizzard_RestrictedAddOnEnvironment/SecureStateDriver.lua:8` and
  `RestrictedFrames.lua:537–562` contain the matching source.
- The index documents gamepad disconnect/configuration and activity events,
  combat entry, world entry, logout and scale/size events. DeckCentered also
  observes `Gamepad.ShowMainMenu`, `MenuProxy.OnShow` and
  `Gamepad.RefreshFrameFocus` using the existing focus conventions.
  Mouse or interface-style activity alone does not close the wheel; the
  open session samples its original controller by ID until the controller's
  mapped state is unavailable or another cancellation condition is met.
- `WheelInput.xml` declares the propagation flags for two normally hidden
  frames. `Blizzard_SharedXML/UI.xsd:446,837–844` defines the stick script and
  the frame attributes; `InputBindingStack/InputAxisBinding.lua:31–57` shows
  mapped `Movement` and `Camera` events. The wheel verifies registration
  and propagation at open, and doesn't call the protected `EnableGamePadStick`
  method. The selective capture behavior comes from an independent live
  canary on 71542; its event ordering isn't a documented API contract. The
  canary's source was not kept, so a new client build needs a new experiment.
  Polling by itself only reads the analog sample. Neither capture frame
  changes game settings or replaces native character movement.
- `Blizzard_Gamepad/UI/Radials/GamepadRadial.lua:996–1058` is a behavior
  reference for aiming and the two deadzones. The wheel does not call the
  native radial mixin or join the native focus stack.
- `Blizzard_Gamepad/UI/Radials/GamepadRadial.xml:119–123,152–155` places the
  radial artwork 312 `UIParent` units right and 10 up from screen center, and
  other addons may move it. Each fit, including every open, reads the current
  center of `GamepadRadial.Background`, converts it with effective scales and
  applies it to a separate, unscaled anchor, shifted inward only as far as
  the labels and header need. It only reads Blizzard's frame, and uses 312,10
  when the frame, texture or coordinates are unavailable or secret.
- `GamepadRadial.lua:1095–1115` hides unset segment frames, leaving the
  wheel background visible. `:78–107` applies disabled styling to occupied
  segments that have a disabled handler. DeckCentered follows the unset
  rendering, and for disabled entries that styling: desaturated icon, grey
  label and the wedge `gamepad-radial-menu-disabled`.

### The Party module's hook

Static evidence from the same revision:

- A gamepad slot runs `PressActionButton`, which calls `Click` on the way down
  and again on release, on the same button
  (`Blizzard_GamepadActionBars/MainActionBarFrame.lua`). Its action slot is the
  button's ID, with `actionpage` 1 (`ActionBarButton.lua`). A mouse click acts
  on release: `OnMouseDown` sets `clickedUsingMouse`, and only the handler
  behind `OnClick` (`TriggerSecureClick`) or a drag clears it. So the release
  of a taken press must reach that handler without acting. The hook marks the
  pressed button and answers its next release with the button name
  `deckparty`: `*type-deckparty` and `*typerelease-deckparty` are empty, which
  `SecureButton_GetModifiedAttribute` reads as no action
  (`SecureTemplates.lua`). A flyout acts on the way down only, and a wrap on
  `OnDragStart` drops the mark.
- `SecureHandlerWrapScript` runs a snippet before a protected button's click.
  Returning false stops the click, and returning a name replaces the button
  (`SecureHandlers.lua`, `Wrapped_Click`). It cannot wrap `OnMouseDown`, and
  snippets get no way to tell a mouse click from a gamepad press.
- Snippets have `GetActionInfo`, `PlayerInGroup`, `PlayerCanAttack` and
  `UnitPlayerOrPetInParty` (`RestrictedEnvironment.lua`), and
  `HANDLE:RunAttribute` runs another protected frame's snippet and returns its
  results (`RestrictedFrames.lua`).
- `UnitHealthPercent` returns a curve's result for the health percentage (0 to
  1), which may be secret, and `StatusBar:SetValue` accepts secret values from
  addon code. A step curve gives the radius a share's fill reaches, in 25 steps
  of 4% health, so `WheelRing.lua` passes the result on without reading health.
  See [the party fill](#the-party-fill-and-its-cost). `UnitClass` may return
  secret values or nothing.
- `C_Spell.IsSpellInRange` documents nil for an invalid check, such as a
  missing or invalid target. The player is no valid target for a resurrection,
  so the Party module names those, the dispels and the spells for other members only.

One party fight on 71619 showed that the wrap takes on the 28 pageable buttons
and stops presses without a logged error, and that the health bars the wheel
had then followed secret values. The fill that replaced them has not been tried
in the client. It did not cover the wheel itself on those presses. The installed wheel
was later tried on those presses; see the change's `design.md`.

A party wheel's spell icon uses the art of a round gamepad action button
(`Blizzard_GamepadActionBars`): the `CircleMask` of `ActionBarButton.xml`, 3 units
inside the button, and the `gamepad-actionbar-circleslot-border-normal` rim that
`ActionBarButton.lua` stretches over the whole button, which is 38 units expanded
(`ActionBarStyles.lua`). No file is copied.

The stock ring atlas `gamepad-radial-menu-wheelbg` has its eight spokes baked
in (`Blizzard_Gamepad/UI/Radials/GamepadRadial.xml`), so a party wheel draws it
in sectors with one spoke per share (`WheelRing.lua`, the change's `design.md`).
`SetVertexOffset`, `SetTexCoord`, `SetSnapToPixelGrid` and
`SetTexelSnappingBias` are in `SimpleTextureBaseAPIDocumentation.lua`,
`GetAtlasInfo` and its fields in `TextureUtilsDocumentation.lua`. The
eight-value `SetTexCoord` is not documented there; Blizzard calls it in
`Blizzard_FrameXML/EquipmentFlyout.lua`.

Textures with moved corners get hard edges, so the health fill is drawn from
soft-edged pictures in `DeckCentered/Art`: a share shape per party size, turned
with `SetRotation`, tinted with `SetVertexColor` and cut at its health by a
circle mask (`CreateMaskTexture`, `AddMaskTexture`). `tools/wheel-art.lua`
writes them from the constants in `WheelRing.lua`; run it from the repository
root after changing those, and `tests/wheel_art.lua` checks the files. The aimed
share's inner border is the stock `gamepad-radial-menu-selected` art, cut into
turned pieces like the ring, masked to everything but that share so its inner
tint stays off the fill.

### The party fill and its cost

Never stack hidden layers to show one of many states. Until 2026-12-28 each
share held 25 full 512-unit pictures, each with its own mask, of which health
showed one by alpha: 125 masked pictures, about 33 screens' worth of area at
Steam Deck size, for a five-person wheel. The player reported very low frame
rates while it was open. Now each share is one picture and one mask. Four
unseen status bars hold the health radius, and the mask's sides are anchored to
the ends of their fills, so the game sizes a mask from a restricted value.
ControllerForever's party wheel uses the same technique in the Forever client,
and Blizzard anchors a mask to a status bar's fill
(`Blizzard_UIWidgetTemplateFillUpFrames.lua`). That this caused the low frame rate
is inferred from the drawn layers, not measured in the client.

While nothing can be cast, an open wheel does no work per frame for what an
event or attribute already reports: `SecureWheel.lua` looks at the controller
ten times a second, as each `C_GamePad.GetDeviceMappedState` call returns a new
table. While a pick is armed it looks every frame, and once more on the
direction press itself. A controller or mapping can change with no event, and
the release must not cast then, so do not slow this check.
`tests/wheel_budget.lua` holds the idle and armed budgets apart; raise one only
with a measured reason.

## Check the checkout

From the repository root with Windows PowerShell 5.1+, Lua 5.1 (`lua` and
`luac` on PATH) and the WowAddons CLI for full coverage:

```powershell
powershell -NoProfile -File tools/check.ps1
```

The script runs `luac -p` and each `tests/*.lua`
in separate processes at the same time, so tests must not write shared files.
Then it runs the advisory lint check. It checks all
manifests in `tools/packages.ps1` and copies their files, including unlisted
sidecars such as `Bindings.xml` and MIT notices, into temporary addon folders.
It runs `wowaddons check --json` with `WOWADDONS_DIR` pointing to a copy of this
project's installed addons and again to the isolated packages, then
`wowaddons try <package> --json` for every package there. Other installed addons
are not scanned; run `wowaddons check` for those. Report both scopes. Report
project addon findings and unexpected process failures separately, even if the isolated run
passes. Exit `0` means checkout success, `1`
a failed check and `2` incomplete coverage. This does not deploy to the game.
[GitHub Actions](.github/workflows/lua.yml) runs only the syntax check and tests; it does not replace this script.

## Verify in game

1. One deployment owner deploys after each relevant change:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .openchamber/copy-to-forever.ps1 -WhatIf
   powershell -NoProfile -ExecutionPolicy Bypass -File .openchamber/copy-to-forever.ps1
   ```

   This updates DeckCentered and every other package already installed, and
   deletes files those packages do not contain. Install another package with
   `-Command "& .openchamber/copy-to-forever.ps1 -Package DeckCentered,DeckClock"`;
   settings or registration changes need DeckClock. Modules need DeckCentered. Ask the player to restart
   the client for new folders or files, or `/reload` for edits.
2. Follow the [clock test](README.md#try-the-optional-clock) for providers.
   Check both load orders and each addon alone; mark any simulation-only case.
   For controller changes use the [Steam Deck checks](.opencode/skills/wow-controller-style/references/steam-deck-acceptance.md).
   Close `/dc`, change interaction targets and loot before the saving reload.
3. After reproducing, ask the player to `/reload` again to save the session.
   The app's CLI is usually not on PATH; use
   `"$env:LOCALAPPDATA\WowAddons\WowAddons.exe"` wherever these docs say
   `wowaddons`, and pipe it to `Out-String` in PowerShell so it waits.
   Run `wowaddons errors DeckCentered --json` and, if involved,
   `wowaddons errors DeckClock --json`. Compare `saved_seconds_ago` with the
   reload time and prior capture. Report missing or stale evidence as
   inconclusive. Record player observations separately: an empty capture
   cannot establish correct input or taint safety.
