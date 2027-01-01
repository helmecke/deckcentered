# Design

## Context

See [proposal.md](proposal.md) for the motivation. The facts below come from this branch's code, the Forever UI source 1.60.1 (71619) and that build's `GlobalStrings` table. None of the six differences was tried in the client. The player has confirmed My Journey there, its window glow among it (`DeckCentered_Questie/README.md`).

- `Glow.lua` knows the layouts `PortraitFrameTemplate` and `Dialog`. The game's menus have the layout `MenuProxyTemplate` and a `FrameGlow` of their own (`Blizzard_Menu/Camelot/Menu.xml`), for which `FocusEffects.lua` takes `gamepad-menuproxy-focus-prototype`.
- The radial plays `GAMEPAD_RADIAL_MENU_OPEN`, `_CLOSE`, `_TAB_OVER` and `_HIGHLIGHT` (`GamepadRadial.lua`). It highlights every place the stick points at, also disabled and empty ones, desaturated there.
- A disabled radial place shows `gamepad-radial-menu-disabled`, placed and turned like the highlight (`PositionDisabledHighlight`).
- Both the ordinary and the combat-safe wheels are drawn by `WheelRing.lua` from addon code; the secure snippets only change attributes.
- The game's strings are `ACTION_LABEL_SELECT`, `FRAME_ACTION_BACK`, `FRAME_ACTION_CLOSE`, `NO`, `DEAD` and `PLAYER_OFFLINE`. In enUS and deDE each reads exactly as the word DeckCentered shows today.
- Blizzard's party frames call `UnitFrame_OnEnter` and `UnitFrame_OnLeave`, and then show a list of all buffs (`PartyMemberBuffTooltip`).
- `GameTooltip:SetUnit` builds its lines in a secure delegate (`TooltipDataHandler.lua`), but `UnitFrame_UpdateTooltip` then adds lines and shows the tooltip as its caller, here addon code. It names itself as the frame's `UpdateTooltip`, which `GameTooltip_OnUpdate` calls again while the tooltip shows. The build's API documentation marks `UnitName` secret while the unit's name identity is restricted, and has `C_Secrets.ShouldUnitIdentityBeSecret` for a unit's identity.
- The controller list does not open without `ACTION_LABEL_SELECT` and `FRAME_ACTION_CLOSE` (`List.lua`). My Journey raises an error without `FRAME_ACTION_NAVIGATE`, which it joins into a string unchecked (`DeckCentered_Questie.lua`).
- The radial draws plain icons 38 wide (`BasicSegmentHandler:SetIcon`); `RadialEntry.lua` draws 48.

## Goals / Non-Goals

**Goals:** use the game's own art, sounds, strings and functions; state each shared rule once.

**Non-Goals:** no settings of their own for glow or art; no change to what the world tooltip card shows, to wheel layout or to anything the Classic or Enhanced preset chooses.

## Decisions

### Decisions of the user

| # | Decision | Condition or reason | Supersedes |
| --- | --- | --- | --- |
| U1 | All addons match Blizzard's visual style. | "my goal is that all addons match blizzards visual style, for example the window glow" | |
| U2 | Rules that make sense for all move to generally applicable specs. | "check other specs which would make sense to move to generally applicable" | |
| U3 | The shared rules and all six differences of the audit are approved. | Presented after the read-only audit at 7dd158a. | |
| U4 | The world tooltip card takes design A, "Controller plate", with a round portrait: "I like A and C but with round portrait". After seeing C with a round portrait beside A, the user chose A. Later, on the level's color: "Yes, match the unit tooltip level colors to Blizzard." | Chosen from three pictured designs; the round portrait replaces the diamond. | The open question on the tooltips' look |

### Decisions of the lead

The choices the plan had left open, decided by the lead who assigned the change.

| # | Decision | Reason |
| --- | --- | --- |
| L1 | One switch in DeckCentered's settings turns the wheel sounds off; it is on by default and account-wide, where the wheel's other settings are, in English and German. | `AGENTS.md` asks for individual opt-outs. |
| L2 | Empty wheel slots stay without sound and mark, although the radial highlights them. | |
| L3 | No buff list beside the party tooltip. | |
| L4 | No disabled art on used-up items and empty worn slots. | They can still be picked. |
| L5 | My Journey keeps the words Previous, Show on map, Answer and Leave field. | |
| L6 | The party tooltip never raises an error in combat; a guard for restricted values leaves the tooltip out. | |

### Decisions of the agent

**The findings of the audit, checked.** All six hold. Three are adjusted:

- Sounds: secure snippets cannot play them, but that does not matter. The drawing is addon code that follows the secure ring also in combat, and `PlaySound` is not restricted. All wheels sound.
- Words: in English and German nothing changes on screen and no footer gets wider, so the change is visible only in other languages. "No" in the question before deleting a note was missed and is added.
- Disabled art: the Addons entry in combat lacks it too.

**Where the rules live.** `controller-input` is new. Switches and missing parts go to `addon-family`, staying on screen to `screen-placement`, words and glow to `native-look`. A module's requirement keeps its particulars and scenarios and names the capability. Where a capability says what is shown when a part is missing, such as the party frames' fallbacks or the default wheel position, it stays as it is and the shared rule makes way for it. Particular stay-on-screen behavior, such as the wheel's inward shift and the row's room for icons, stays too. Wheels are outside `controller-input`: their combat and closing rules differ.

