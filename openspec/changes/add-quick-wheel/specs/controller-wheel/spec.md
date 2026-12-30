# Spec Delta

## ADDED Requirements

### Requirement: Disabled wheel entries

DeckCentered SHALL let addons mark any wheel entry or registered window as disabled. A disabled entry SHALL keep its slot, appear greyed out and never activate. DeckCentered SHALL NOT disable or hide entries on its own because of combat.

#### Scenario: Aim at a disabled entry
- **WHEN** the player aims at a disabled entry and returns the stick to center
- **THEN** nothing activates and the wheel stays open

#### Scenario: Quick wheel in combat
- **WHEN** the player opens the addon window page of the Quick wheel in combat with three registered windows, one disabled by its addon
- **THEN** all three keep their slots, one is greyed out and the other two can be picked

## MODIFIED Requirements

### Requirement: Addons can open their own wheels

DeckCentered SHALL expose a public method any addon can use to open a wheel with a title, named page groups and ordered entries. Each entry SHALL supply a display title, an icon and a Lua callback that runs under normal WoW restrictions. Using the method SHALL require no Quick wheel registration. This method SHALL NOT accept spell, item, macro or unit actions; those require a registered combat-safe wheel.

#### Scenario: An independent addon opens a wheel
- **WHEN** an independent addon opens an eligible wheel with two named groups and ordered entries
- **THEN** DeckCentered renders the supplied wheel, group title, entry titles and icons and preserves the supplied group and entry order
- **AND** opening it does not add any entries to the Quick wheel

#### Scenario: An invalid request
- **WHEN** an addon submits malformed wheel data, such as an entry without a callback
- **THEN** the API rejects the request without altering the current wheel or its controls

### Requirement: Native radial position

DeckCentered SHALL place every shared wheel's artwork where Blizzard's main gamepad radial artwork is when the wheel opens, even if another addon moved it, and SHALL only read that radial. Without a readable position it SHALL use the Forever 71619 default, 312 `UIParent` units right and 10 up from the center. Responsive scaling SHALL shift the wheel inward only as needed to fit on-screen.

#### Scenario: The native position fits
- **WHEN** the Quick wheel or an addon wheel opens and its full layout fits at the native radial position
- **THEN** the artwork center stays at that position, including on Steam Deck

#### Scenario: The native position would clip
- **WHEN** the display size or UI scale would place part of the layout beyond an edge
- **THEN** the wheel scales and moves inward only as needed to fit, and returns to the native position when it fits again

#### Scenario: Blizzard's radial was moved
- **WHEN** Blizzard's radial is moved, including to the center or left of it, and a wheel then opens, in or out of combat
- **THEN** the wheel's artwork center is at the new position, subject only to the inward shift needed to fit

#### Scenario: The native position is unavailable
- **WHEN** Blizzard's radial, its artwork or its position cannot be read
- **THEN** the wheel uses the default position

### Requirement: Ring layout and pagination
DeckCentered SHALL render an ImprovedForever-style ring with eight slots per page. It SHALL split each named group into pages without moving entries into a different group and SHALL provide controller shoulder-button paging. Unset slots SHALL show only the wheel background, without an icon, label, selection highlight, or disabled fill. Party wheels SHALL instead use one page of even shares.

#### Scenario: A group overflows
- **WHEN** the first named group has ten entries and is followed by a second group with one entry
- **THEN** the first page contains the first eight entries, the second has the remaining two under the same group name, and the next page starts the second group
- **AND** the shoulders move between pages, with the current group and page visible

#### Scenario: An occupied slot becomes unset when paging
- **WHEN** the player pages to a page where a previously occupied slot is unset
- **THEN** the slot shows only the wheel background, with no artwork or text left over from the prior page
- **AND** if the whole page is empty, the wheel still shows its empty message in the open middle

#### Scenario: Another wheel opens after a party wheel
- **WHEN** a party wheel with two shares closes and an ordinary, registered or Quick wheel opens
- **THEN** that wheel has its eight slots, with no shares or health fills left over

### Requirement: Cancellation and input cleanup

DeckCentered SHALL cancel a wheel on B, a press of the launcher that opened it, the opening of Blizzard's wheel, or loss of eligible controller input. It SHALL release temporary input ownership on close, interruption or reload and SHALL NOT change saved bindings. It SHALL preserve native Menu handling.

