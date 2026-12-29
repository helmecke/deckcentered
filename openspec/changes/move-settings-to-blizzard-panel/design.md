# Design

## Context

See proposal.md for the motivation. `SettingsRegistry.lua` validates providers and turns their items into label-and-activate rows, which `SettingsWindow.lua` draws and `SettingsInput.lua` makes navigable. `DeckCentered.lua` registers one canvas page with a button that opens the window.

The facts below come from reading `Gethe/wow-ui-source` at `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac` (Forever 1.60.1, 71619). Nothing was observed in the client.

- `Settings.RegisterVerticalLayoutCategory` and `...Subcategory` pages hold checkbox, slider, dropdown and button elements that set up their own controller navigation and prompts in `Blizzard_SettingControls.lua`. Canvas pages, which Questie uses, only host a frame.
- On a selected slider, D-pad left and right each call `OnStepperClicked` once per press. No hold-to-repeat was found.
- `SetParentInitializer(parent, predicate)` indents an element. A false predicate greys it out and makes controller navigation skip it. The element re-evaluates only when its direct parent's setting reports a change.
- `AddShownPredicate` hides elements. Blizzard uses it mostly for unavailable features; one dependent slider (gamepad follow camera pitch) is hidden this way.
- A proxy setting compares `getValue()` with the new value, calls `setValue` only on a difference, then shows the requested value. `NotifyUpdate()` makes it show the actual value.
- `SetValueToDefault` does nothing for a setting registered without a default.
- `Settings.OpenToCategory(id)` calls the restricted `C_SettingsUtil.OpenSettingsPanel`. `UIParentPanelManager` refuses addon calls that show panels in combat.
- Closing the panel through its close path opens the game menu.

## Goals / Non-Goals

**Goals:**
- Let Blizzard's panel own layout, input, scrolling and search.
- Keep validation, atomic registration and provider-owned storage as they are.
- Keep the public contract at version 1.

**Non-Goals:**
- Color pickers, key bindings, text fields or custom controls for providers.
- Live updates of an open page when a preference changes elsewhere.
- A replacement gamepad shortcut to the settings.
- Changing where or how modules save their preferences.

## Decisions

### Decided by the user (intent grounding, 2026-12-29)

1. **Move the options into Blizzard Settings, organized like Questie, with checkboxes, dropdowns and sliders.** This is the original request.
2. **Remove the window and both gamepad shortcuts**, with their switches. `/dc` stays. The user chose this over the recommended alternative of pointing the shortcuts at the new page, and over keeping the window. It supersedes the gesture, wheel entry and window decisions of `add-controller-settings-registry` and `open-settings-on-menu-double-tap`.
3. **One subpage per addon**, instead of pages by purpose or a single long page. This supersedes grouping by General, Display and Extensions.
4. **Sliders keep today's uneven steps.** With one step per press, the inset slider takes about 10 presses end to end and the offset slider about 24. Even 8 px steps would take 32 and 128. Values between steps cannot be chosen.
5. **Providers can register sliders and dropdowns now**, rather than waiting for a first consumer.
6. **The main page holds a short introduction only.** Every option, on/off switches included, is on its addon's subpage.
7. **The party frame layout is a Row/Column dropdown**, not a checkbox.
8. **Options without effect are "context aware", as Blizzard does it.** The user gave this as a note instead of picking an option. Blizzard's usual pattern, indenting and greying out, was then presented with the list of affected options, and the user confirmed the plan containing it.

### Technical decisions

**Native vertical lists, not canvases.** Questie's structure is copied, not its drawing. A canvas would need our own controls and navigation again, which is what this change removes.

**The main page is a vertical list too.** It contains one text element from a small XML template of ours. The list header keeps its Defaults button, which gives controller focus a target. On a canvas page the panel's focus code would look for controls in the hidden list.

**One private presenter.** A new `SettingsPages.lua` owns every call into `Settings`. `SettingsRegistry.lua` keeps validation and produces descriptions of controls (kind, label, tooltip, get, set, default, parent) instead of rows. Tests can check the registry without the native API and the presenter against a mock. Pages are created at the core's `ADDON_LOADED`; providers registering earlier are queued, later ones get their page at once.

**Proxy settings throughout.** Providers own their storage, so `RegisterAddOnSetting`, which writes to a table itself, does not fit. Variable names are `DeckCentered.<provider>.<item>[.<field>]`. The dot cannot occur in an ID, so names cannot collide.

**Every write ends in a refresh.** After a `set`, the presenter calls `NotifyUpdate()` on all settings of that provider's page, guarded against re-entry. This covers an anchor change resetting the insets, a reset button, a provider refusing a value, and dependencies more than one level deep, which the native parent mechanism would miss. The refresh runs one frame later through `C_Timer.After(0)`: a setting reports the requested value after its setter returns (`SettingMixin:ApplyValue`), which would overwrite a refresh made inside the setter. Writes arriving during the refresh are a control repeating what it was shown and are ignored.