**List glow.** `Glow.lua` learns `MenuProxyTemplate`; the list frame names that layout and gets a glow of its own from `ns.NewGlow()`, shown on opening and hidden wherever the list is hidden. The cap of level 599 puts it behind the list's background, which the game's art, reaching outward, allows.

**The sound switch (L1).** It sits on the "Quick wheel" subpage, the core's only page about wheels, and is named "Wheel sounds" ("Radklänge"); its tooltip says that it covers every DeckCentered wheel. It is saved as `DeckCenteredDB.quickWheel.sounds` beside the page switches, so the page's own switch helper serves it. `WheelRing.lua` reads it at each sound, which also works in combat.

**One place for wheel sounds.** `WheelRing.lua` plays them: open and close when its frame is shown and hidden, the page sound when a shown ring draws another page of the same wheel, the highlight sound when the mark reaches another place. It remembers the marked place across redraws, so that a roster or binding change does not sound again. `Wheel.lua` has to hook the ring's `OnHide` instead of setting it, which would drop the sound. A missing `SOUNDKIT` entry is silent.

**Marked is not picked.** Today a disabled slot is neither. The ring gets the aimed slot to mark, and only an enabled one stays the pick, in `Wheel.lua` and in the combat-safe wheel's `Aim`. The secure snippets do not change: a disabled slot has no action. Party shares keep their rule: an unreachable one is never lit. Unset slots get neither mark nor sound (L2). Only an entry marked disabled gets the disabled art: a used-up item or an empty worn slot is greyed but keeps its action (L4), and so does a worn item without a use, which the same code greys.

**Words from the globals.** The core and the modules read the global and fall back to a word of their own. No string is copied. The list and My Journey's Navigate have none today, so they get "Select" ("Auswählen"), "Close" ("Schließen") and "Navigate" ("Navigieren"), and the list no longer refuses to open over a missing word. Without that, both would break the shared rules for missing parts and words.

**The game's tooltip.** The party frames set `OnLeave` to `UnitFrame_OnLeave` and `OnEnter` to a function of their own that calls `UnitFrame_OnEnter`, where those exist. The buff list is left out (L3), as `party-frames` limits which auras show.

**The tooltip's guard (L6).** The frames' function shows no tooltip while the member's name is secret or `C_Secrets.ShouldUnitIdentityBeSecret`, where the client has it, says the identity is. Otherwise it calls the game's function under `pcall` and, if that fails, hides the tooltip. The game's function puts itself into `UpdateTooltip`, so the frame puts its own there again; without that the next refresh, such as one after a fight starts, would pass the guard. A tooltip is hidden only while the frame owns it. Leaving the tooltip out in all combat would be safer still and was not chosen: the guard asks for restricted values, not for combat.

**Radial icon.** The overlay becomes 38 square; label place, dimming and aim stay.

**The card (U4).** `Card.lua` keeps its interface, a panel and a function that lays a snapshot out, so another look can replace it alone; the snapshot only also says whether its subject is a unit. The art is `gamepad-footer-slot-bg` and `gamepad-footer-slot-framefocused`, whose atlases carry their own slice margins; `UI-HUD-UnitFrame-SmallCircle` for the portrait's ring and the level's; `UI-HUD-UnitFrame-Target-PortraitOn-Type` for the name's strip, laid twice as it is faint alone; and `UI-World-Quest-golden-line`. Sizes are the picture's: names at 16, details at 14, a ring of 68 with a 48 portrait, a level ring of 26, 340 wide at most, and at least 230 with a portrait and 190 without where the screen has the room. Missing art leaves out or flattens its part.

**Reaction and level colors.** As `TargetFrameMixin:CheckFaction`: grey for a unit another tapped, else `UnitSelectionColor`. The level as `TargetFrameMixin:CheckLevel`: for a unit `UnitCanAttack` allows, `GetDifficultyColor` of `C_PlayerInfo.GetContentDifficultyCreatureForPlayer`, else gold; U4's picture showed a colored level on a friendly player, which the user's later answer replaces. That frame's gold for wild battle pets is left out, as Forever has no battle pets; the level's number stays the tooltip's `UnitLevel`. A secret or missing answer, or an error, leaves the strip untinted and the level gold. An object keeps its name's tooltip color.

## Risks / Trade-offs

- [`pcall` catches an error of the call, not one in a script of the game's tooltip that the call sets off, and Lua stand-ins cannot show which values the client restricts] → Only the client shows it. If an error still appears in combat, the next step is to leave the tooltip out in all combat.
- [The list's glow art is named a prototype and may look weak, or lie wrongly behind the list] → Only the client shows it; a missing atlas means no glow.
- [The sounds may be too quiet, or two play at once when one wheel replaces another] → Only the client shows it.
- [Other languages have longer words, so My Journey's footer could outgrow the narrowest window] → The spec's width rule covers English and German, which do not change.
- [The radial entry's disabled art leans on private radial methods] → Same as the entry itself; without them no art is drawn.

## Assumptions

- The client has the named atlases, sound kits and strings that the UI source and the string table name.
- The client slices the plate's atlases by their own margins, as it does for the footer.
- Forever's party frames are the Mainline ones that `Blizzard_UnitFrame.toc` loads for it.

## Open Questions

None.