#### Scenario: Cancel while aimed
- **WHEN** a player aims at an entry and presses B or the launcher that opened the wheel before returning the stick to center
- **THEN** the wheel closes and returning the stick to center does not invoke the callback

#### Scenario: Focus changes or UI reloads
- **WHEN** a higher-priority UI takes input focus, the controller disconnects or the UI reloads while the wheel is open
- **THEN** no wheel callback or combat action runs and the temporary wheel controls and selection do not persist
- **AND** if another UI takes focus during combat, a combat-safe wheel becomes invisible, cannot pick and does not reappear when that UI closes

#### Scenario: Launch in combat while another UI owns input
- **WHEN** the player presses the launcher of a combat-safe wheel or the Quick wheel in combat while another UI owns input
- **THEN** nothing is drawn or picked, and the wheel does not appear or become usable when the other UI closes
- **AND** the buttons the wheel takes stay taken, with the stick setting off, until one press of B, the same launcher or Menu, or the end of the fight releases all of them and restores the player's value

#### Scenario: The controller mapping changes during combat
- **WHEN** the mapping loses or moves the right stick during combat
- **THEN** an open combat-safe wheel or the Quick wheel becomes invisible and cannot pick
- **AND** a launch is rejected like one made while another UI owns input: nothing is drawn or picked
- **AND** with the right stick mapped as before, or after the fight, a new launch works
- **AND** a stick release handled before the game reports the change MAY still pick the entry that was aimed at

#### Scenario: Launch outside combat while another UI owns input
- **WHEN** the player presses that launcher outside combat while another UI owns input
- **THEN** no control is captured

#### Scenario: A direction is held when the wheel becomes invisible
- **WHEN** a combat-safe wheel becomes invisible in combat while a stick direction is held, and that direction's release arrives at once, later or never
- **THEN** it picks nothing
- **AND** the pad's buttons, including B and Menu, do nothing until the wheel has dropped its aim, normally within about 0.4 seconds of the stick centering and longer in a stutter

#### Scenario: A release arrives long after the stick has rested
- **WHEN** a direction's release arrives after the stick has stayed centered for about 0.4 seconds
- **THEN** nothing is picked, and a new aim picks as usual

#### Scenario: The game refuses to switch the setting off for a hidden wheel
- **WHEN** a combat-safe wheel becomes invisible in combat and the game keeps the stick setting on
- **THEN** it still cannot pick
- **AND** from a stick direction's press until the wheel drops its aim, the pad's buttons, including B and Menu, do nothing; letting the stick rest frees them

#### Scenario: Disconnect reports a neutral stick
- **WHEN** disconnecting the opening controller while aimed at a callback entry produces a neutral sample before the disconnect notification
- **THEN** DeckCentered does not treat the first neutral sample alone as an intentional release
- **AND** a disconnect notification or loss of the opening device before confirmation discards the pending selection without invoking it

#### Scenario: Existing Menu interaction
- **WHEN** the player presses Menu once or repeatedly from normal gameplay with the wheel closed
- **THEN** every press reaches WoW normally

### Requirement: Only combat-safe wheels work in combat

DeckCentered SHALL let registered combat-safe wheels and the Quick wheel open, page, cancel and activate entries during combat. It SHALL reject every other wheel request during combat, cancel any other open wheel when combat begins and never invoke that wheel's callbacks in combat.

#### Scenario: Combat starts while aiming
- **WHEN** combat begins between an aim and its return to center on a wheel opened with the open method
- **THEN** the wheel closes, releases its temporary controls and never invokes the selection, even after combat ends

#### Scenario: Combat starts with a combat-safe wheel open
- **WHEN** combat begins while the player aims at an entry on a combat-safe wheel or the Quick wheel
- **THEN** the wheel stays open on the same page with the same aim
- **AND** returning the stick to center activates that entry once

#### Scenario: Open a combat-safe wheel in combat
- **WHEN** the player presses the launcher of a registered combat-safe wheel or the Quick wheel during combat
- **THEN** the wheel opens and accepts aiming, paging, cancellation and one pick

#### Scenario: Attempt to open in combat
- **WHEN** an addon requests a wheel through the open method during combat
- **THEN** no wheel opens and the request is not replayed after combat

### Requirement: Combat-safe wheel registration

