# Design

## Context

See [proposal.md](proposal.md) for the motivation. The facts below come from this branch's code, the Forever UI source 1.60.1 (71619) and that build's `GlobalStrings` table. Nothing was tried in the client.

- `Glow.lua` knows the layouts `PortraitFrameTemplate` and `Dialog`. The game's menus have the layout `MenuProxyTemplate` and a `FrameGlow` of their own (`Blizzard_Menu/Camelot/Menu.xml`), for which `FocusEffects.lua` takes `gamepad-menuproxy-focus-prototype`.
- The radial plays `GAMEPAD_RADIAL_MENU_OPEN`, `_CLOSE`, `_TAB_OVER` and `_HIGHLIGHT` (`GamepadRadial.lua`). It highlights every place the stick points at, also disabled and empty ones, desaturated there.
- A disabled radial place shows `gamepad-radial-menu-disabled`, placed and turned like the highlight (`PositionDisabledHighlight`).
- Both the ordinary and the combat-safe wheels are drawn by `WheelRing.lua` from addon code; the secure snippets only change attributes.
- The game's strings are `ACTION_LABEL_SELECT`, `FRAME_ACTION_BACK`, `FRAME_ACTION_CLOSE`, `NO`, `DEAD` and `PLAYER_OFFLINE`. In enUS and deDE each reads exactly as the word DeckCentered shows today.
- Blizzard's party frames call `UnitFrame_OnEnter` and `UnitFrame_OnLeave`, and then show a list of all buffs (`PartyMemberBuffTooltip`).
- The radial draws plain icons 38 wide (`BasicSegmentHandler:SetIcon`); `RadialEntry.lua` draws 48.

## Goals / Non-Goals

**Goals:** use the game's own art, sounds, strings and functions; state each shared rule once.

**Non-Goals:** no settings of their own for glow, sounds or art; no change to the world tooltip card, to wheel layout or to anything the Classic or Enhanced preset chooses.

## Decisions

### Decisions of the user

| # | Decision | Condition or reason | Supersedes |
| --- | --- | --- | --- |
| U1 | All addons match Blizzard's visual style. | "my goal is that all addons match blizzards visual style, for example the window glow" | |
| U2 | Rules that make sense for all move to generally applicable specs. | "check other specs which would make sense to move to generally applicable" | |
| U3 | The shared rules and all six differences of the audit are approved. | Presented after the read-only audit at 7dd158a. | |

### Decisions of the agent

**The findings of the audit, checked.** All six hold. Three are adjusted:

- Sounds: secure snippets cannot play them, but that does not matter. The drawing is addon code that follows the secure ring also in combat, and `PlaySound` is not restricted. All wheels sound.
- Words: in English and German nothing changes on screen and no footer gets wider, so the change is visible only in other languages. "No" in the question before deleting a note was missed and is added.
- Disabled art: the Addons entry in combat lacks it too.

**Where the rules live.** `controller-input` is new. Switches and missing parts go to `addon-family`, staying on screen to `screen-placement`, words and glow to `native-look`. A module's requirement keeps its particulars and scenarios and names the capability. Where a module says what exactly stays when a part is missing, such as the party frames' fallbacks, it stays as it is. Particular stay-on-screen behavior, such as the wheel's inward shift and the row's room for icons, stays too. Wheels are outside `controller-input`: their combat and closing rules differ.

**Order of archiving.** `native-look`, `controller-hints` and `questie-journey` exist only in `add-questie-journey-controller`. Archive that change first; this one's modifications cannot be applied before.

**List glow.** `Glow.lua` learns `MenuProxyTemplate`; the list frame names that layout and gets a glow of its own from `ns.NewGlow()`, shown on opening and hidden wherever the list is hidden. The cap of level 599 puts it behind the list's background, which the game's art, reaching outward, allows.

**One place for wheel sounds.** `WheelRing.lua` plays them: open and close when its frame is shown and hidden, the page sound when a shown ring draws another page of the same wheel, the highlight sound when the mark reaches another place. It remembers the marked place across redraws, so that a roster or binding change does not sound again. `Wheel.lua` has to hook the ring's `OnHide` instead of setting it, which would drop the sound. A missing `SOUNDKIT` entry is silent.

**Marked is not picked.** Today a disabled slot is neither. The ring gets the aimed slot to mark, and only an enabled one stays the pick, in `Wheel.lua` and in the combat-safe wheel's `Aim`. The secure snippets do not change: a disabled slot has no action. Party shares keep their rule: an unreachable one is never lit.

**Words from the globals.** The modules read the global and fall back to the word they have today. No string is copied.

**The game's tooltip.** The party frames set `OnEnter` and `OnLeave` to `UnitFrame_OnEnter` and `UnitFrame_OnLeave`, where those exist. The buff list is left out, as `party-frames` limits which auras show.

**Radial icon.** The overlay becomes 38 square; label place, dimming and aim stay.

## Risks / Trade-offs

- [`GameTooltip:SetUnit` called through our script may meet restricted values in combat and raise an error] → Only the client shows it. If it does, the tooltip has to be left out in combat; that would be a change to the spec.
- [The list's glow art is named a prototype and may look weak, or lie wrongly behind the list] → Only the client shows it; a missing atlas means no glow.
- [The sounds may be too quiet, or two play at once when one wheel replaces another] → Only the client shows it.
- [Other languages have longer words, so My Journey's footer could outgrow the narrowest window] → The spec's width rule covers English and German, which do not change.
- [The radial entry's disabled art leans on private radial methods] → Same as the entry itself; without them no art is drawn.

## Assumptions

- The client has the named atlases, sound kits and strings that the UI source and the string table name.
- Forever's party frames are the Mainline ones that `Blizzard_UnitFrame.toc` loads for it.

## Open Questions

- The look of the world tooltips is designed separately and is not decided here.
