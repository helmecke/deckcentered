# controller-wheel Specification

## Purpose

Let independent addons use a shared controller wheel and opt their windows into a common launcher. DeckCentered provides presentation and input while addons own their actions and windows.

## Requirements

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
- **THEN** the open wheel is cancelled and the requested wheel opens with no aim, on the page its launcher names, else on its start page, which is the first page except on the Quick wheel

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

### Requirement: Combat action entries

A combat-safe wheel SHALL accept entries that cast a spell, use an item or run a macro, as well as ordinary callbacks. A pick SHALL perform exactly the registered action once, under the game's own rules for range, cooldown and target. Each entry SHALL have exactly one action.

#### Scenario: Pick a combat action
- **WHEN** the player aims at a spell, item or macro entry and returns the stick to center in combat
- **THEN** the wheel closes and the game attempts that action once

#### Scenario: Pick a callback in combat
- **WHEN** the player picks an entry with an ordinary callback in combat
- **THEN** the wheel closes and the callback runs once under normal WoW restrictions
- **AND** an error in it leaves the wheel usable on the next open

#### Scenario: Ambiguous entry
- **WHEN** an addon supplies an entry with no action, or with both a spell and a callback
- **THEN** the registration is rejected with a reason

### Requirement: Party member entries

A combat-safe wheel SHALL accept entries for the player or a party position that either target that member or cast a given spell on them. The entry SHALL act on whoever holds the position at the time of the pick. An entry without its own title SHALL show that member's current name.

#### Scenario: Target or cast on a member
- **WHEN** the player picks an entry for an occupied party position
- **THEN** the game targets that member, or attempts the given spell on them without changing the target

#### Scenario: The group changes during combat
- **WHEN** a different player takes a party position during combat
- **THEN** the entry acts on the new member and an untitled entry shows the new name

#### Scenario: The position is empty
- **WHEN** the player picks an entry whose party position is empty
- **THEN** the wheel closes and no target change or cast on another unit results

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

### Requirement: Open a party wheel for a spell

A party wheel SHALL open only for a spell that the addon's secure code names at that moment, in or out of combat. A pick SHALL attempt that spell once on the chosen member. The addon SHALL learn whether the wheel opened, closed or could not be used. The addon MAY say that the spell also reaches hostile or dead members, or members at any distance; otherwise only living members the game lets the player help are reachable.

#### Scenario: Open and pick
- **WHEN** secure addon code opens the wheel for a spell in combat and the player picks a member within reach
- **THEN** that spell is attempted once on that member without changing the target

#### Scenario: Name the same spell again
- **WHEN** the wheel is open for a spell and is requested for the same spell
- **THEN** it closes without a pick and reports that it closed

#### Scenario: Name another spell
- **WHEN** the wheel is open for a spell and is requested for a different one
- **THEN** it stays open for the new spell with no aim

#### Scenario: No usable right stick
- **WHEN** the wheel is requested without a controller or a mapped right stick
- **THEN** nothing opens, no control is captured and the addon learns that the wheel could not be used

#### Scenario: A spell named without its reach
- **WHEN** an addon names a spell and says nothing about its reach, and the player picks a hostile or dead member
- **THEN** nothing is cast and the wheel stays open

### Requirement: Even shares on a party wheel

A party wheel SHALL divide its full circle evenly between the player and each current party member. The player's share SHALL be centered at the top. Clockwise from it SHALL follow the party members in party order, except that the party's tank SHALL take the last share. Every direction outside the center SHALL belong to exactly one share, and no empty share SHALL appear.

#### Scenario: Two people
- **WHEN** the wheel opens in a party of two
- **THEN** the upper half is the player and the lower half is the other member

#### Scenario: Three to five people
- **WHEN** the wheel opens in a party of three, four or five
- **THEN** each person has a third, a quarter or a fifth of the circle

#### Scenario: A tank in the middle of the party
- **WHEN** the wheel opens in a party of five whose second party member is the tank
- **THEN** clockwise from the player follow the first, third and fourth party member, and the tank is directly counterclockwise of the player