DeckCentered SHALL expose a public method to register a combat-safe wheel under a unique ID and to replace its contents later. Each registered wheel SHALL have its own launcher that starts unbound and works from a player-assigned key binding or a player-created crossbar macro. Registration SHALL NOT add entries to the Quick wheel.

#### Scenario: Register and launch
- **WHEN** an addon registers a valid wheel outside combat and the player presses the launcher they assigned
- **THEN** the wheel opens with the registered groups and entries in order
- **AND** a further press of that launcher cancels it

#### Scenario: Invalid or duplicate registration
- **WHEN** an addon registers malformed data or an ID that is already registered
- **THEN** the method reports a reason and leaves existing wheels unchanged

### Requirement: One wheel at a time

DeckCentered SHALL keep at most one shared wheel open. Opening a different wheel SHALL cancel the open one without activating its selection. Opening Blizzard's wheel SHALL also cancel it.

#### Scenario: Open another DeckCentered wheel
- **WHEN** the player presses the launcher of a different wheel while one is open, in or out of combat
- **THEN** the open wheel is cancelled and the requested wheel opens with no aim, on its first page or on the page its launcher names

#### Scenario: The other wheel is not eligible
- **WHEN** a request for a different wheel is rejected while one is open
- **THEN** the open wheel stays open

#### Scenario: Open Blizzard's wheel outside combat
- **WHEN** the player presses Menu while a shared wheel is open outside combat
- **THEN** Blizzard's wheel opens and the shared wheel closes without a pick

### Requirement: Menu closes a combat-safe wheel in combat

While a combat-safe wheel or the Quick wheel is open in combat, the first Menu press SHALL only close that wheel and return all its controls. The next Menu press SHALL open Blizzard's wheel as usual. A shoulder or Menu key held when the wheel opens or the fight starts is taken only after its release, within about 0.2 seconds; until then its presses reach gameplay.

#### Scenario: Press Menu twice in combat
- **WHEN** the player presses Menu twice while a combat-safe wheel is open in combat
- **THEN** the first press closes it without a pick, and B, the shoulders and the right stick work normally again
- **AND** the second press opens Blizzard's wheel

#### Scenario: The fight started with the wheel open
- **WHEN** a combat-safe wheel was opened before the fight and the player presses Menu during it
- **THEN** the press closes the wheel in the same way

#### Scenario: A held key is pressed again at once
- **WHEN** a shoulder or Menu key was held at open or combat start and is pressed again within about 0.2 seconds of its release
- **THEN** that press reaches gameplay, and a later press reaches the wheel
- **AND** for Menu, Blizzard's wheel opens and the combat-safe wheel becomes invisible and cannot pick

### Requirement: Contents are fixed during combat

DeckCentered SHALL keep the contents, order and disabled states of combat-safe wheels and the Quick wheel unchanged during combat. It SHALL accept registrations and updates made in combat and apply the latest one when combat ends. Only a party wheel's members and named spell SHALL follow each opening; while a wheel is open, only a party wheel's unreachable shares, the Quick wheel's item counts and cooldowns, and the icon, name and grey state of its worn items SHALL follow the game.

#### Scenario: Update during combat
- **WHEN** an addon replaces a wheel's contents twice during combat
- **THEN** the wheel keeps its earlier contents until combat ends
- **AND** afterwards it shows only the second replacement

#### Scenario: Register during combat
- **WHEN** an addon registers a wheel or window for the first time during combat
- **THEN** it becomes available after combat ends

#### Scenario: Use an item during combat
- **WHEN** the player uses an item from the Quick wheel in combat and opens the wheel again
- **THEN** the item keeps its slot and shows its new count and cooldown

### Requirement: Temporary stick setting

DeckCentered SHALL switch on the game's stick-as-buttons setting only while a combat-safe wheel or the Quick wheel is open and SHALL restore the player's previous value when it closes. While an invisible wheel still holds controls in combat, the setting SHALL be off, also for a player who keeps it on. If restoring is refused or interrupted, it SHALL retry after combat and at the next login. It SHALL change no other game setting.

#### Scenario: Normal close
- **WHEN** a combat-safe wheel closes through a pick or cancellation
- **THEN** the setting returns to the value it had before the wheel opened

#### Scenario: Interrupted session
- **WHEN** the game exits or reloads while such a wheel is open
- **THEN** the previous value is restored at the next login or reload

