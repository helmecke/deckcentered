# controller-wheel Specification

## Purpose

Let independent addons use a shared controller wheel and opt their windows into a common launcher. DeckCentered provides presentation and input while addons own their actions and windows.

## Requirements

### Requirement: Addons can open their own wheels

DeckCentered SHALL expose a public method any addon can use to open a wheel with a title, named page groups and ordered entries. Each entry SHALL supply a display title, an icon and a Lua callback that runs under normal WoW restrictions. Using the method SHALL require no Custom registration. The API SHALL NOT provide dedicated spell, item or macro actions.

#### Scenario: An independent addon opens a wheel
- **WHEN** an independent addon opens an eligible wheel with two named groups and ordered entries
- **THEN** DeckCentered renders the supplied wheel, group title, entry titles and icons and preserves the supplied group and entry order
- **AND** opening it does not add any entries to Custom

#### Scenario: An invalid request
- **WHEN** an addon submits malformed wheel data, such as an entry without a callback
- **THEN** the API rejects the request without altering the current wheel or its controls

### Requirement: Native radial position

DeckCentered SHALL place every shared wheel's artwork at Blizzard's Forever 71542 main gamepad radial position, 312 `UIParent` units right and 10 units up from the center. Responsive scaling SHALL leave that offset intact unless the scaled layout needs an inward shift to fit on-screen.

#### Scenario: The native position fits
- **WHEN** Custom or an addon wheel opens and its full layout fits at the native radial position
- **THEN** the artwork center stays at that position, including on Steam Deck

#### Scenario: The native position would clip
- **WHEN** the display size or UI scale would place part of the layout beyond an edge
- **THEN** the wheel scales and moves inward only as needed to fit, and returns to the native position when it fits again

### Requirement: Ring layout and pagination

DeckCentered SHALL render an ImprovedForever-style ring with eight slots per page. It SHALL split each named group into pages without moving entries into a different group and SHALL provide controller shoulder-button paging. Unset slots SHALL show only the wheel background, without an icon, label, selection highlight, or disabled fill.

#### Scenario: A group overflows
- **WHEN** the first named group has ten entries and is followed by a second group with one entry
- **THEN** the first page contains the first eight entries, the second has the remaining two under the same group name, and the next page starts the second group
- **AND** the shoulders move between pages, with the current group and page visible

#### Scenario: An occupied slot becomes unset when paging
- **WHEN** the player pages to a page where a previously occupied slot is unset
- **THEN** the slot shows only the wheel background, with no artwork or text left over from the prior page
- **AND** if the whole page is empty, the wheel still shows its empty message

### Requirement: Right stick selects and commits

DeckCentered SHALL select entries only with the controller right stick. A right-stick aim followed by its return to center SHALL activate the selected entry once. Releasing the button that opened the wheel SHALL NOT activate it. DeckCentered SHALL close the wheel and release its controls before invoking the callback.

#### Scenario: Aim and return to center
- **WHEN** the player opens a wheel, aims at an occupied slot and returns the right stick to center
- **THEN** the wheel closes, releases its controls, and invokes that slot's callback exactly once
- **AND** subsequent centered samples have no effect

#### Scenario: No valid selection
- **WHEN** the player presses and releases the launcher without aiming, or aims at an empty slot and returns to center
- **THEN** no callback runs and the wheel remains open

#### Scenario: Callback fails
- **WHEN** the selected callback raises an error
- **THEN** the wheel remains closed with its controls released and another wheel can be opened on a later eligible request

### Requirement: Mouse and movement input while a wheel is open

DeckCentered SHALL leave the wheel open on ordinary mouse movement and preserve the left stick's normal character movement while the wheel is open. Neither input SHALL select or activate a wheel entry. Aiming with the right stick SHALL NOT visibly rotate the gameplay camera. Combat and UI focus changes still follow the wheel's cancellation rules.

#### Scenario: Move the mouse
- **WHEN** the player moves the mouse while a wheel is open without changing UI focus
- **THEN** the wheel stays open and mouse movement neither selects an entry nor invokes a callback

#### Scenario: Move the character
- **WHEN** the player moves the left stick during otherwise eligible gameplay with a wheel open
- **THEN** the character can still move normally and the wheel stays open
- **AND** left-stick movement neither selects an entry nor invokes a callback