#### Scenario: Flick and spring back
- **WHEN** the player flicks at a member and the released stick springs past the center
- **THEN** the member aimed at is picked, also with two shares

### Requirement: Shares follow the party

A party wheel SHALL work out its shares each time it opens, also during combat, and SHALL keep them until it closes. A pick SHALL act on whoever holds the position at that moment.

#### Scenario: A member joins during combat
- **WHEN** a third person joins a party of two during combat and the player opens the wheel again
- **THEN** it shows three equal shares

#### Scenario: A member leaves while the wheel is open
- **WHEN** the last party position becomes empty while the wheel is open and the player picks that share
- **THEN** the wheel closes, nothing is cast, and the next open shows the smaller party

### Requirement: Member status on a party wheel

Each share SHALL show the member's portrait and name, and SHALL fill with their class color from the hub to the rim in proportion to their health while the wheel is open, in and out of combat. Missing health SHALL show the plain wheel. The fill SHALL NOT cover the rims, dividers, portrait or name. It SHALL mark dead members, who are selectable when the spell reaches them. If the game withholds a detail, the wheel SHALL omit it and remain usable.

#### Scenario: Health changes in combat
- **WHEN** a member loses health while the wheel is open in combat
- **THEN** their fill shrinks toward the hub without an addon error, even if the exact values are restricted

#### Scenario: Half health
- **WHEN** a member has half their health
- **THEN** their color reaches about halfway from the hub to the rim, and the plain wheel shows beyond it

#### Scenario: Nearly full health
- **WHEN** a living member is missing a little health
- **THEN** the fill stops visibly short of the rim, and it reaches the rim only at full health

#### Scenario: Withheld class
- **WHEN** the game withholds a member's class
- **THEN** their share fills in green and still follows their health

#### Scenario: A dead member
- **WHEN** a member within the spell's reach is dead while the wheel is open for a resurrection
- **THEN** their share has no fill, their portrait is grey, the word "Dead" shows, and they can still be picked

### Requirement: Aimed share on a party wheel

A party wheel SHALL mark the share the player aims at by lighting that share's own inner border, along its rim, hub and both sides, in the stock wheel's lit art. No other share SHALL be lit, and an unreachable share SHALL NOT be. The fill SHALL end inside the inner border, lit or not, and SHALL NOT be tinted. The mark SHALL NOT cover the portrait or name, and SHALL disappear when nothing is aimed at.

#### Scenario: Aim at a yellow class
- **WHEN** the player aims at a Rogue's share
- **THEN** the inner border of that share only lights up, and its fill keeps the Rogue's class color and stays inside the border

#### Scenario: Aim moves on
- **WHEN** the aim moves from one share to another
- **THEN** only the newly aimed share's border is lit

#### Scenario: Aim at a damaged member
- **WHEN** the player aims at a share whose member is at half health
- **THEN** the filled and the missing part of the share look as they did before, and only the border is lit

#### Scenario: Lit art does not load
- **WHEN** the client cannot load the stock lit art
- **THEN** the aimed share is still marked

### Requirement: Smooth edges on a party wheel

The edges of a party wheel's health fill and lit border SHALL be smooth, without stair steps, and lie evenly along the border.

#### Scenario: Edges against the border
- **WHEN** a party wheel shows fills at full and partial health and an aimed share
- **THEN** the rim, hub, divider and health edges and the lit border look smooth, and the gap between a fill and the border has the same width all along each edge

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

### Requirement: Nothing below the ring
No shared wheel SHALL show anything below the ring: no name of the aimed entry, no aim or close hint and no bar. The aim SHALL still be marked on the ring, and B and the launcher SHALL close the wheel as before.

#### Scenario: Aim at an entry
- **WHEN** the player aims at an entry or a member
- **THEN** it is marked on the ring and no text or bar appears below the ring

#### Scenario: Open without an aim
- **WHEN** any shared wheel is open
- **THEN** no hint about aiming or closing shows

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