#### Scenario: The game refuses the change
- **WHEN** the game rejects switching the setting on
- **THEN** no entry activates by accident, and B or the launcher still closes the wheel

### Requirement: Party wheel registration

DeckCentered SHALL let an addon register a combat-safe party wheel under a unique ID. Its entries SHALL be the player and their current party members, supplied by DeckCentered. All rules for combat-safe wheels SHALL apply unless a party wheel requirement states otherwise.

#### Scenario: Register a party wheel
- **WHEN** an addon registers a valid party wheel outside combat
- **THEN** registration succeeds and nothing is added to the Quick wheel

#### Scenario: Mixed or malformed registration
- **WHEN** an addon registers a party wheel that also supplies its own entries, or reuses a registered ID
- **THEN** the method reports a reason and leaves existing wheels unchanged

### Requirement: Page text only on wheels with several pages
A shared wheel with more than one page SHALL show above the ring the current page's title, with its number where a group fills several pages, page dots and a prompt for each shoulder it uses for paging. The wheel's own title SHALL NOT show. These SHALL match the native radial's "Main Menu" line, dots and prompts in place and size, the title also in font and color. A wheel with one page, including every party wheel, SHALL show nothing above the ring, neither text nor bar.

#### Scenario: One page
- **WHEN** a wheel with one page opens with the open method, as a registered wheel or as the Quick wheel
- **THEN** neither its title nor its group name shows, and there is nothing else above the ring

#### Scenario: Several pages
- **WHEN** a wheel with two or more pages opens
- **THEN** the current page's title, the dots and the prompts of the shoulders it uses for paging show above the ring, and the wheel's title shows nowhere

#### Scenario: Turn the page
- **WHEN** the player turns from the Quick wheel's consumables to its quest items
- **THEN** the title above the ring changes from "Consumables" to "Quest items"

#### Scenario: A wheel with several pages came before
- **WHEN** a one-page or party wheel opens after a wheel with several pages
- **THEN** nothing of the earlier wheel's title, dots or prompts shows

### Requirement: Spell in the middle of a party wheel
An open party wheel SHALL show, in the open middle, the icon of the spell it will cast with the spell's name below it, in and out of combat. The icon SHALL be round, with the rim of the gamepad action bar's buttons. Icon and name together SHALL be vertically centered and stay inside the middle. The name SHALL take at most two lines. No other wheel SHALL show a spell there.

#### Scenario: Open for a spell
- **WHEN** a party wheel opens for a spell, in or out of combat
- **THEN** that spell's icon and name show in the middle

#### Scenario: Round like the action bar
- **WHEN** a party wheel shows a spell's icon
- **THEN** the icon is round, inside the same rim art as a gamepad action bar button

#### Scenario: The rim art is missing
- **WHEN** the client does not have the rim art
- **THEN** the icon stays round, without a rim

#### Scenario: Centered
- **WHEN** the name takes one or two lines, or there is only an icon or only a name
- **THEN** what shows is vertically centered in the middle

#### Scenario: No icon
- **WHEN** the spell has no icon
- **THEN** neither icon nor rim shows, and the name shows alone

#### Scenario: Another spell while open
- **WHEN** the player presses a different party spell while the wheel is open
- **THEN** the icon and name change to that spell

#### Scenario: Long name
- **WHEN** the spell's name is too long for one line
- **THEN** it wraps to a second line and stays inside the middle

#### Scenario: Another wheel opens after a party wheel
- **WHEN** a party wheel closes and an ordinary, registered or Quick wheel opens
- **THEN** no spell icon or name shows

## REMOVED Requirements

### Requirement: Custom shows only registered addon windows
**Reason**: The wheel is now the Quick wheel and also holds consumables and quest items. The quick-wheel capability specifies its pages.
**Migration**: None. Addons register windows as before, and they appear on the addon window page of the Quick wheel.

### Requirement: Player-assigned Custom launcher
**Reason**: The quick-wheel capability specifies the key binding of the renamed wheel.
**Migration**: None. A key the player assigned keeps opening the wheel.

### Requirement: Optional crossbar Custom launcher
**Reason**: The quick-wheel capability specifies the macros of the wheel, now also one per page.
**Migration**: None. An existing macro keeps opening the wheel.

### Requirement: Disabled entries
**Reason**: Replaced by "Disabled wheel entries", which has the same rules and names the Quick wheel.
**Migration**: None.