**Uneven steps as slider positions.** The slider runs over positions in the ordered step list; the label shows the px value. The provider's own default is merged into the list, because a default such as 220 px is not one of the steps and must be reachable by Defaults. A saved value between two steps maps to a fractional position, so it is shown exactly and differs from every step. On a move, the position is rounded toward the old one: down when moving up, up when moving down. That yields the nearest step in the direction of movement. Nothing is written until the player moves the slider.

Provider sliders run over positions too, with their values from `min` to `max` as the step list, so decimal steps reach `set` without binary noise and a default between two steps stays reachable. Positions are compared with a tolerance of a few single-precision units, because a `Slider` reports single-precision numbers and a saved value may lie very close to a step. Blizzard disables an arrow within half a position of its end, so a value between an end and its neighbor sits just over half a position from that end, and a slider with a single interval uses two positions for it.

While the panel's Defaults run (`SettingsPanel:CheckIsSettingDefaults`, only read), a slider whose value is not the default reads as out of range, so that the panel writes, and the provider gets its default itself instead of the step next to a saved value beyond the range. The label reads the provider's value rather than the position. A saved value beyond the first or last step keeps the thumb on that end, and one step from there selects that step. `SetValue` on a slider is assumed not to snap to steps: `MinimalSliderMixin` only sets `SetObeyStepOnDrag`, which concerns mouse input.

**Defaults are stored as "no override".** If an edit leaves a placement or offset equal to its defaults, the host calls `set(nil)`.

**Declarative dependencies.** `parent` and `parentValue` name an earlier toggle or dropdown. A predicate callback would be more flexible, but it could not tell the panel what to indent under, and it would run provider code on every evaluation. Requiring an earlier item rules out cycles. The host adds one dependency itself: an inset depends on its axis not being centered. Under decision 8, two limits of Blizzard's panel are accepted: it indents one level only, so an option depending on a dependent option is not indented further, and a disabled reset button keeps a bright row label, because a button row greys its label only for kiosk mode (`SettingsButtonControlMixin:EvaluateState`).

**A checkbox hears only of changes.** `SettingsCheckboxControlMixin:SetValue` plays a sound, so the refresh notifies a checkbox only if its value differs from what its row showed, or if it has dependents and was greyed out or restored: they re-evaluate on its notification alone. The second case can make that parent sound once more. What a row showed cannot be learned from the getter, because a checkbox also reads its setting when it re-evaluates for its parent (`SettingsCheckboxControlMixin:EvaluateState`). The presenter therefore takes every checkbox's value and state before the first write or button press of a frame, uses the requested value for a written one and compares after the writes. Defaults write in no set order and can pass through a state in between, so after them every checkbox with dependents reports.

**Failures stay local.** Getters and setters keep running protected. Because a proxy setting must always return its declared type, a failed read returns the default or a neutral value, disables the control and explains this in the tooltip. A failing getter is reported once per option, a failing setter every time.

**`category` stays required but unused.** Dropping the check would let new addons register options that older hosts reject. `supportsControls` tells providers whether the new types are accepted; new optional fields on existing types are ignored by older hosts.

**Party Frames keeps its saved boolean.** The dropdown translates `vertical` to `"row"` and `"column"`, so nothing is migrated. If the installed core lacks `supportsControls`, the module registers the former switch, in line with its existing `supportsOffset` guard.

**Opening checks combat first.** `/dc` prints a localized message in combat and never defers the opening.

**Remove what only the window needed.** `SettingsWindow.lua`, `SettingsInput.lua`, `MenuDoubleTap.lua`, `NativeWheelSettings.lua`, `ns.AddFeature`, the `"window"` and `"gesture"` surfaces, `WatchSettingsBlockers` and unused labels go. `BindingOwner.lua`, `HookBlockers` and the rest of `InputState.lua` stay for the wheels. `DeckCenteredDB` stays, because `SecureWheel.lua` keeps the player's stick setting there until it is restored; only the two shortcut preferences are deleted from it.

### Assumptions

- Explanations are written in English and German for all options of our own modules and DeckClock.
- The order of subpages is left to the panel.

## Risks / Trade-offs

- [Controller focus, prompts and taint are known only from source] → Use only documented registration functions, never touch the panel's frames or focus, and offer the player in-game checks after the change.
- [Reaching the settings by controller takes more steps, and closing them leads to the game menu] → Accepted with decision 2; the README describes the path.
- [A step list with a merged default has one uneven extra step] → Accepted; the label always shows the px value.
- [Blizzard may change the settings API in a client update] → Only `SettingsPages.lua` depends on it. If a required function is missing, `RegisterSettings` still succeeds, modules keep running with saved values, and `/dc` says that settings are unavailable.
- [Players may miss the double tap] → Name the removal in the README.
- [A getter that starts failing while its page is open is greyed out only on reopening] → Accepted; writes over it are already refused.

## Migration Plan

Deploy the core and modules together with the deploy script, which also deletes removed files. Saved module preferences need no conversion. Returning to the previous version restores the window and its shortcuts; layouts and positions saved in between stay valid because their format does not change.