#### Scenario: Walk and aim together
- **WHEN** the player keeps walking with the left stick while aiming at a wheel entry with the right stick
- **THEN** the character continues moving and the gameplay camera does not turn with the right stick
- **AND** returning the right stick to center commits the selected entry once

### Requirement: Cancellation and input cleanup

DeckCentered SHALL cancel a wheel on B, either Custom launcher while a wheel is open, or loss of eligible controller input. It SHALL release temporary input ownership on close, interruption or reload and SHALL NOT change saved bindings. It SHALL preserve native single-Menu handling and DeckCentered's eligible Menu double tap.

#### Scenario: Cancel while aimed
- **WHEN** a player aims at an entry and presses B or the Custom launcher binding before returning the stick to center
- **THEN** the wheel closes and returning the stick to center does not invoke the callback

#### Scenario: Focus changes or UI reloads
- **WHEN** a higher-priority UI takes input focus, the controller disconnects or the UI reloads while the wheel is open
- **THEN** no wheel callback runs and the temporary wheel controls and selection do not persist

#### Scenario: Disconnect reports a neutral stick
- **WHEN** disconnecting the opening controller while aimed produces a neutral sample before the disconnect notification
- **THEN** DeckCentered does not treat the first neutral sample alone as an intentional release
- **AND** a disconnect notification or loss of the opening device before confirmation discards the pending selection without invoking it

#### Scenario: Existing Menu interaction
- **WHEN** the player presses Menu from normal gameplay with the wheel closed
- **THEN** a single press reaches WoW normally and an eligible double tap still opens the DeckCentered settings window

### Requirement: Combat blocks wheels

DeckCentered SHALL reject wheel open requests during combat, cancel any open wheel when combat begins and never invoke wheel callbacks in combat.

#### Scenario: Combat starts while aiming
- **WHEN** combat begins between an aim and its return to center
- **THEN** the wheel closes, releases its temporary controls and never invokes the selection, even after combat ends

#### Scenario: Attempt to open in combat
- **WHEN** the player presses the Custom launcher or an addon requests a wheel during combat
- **THEN** no wheel opens and the request is not replayed after combat

### Requirement: Custom shows only registered addon windows

DeckCentered SHALL ship a single built-in wheel named Custom through its public wheel API. A separate public registry SHALL accept opt-in window entries with a unique ID, display title, icon and open callback. Custom SHALL automatically offer only registered windows, alphabetically by title, and SHALL show an empty message when none are registered.

#### Scenario: Two addons opt in
- **WHEN** two independent addons register windows in reverse alphabetical order and the player next opens Custom without configuring its contents
- **THEN** both windows appear once in alphabetical order
- **AND** selecting one opens just that addon's registered window

#### Scenario: The registry is empty
- **WHEN** no addon has registered a window and the player opens Custom
- **THEN** Custom tells the player no addon windows are registered and offers no actions

### Requirement: Player-assigned Custom launcher

DeckCentered SHALL expose Custom through a WoW binding that starts unbound and that the player can assign to a keyboard or controller control. Pressing the assigned binding in eligible gameplay SHALL open Custom without waiting for button release. The binding SHALL NOT add keyboard or mouse selection.

#### Scenario: Assign either type of control
- **WHEN** the player assigns a keyboard key or controller button through WoW and presses it with a controller available for selection
- **THEN** Custom opens on the press and selection remains controller-only

#### Scenario: No player assignment
- **WHEN** the player has not assigned the binding
- **THEN** no keyboard or controller control is reserved for Custom by default

### Requirement: Optional crossbar Custom launcher

DeckCentered SHALL expose a named click target for a player-created macro placed in a native gamepad crossbar slot. This launcher SHALL use the same wheel, controller eligibility, combat and focus rules as the WoW binding. DeckCentered SHALL NOT create or modify any macro, action-bar slot, or saved binding.

#### Scenario: Activate and release a crossbar slot
- **WHEN** the player activates the slot containing the Custom launcher macro during eligible gameplay
- **THEN** Custom opens once on the native slot activation
- **AND** releasing the physical control neither toggles the wheel nor activates an entry
- **AND** a later activation of either launcher cancels the open wheel

#### Scenario: Crossbar launch is ineligible
- **WHEN** the slot is activated in combat, while another UI owns input, or without a usable controller
- **THEN** no wheel opens and the request is not replayed later
