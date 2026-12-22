# Design

## Context

`SettingsRegistry.lua` publishes the `DeckCentered` table and keeps provider data private. `SettingsInput.lua` handles temporary controller controls and native-focus checks; `MenuDoubleTap.lua` observes the native Menu gesture without owning its binding. The wheel extends the existing public table and must coexist with those input paths. See [proposal.md](proposal.md) and the [wheel spec](specs/controller-wheel/spec.md) for scope and behavior.

The installed Forever client is `1.60.1 (71542)`, Interface `16001`. `tools/forever-source.ps1` resolved UI source revision `d3c9f5a2632e742b0314bd01ac547abf30d4b8f5`. `Blizzard_Gamepad/UI/Radials/GamepadRadial.lua:996–1058` confirms the native radial begins selection past an outer threshold and triggers when the stick crosses the inner deadzone. This is behavioral reference evidence; the wheel will not call or depend on Blizzard's internal radial mixin.

## Goals / Non-Goals

**Goals**

- Own wheel layout and input centrally while addon callbacks and windows remain addon-owned.
- Exercise the same public path from Custom and at least one independent addon. Keep ordinary wheel contents separate from the window registry.
- Reuse compatible upstream code directly and preserve its license and source lineage.

**Non-Goals**

- A player wheel editor, more built-in wheels, discovery of other addons' windows, or dedicated spell, item or macro support.
- Secure action dispatch or protected operations beyond what ordinary Lua callbacks are permitted to do.

## Decisions

### Confirmed choices and revisions