### Requirement: Unreachable shares on a party wheel
A party wheel SHALL grey out the share of a member the named spell cannot reach: portrait, health fill and name. The fill SHALL still follow their health, and a dead member SHALL keep the word "Dead". Such a share SHALL never be lit. This SHALL follow the member live while the wheel is open, in and out of combat.

#### Scenario: A member is out of reach at opening
- **WHEN** a party wheel opens while a member is out of the spell's reach
- **THEN** that share is grey, shows their health as far as before and is not lit when aimed at
- **AND** the other shares look and pick as before

#### Scenario: A member moves while the wheel is open
- **WHEN** a member leaves the spell's reach and later returns while the wheel stays open
- **THEN** the share turns grey and then takes its class color again, without reopening the wheel

#### Scenario: Another spell is named
- **WHEN** the open wheel switches to a spell with a different reach
- **THEN** the shares show the new spell's reach

### Requirement: Letting go on an unreachable share
Letting go on an unreachable share SHALL pick nothing and leave the wheel open. B and naming the same spell again SHALL close the wheel. The one exception is in combat, for a member the spell as named can still target: the wheel SHALL close and hand the pick to the game.

#### Scenario: Let go and aim again
- **WHEN** the player lets go outside combat on a member out of range, or in or out of combat, with a heal, on a member who is not drawn, and flicks at a reachable member straight away, not across the wheel, also with the stick still deflected from springing back
- **THEN** the wheel stayed open and the second flick casts on that member

#### Scenario: Cancel after letting go
- **WHEN** the wheel stayed open after a let-go on a greyed share and the player presses B or the same spell again
- **THEN** the wheel closes and nothing is cast

#### Scenario: Out of range in combat
- **WHEN** the player lets go in combat on a member who is only out of range
- **THEN** the wheel closes and the game is asked to cast on that member

#### Scenario: Turn to a reachable member
- **WHEN** the player turns the held stick from a greyed share to a reachable one and lets go once it is lit
- **THEN** the spell is attempted on the lit member

#### Scenario: A dead or distant member the spell may target, in combat
- **WHEN** the player lets go in combat on a dead member who is not drawn or offline while dead members are named as reachable, or on an offline member while members at any distance are
- **THEN** the wheel closes and the game is asked to cast on that member

### Requirement: The next aim after a refused pick
After a let-go that left the wheel open, the next aim SHALL work at once, whether or not the stick has returned to center. Until the stick has rested, only these SHALL be ignored: an aim more than 135 degrees from the refused one and, where the stick reads too near center to tell its aim, a pressed direction 90 degrees or more from it.

#### Scenario: The stick springs back after a refusal
- **WHEN** after such a let-go the stick springs past center and sends a direction press and release of its own, in or out of combat, with two to five shares
- **THEN** nothing is picked, not the player's share either, and the wheel stays open

#### Scenario: Flick to the opposite side
- **WHEN** after such a let-go the stick has rested and the player flicks at a reachable member on the opposite side
- **THEN** the spell is attempted on that member

### Requirement: A fight starting or ending with a party wheel open
A party wheel that stays open as a fight starts or ends SHALL keep greying by the current reach. From the fight's start, a member back in range SHALL be pickable even if out of range when it started. From its end, letting go on a member out of range SHALL again leave the wheel open.

#### Scenario: The fight starts
- **WHEN** a member out of range as the fight starts comes back into range and the player picks them
- **THEN** the spell is attempted on that member

#### Scenario: The fight ends
- **WHEN** the fight ends with the wheel open and the player lets go on a member who is out of range
- **THEN** nothing is picked and the wheel stays open

### Requirement: Disabled wheel entries

DeckCentered SHALL let addons mark any wheel entry or registered window as disabled. A disabled entry SHALL keep its slot, appear greyed out with the game's radial art for a disabled place, and never activate. Aiming at it SHALL mark it greyed, as the radial does. DeckCentered SHALL NOT disable or hide entries on its own because of combat.

#### Scenario: Aim at a disabled entry
- **WHEN** the player aims at a disabled entry and returns the stick to center
- **THEN** the slot is marked greyed while aimed at, nothing activates and the wheel stays open

#### Scenario: Quick wheel in combat
- **WHEN** the player opens the addon window page of the Quick wheel in combat with three registered windows, one disabled by its addon
- **THEN** all three keep their slots, one is greyed out with the disabled art and the other two can be picked

#### Scenario: Turn to a page without it
- **WHEN** the player pages from a disabled entry to a page whose slot there is enabled or unset
- **THEN** no disabled art is left over

### Requirement: The party wheel's tank

The tank SHALL be the first party member who has the tank role; else the first without a role who is a warrior, then druid, then paladin; else the first of the damage role who is a warrior, then druid, then paladin. Ties SHALL go to the earlier party position. A healer SHALL never be the tank. There SHALL be none when the player has the tank role or nobody qualifies.

#### Scenario: A role beats a class
- **WHEN** a party holds a warrior without a role and a mage with the tank role
- **THEN** the mage is the tank

#### Scenario: Without a tank role
- **WHEN** nobody has the tank role and the party holds a damage-role warrior and a paladin without a role
- **THEN** the paladin is the tank

#### Scenario: Only healers and others
- **WHEN** the only warriors, druids and paladins have the healer role
- **THEN** the shares follow party order

#### Scenario: The player tanks
- **WHEN** the player has the tank role
- **THEN** the shares follow party order

#### Scenario: A withheld answer
- **WHEN** the game withholds a member's role, or the class of a member without the tank role
- **THEN** that member is not the tank, the wheel works and no addon error occurs

### Requirement: The tank is chosen outside combat

DeckCentered SHALL choose the tank outside combat, again when the party or its roles change and when a fight ends. A choice made before a fight SHALL hold until it ends, naming a party position. An open wheel SHALL keep its shares until it closes.

#### Scenario: A role changes outside combat
- **WHEN** the tank role moves to another member outside combat and the wheel is then opened
- **THEN** that member takes the last share

#### Scenario: The party changes during combat
- **WHEN** the party changes during a fight and the wheel is opened before it ends
- **THEN** every member has exactly one share, whoever now holds the chosen position is last, and there is no empty share if nobody does
- **AND** a wheel opened after the fight follows the current tank

### Requirement: Wheel sounds

Every shared wheel SHALL sound as the game's radial does, in and out of combat: when it appears, when it disappears, when its page turns and when a slot or share gets the aim mark. A wheel that is not drawn SHALL be silent.

The DeckCentered settings SHALL offer one switch for the sounds of all shared wheels, "Wheel sounds", in German "Radklänge", on the Quick wheel's subpage (`addon-family`). It SHALL apply from the next sound, also in combat.

#### Scenario: Sounds switched off
- **WHEN** the player turns the switch off and opens, pages, aims in and closes any shared wheel
- **THEN** no wheel sound plays and the wheels otherwise behave as before

#### Scenario: Open and close
- **WHEN** a wheel appears and then closes by a pick or a cancel
- **THEN** the radial's opening sound and then its closing sound play once each

#### Scenario: Turn the page
- **WHEN** the player turns the page of an open wheel
- **THEN** the radial's page sound plays once

#### Scenario: Move the aim
- **WHEN** the mark moves to another slot or share, also to a disabled slot
- **THEN** the radial's highlight sound plays once

#### Scenario: Nothing new to mark
- **WHEN** the aim stays, rests on an unset slot or an unreachable share, or the wheel is only drawn again
- **THEN** no highlight sound plays

#### Scenario: A launch is rejected
- **WHEN** a launch draws no wheel
- **THEN** no wheel sound plays

#### Scenario: A wheel turns invisible
- **WHEN** a combat-safe wheel turns invisible in combat
- **THEN** the closing sound plays once, and the hidden wheel stays silent afterwards

### Requirement: Greyed entries that are not disabled

An item greyed because it has run out, and a worn slot greyed because it is empty or its item has no use, are not disabled: they SHALL get no disabled art and can still be picked.

#### Scenario: A used-up item or an empty worn slot
- **WHEN** the Quick wheel shows an item that has run out or a worn slot that has been emptied
- **THEN** it is greyed without the disabled art and can still be picked