| Topic | Authority and decision history | Reason and conditions |
| --- | --- | --- |
| Ownership | A separate addon and an embedded implementation were considered initially. The user selected a public API in DeckCentered core, superseding the separate-addon approach. | Any addon can use one core-owned renderer, placement and controller interaction without taking a dependency on a second wheel addon. |
| Built-in consumer | The user chose one built-in wheel, then chose **Custom**. The initial Custom parity direction included multiple editable wheels; the user superseded it with automatic, windows-only contents from a separate public opt-in registry. | Custom is a ready-to-use launcher for registered addon windows, alphabetized and with an empty message. Registration is sufficient; there is no player editor or setup of individual entries. |
| Wheel data | The user chose addon-supplied Lua callbacks and named page groups, then confirmed the defaults. | Callers control content and order. The core paginates it and only invokes ordinary permitted Lua; dedicated spell, item and macro models are outside scope. |
| Binding | The user chose an unbound launcher that the player assigns in WoW to a keyboard key or controller button. | Opening can be assigned without taking an existing control by default. The existing Menu double tap stays available. |
| Crossbar launcher | The user approved an optional player-placed launcher like ImprovedForever's alongside the original unbound WoW binding. | A player-created `/click` macro can occupy a native crossbar slot without DeckCentered taking over the D-pad or editing macros, bars, or bindings. Both launchers use the same wheel and eligibility rules. |
| Commit gesture | The user initially selected “Hold, aim and release,” with the condition “mimic blizzard wheel behavior.” After inspection distinguished release of the launcher from release of the stick, the user explicitly chose “Release the stick,” superseding the earlier gesture wording. | Press opens. Aim with the right stick. Return the stick to center to activate. Releasing the launcher button alone does nothing. |
| Presentation and navigation | The user chose ImprovedForever visuals, close to Blizzard's wheel, and controller-only selection; the user confirmed eight slots per page, group overflow, and shoulders for paging. | Keeps the ring familiar and legible on Steam Deck, and keeps controller controls consistent across addon wheels. A keyboard binding is an opener only. |
| Wheel placement | The user superseded centered placement: every shared wheel should match Blizzard's main gamepad radial artwork center. Forever 71542 `GamepadRadial.xml:119–123,152–155` puts the frame 312 UI units right and the artwork 10 units up. | Keep that position in `UIParent` units as artwork scales. Move inward only when the scaled layout, including its labels and prompts, would clip. |
| Unset slot art | Blizzard distinguishes dark unset slices from disabled entries such as Legacy. ImprovedForever uses Blizzard's disabled fill for empty slots; the user chose native unset rendering instead. | Leave the dark wheel background visible, with no icon, label or disabled fill for unset slots. Keep empty pages nonselectable and retain their message. Disabled entries are outside this API. |
| Movement with a wheel open | Ordinary mouse movement leaves the wheel open, the left stick keeps moving the character, and right-stick aim does not visibly move the camera. | Neither movement input selects or commits a wheel entry. Preserve right-stick aiming and the existing focus and combat rules without replacing native movement or changing settings. |
| Cancellation and combat | The user confirmed the defaults: B or the launcher cancels, the wheel closes before calling the selection, opens are blocked in combat and entering combat cancels a visible wheel. | Releases temporary controls before another addon window takes focus and avoids attempting protected actions or leaving stale input. |
| Code reuse | The user explicitly asked to “Copy as much code as possible” and supplied the [upstream MIT license](https://github.com/markgravity/ImprovedForever/blob/main/LICENSE). The installed source is `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\ImprovedForever_Wheel`, version `0.13.4`; its `LICENSE` agrees with upstream (`Copyright (c) 2026 markg`). | Directly reuse as much compatible code as possible. Preserve the MIT copyright and permission notice, identify imported code and its source, and justify deviations. Neither ImprovedForever nor ImprovedForever_Wheel is a runtime dependency. |
| Planning delivery | The user confirmed recording the choices in an OpenSpec change and keeping the work in a separate worktree. | This capture keeps the original checkout and its local changes intact. |

### Implementation choices

- **Public surface.** Extend the existing global after `SettingsRegistry.lua` initializes it. Use two versioned methods, proposed as `DeckCentered:OpenWheel(spec)` and `DeckCentered:RegisterWindow(spec)`, with `true` on success and `false, reason` for rejection, following the settings contract. The wheel takes `version`, `title` and a dense list of `groups`, each with `title` and ordered `entries` of `{ title, icon, activate }`. A window registration takes `{ version, id, title, icon, open }`. Validate before changing state and snapshot accepted fields; reject duplicate registry IDs without changing their first registration. An addon does not register to open its own wheel. Examples should feature-detect the methods and follow DeckClock's optional integration and late-load pattern.
- **One renderer and input owner.** Flatten the groups into pages in caller order, carrying each group's name and within-group page number. Rebuild Custom's input from the registry on open, sorting by title with an ID tie-break, and pass it through `OpenWheel`. Support a nonselectable empty page and caller-supplied empty text through the same wheel descriptor, so Custom needs no special rendering path. Reuse compatible pieces of ImprovedForever_Wheel `Ring.lua` directly, starting with the wheel art, atlas fallback, slot layout, highlight, labels and prompt layout, and selection geometry where compatible. Keep the upstream geometry but ensure unoccupied slots cannot commit. Use DeckCentered's labels and available gamepad glyphs or text fallbacks.
- **Responsive wheel position.** Anchor the artwork through an unscaled child of `UIParent` so the ring's scale cannot change its offset. Fit the full layout, including the space above for the header and below for the footer, and clamp only the artwork offset that would overflow an edge. Recompute on open and on display-size or UI-scale changes.
- **Bring along only compatible dependencies.** Trace `Ring.lua` ranges and symbols and try direct reuse before replacing code. Adapt the parts tied to the ImprovedForever namespace, settings, asset paths or load order. Do not copy upstream secure spell/item dispatch, editable wheels, combo binding suppression, or dependencies on ImprovedForever's DB, crossbar, vibration or global CVar changes. They serve different behavior or conflict with local input ownership. Keep a source-to-destination record of copied and adapted blocks, plus reasons for replacing or excluding candidate blocks; distribute the full MIT notice with packaged copies.
- **Gesture and lifecycle.** Use a fresh neutral-to-aim-to-neutral transition in the wheel session, with separate aim and center thresholds. On page change or opening with a deflected stick, require a fresh aim from center so paging cannot fire a stale selection. On commit, snapshot the callback, recheck eligibility, clear the session and release input before running it through the normal addon error path. Hide and dispose through the same cleanup path on a cancel or input interruption; never replay an interrupted action. Observe focus and combat using the existing DeckCentered controls patterns where applicable, with one active DeckCentered controller input owner and no native focus-stack registration. Reuse the repository's combat override cleanup pattern if using temporary override bindings. Keep the WoW binding player-owned, and distinguish a fresh press from repeat or release.
- **Disconnect during recenter.** A first neutral sample leaves the selection pending until the next regular stick poll, giving the disconnect event a chance to cancel. Confirmation requires that the opening device ID is still listed, supplies a centered mapped stick at the same camera index, and the wheel still owns eligible input. Paging and interruptions discard pending selection. Forever 71542 documents a synchronous `GAME_PAD_DISCONNECTED` event with no payload, but does not specify when it occurs relative to mapped-state updates.
- **Input activity and selective camera capture.** Keep reading the opening controller's mapped right stick when input activity or interface style changes. A propagating frame observes stick events. A non-propagating frame is shown for a candidate `Camera` event after a non-neutral `Right` sample and any observed left-stick `Movement` has passed. Frame boundaries discard incomplete sequences. Unmatched events reach native input; unexpected events delivered to the capture frame close the wheel and release input. The client does not document the event order. Both frames hide with the wheel when its mapped state is unavailable, another UI takes focus, combat begins, or the controller disconnects. No CVar changes, remapping, or native focus-stack registration.
- **Crossbar click.** Adapt the named, off-screen button and `Macro` click identifier from ImprovedForever_Wheel `Ring.lua:171–175, 383–406` and ImprovedForever `Native.lua:132–136`. Offer `/click DeckCenteredCustomWheelLauncher Macro` on a plain button with no secure action attributes. The native crossbar runs its slot on physical down; its macro sends one synthetic up click. Accept only that synthetic edge and use the same toggle as the unbound key. The existing wheel guard still rejects openings in combat or while another UI owns input. Do not copy upstream macro creation, placement, secure action dispatch, or crossbar overrides.

## Risks / Trade-offs

- Binding routing, right-stick capture and focus arbitration vary with input context. Keep overrides session-local and release them on close or interruption; use regressions to exercise input routing and cleanup.
- Aiming while pages change can trigger an entry the player did not select → Clear the highlight and require a new aim before activation.
- A callback can throw or immediately open another window → Finish cleanup before invoking it, and verify a failure leaves wheel controls usable on the next open.
- Upstream helpers mix graphics and gameplay action handling → Track reuse at block level and verify the resulting package with ImprovedForever disabled or absent.

## Migration Plan

No player-data migration is needed. Ship the launcher unbound; opted-in addons register again when loaded. Update the addon package to include its binding definition, wheel files and applicable MIT notice. On rollback, restore the former package and reload; the Custom action is no longer available and optional callers continue to work without the new methods.

## Assumptions

- The illustrative fields and method names above are implementation choices; the confirmed behavior is the public capability described by the spec. A wheel and its registration data are session-local; WoW manages the player's binding.
- The launch environment has a usable controller even when the opener is a keyboard key. A missing controller is treated as ineligible rather than opening a wheel the player cannot select from.
- Source traces and Lua simulations do not establish client input ordering or taint behavior.
