# Design

## Context

See [proposal.md](proposal.md) for motivation and [the five-second-rule spec](specs/five-second-rule/spec.md) for behavior.

Read in Gethe's Forever source, commit `2b3f09328`, unless stated otherwise:

- `PlayerFrame_GetManaBar()` returns the player frame's mana bar, a `StatusBar` that `Camelot/PlayerFrame.lua` sizes to 124×10.
- The bar has a `Spark` texture of its own, driven by the game from `PowerBarColor`. The `MANA` entry defines no spark.
- The cast bar's marker is the atlas `ui-castingbar-pip`, 8×20 in `CastingBarFrame.xml`.
- `UnitPower` is marked `SecretWhenUnitPowerRestricted`, and the payload of `UNIT_SPELLCAST_SUCCEEDED` is marked `SecretWhenUnitSpellCastRestricted`.
- `C_Spell.GetSpellPowerCost` returns one entry per power type with `type` and `cost`.
- `StatusBar:SetTimerDuration` animates a bar from a duration object, which `C_DurationUtil.CreateDuration` makes and `SetTimeFromStart` sets.
- In a vehicle the frame's `unit` becomes `"vehicle"`. For druids, `AlternatePowerBar.lua` adds a mana bar only beside Lunar Power, so bear and cat form show no mana.

FullManaForever (MIT) and EllesmereUI, both for Forever, detect the pause by the completed cast and its mana cost. FullManaForever's author states from in-game logs that casts and their costs are readable in combat, and that regeneration is continuous, without two second ticks. EllesmereUI estimates such ticks.

Nothing above was observed in the client by us.

## Goals / Non-Goals

**Goals:**

- Never read an amount of mana, so secret values cannot stop the marker.
- Run no Lua per frame.

**Non-Goals:**

- No public API and no support for other addons' player frames.
- No measurement of regeneration, and no adjustment for talents that let part of it continue.

## Decisions

### Decisions of the user

Made during intent grounding on 2026-12-30 and 2026-12-31.

| # | Decision | Condition or reason | Supersedes |
| --- | --- | --- | --- |
| U1 | A five second rule indicator that looks as vanilla as possible. | First request. | |
| U2 | It is a spark on the mana bar of the game's player frame. | Chosen over a separate bar in the swing timer's look, and over offering both. | |
| U3 | It shows how much time is left. | Chosen over a still sign that only says whether regeneration is paused. | |
| U4 | It moves left to right. | Chosen over right to left. | |
| U5 | It uses the current cast bar's marker. | Chosen over the original cast bar's glow. Settles what "vanilla" means here: today's interface. | |
| U6 | The whole description was confirmed: a module of its own named "DeckCentered: Five Second Rule", restart on each mana spell but not on free casts, hidden in bear and cat form, no number, sound, extra bar or ticks, one switch, on by default for all characters. | Presented as a summary with these points. | |
| U7 | It moves right to left, so the part of the bar ahead of it is the time left. | Decided on 2026-12-31 after the first version was copied to the game folder. | U4 |

### Decisions of the agent

**A module of its own, `DeckCentered_FiveSecondRule`.** It follows the family's naming. The saved variable is `DeckFiveSecondRuleDB` and the provider ID `DeckFiveSecondRule`. One Lua file is enough.

**An own overlay, not the bar's `Spark`.** The game sets and hides its own `Spark` whenever the power type changes. The module instead creates a `StatusBar` as a child of the mana bar, covering it, with an invisible fill. The marker is anchored to the fill's moving edge. The child moves, scales, fades and hides with the player frame and takes no mouse input.

**The client animates the marker.** `SetTimerDuration` with the remaining time empties the overlay over five seconds, and the marker rides the fill's right edge. An `OnUpdate` that sets the position was rejected because it runs Lua every frame for the same result. One timer hides the overlay at the end; a restart cancels it.

**Start on `UNIT_SPELLCAST_SUCCEEDED` for the player.** The cast counts when one entry of its power cost has the type mana and a cost above zero. A secret cost of the type mana counts as a cost; a secret spell or type does not start the marker. Watching the mana bar for a drop was rejected because its value may be secret and other effects also drain mana.

**Running time and visibility are separate.** The start time is kept whatever the bar shows. The overlay is shown while time is left, the switch is on, `UnitPowerType("player")` is mana and the player frame's unit is the player. This is checked on a cast, on `UNIT_DISPLAYPOWER`, on entering and leaving a vehicle and on `PLAYER_ENTERING_WORLD`. Showing it again uses the original start time, so the position is right.

**Vehicles are followed through the player frame, not through events.** A post-hook on `PlayerFrame_ToVehicleArt` and `PlayerFrame_ToPlayerArt` runs the check right after the frame changes its unit. The game's frame listens to the same vehicle events, and nothing promises that it hears them before the module does. On leaving, it may change on `UNIT_EXITING_VEHICLE` or only on `UNIT_EXITED_VEHICLE`.

**Size.** The marker takes the mana bar's height and keeps the picture's proportions, so about 4×10. It is one constant and may need correcting once seen in the game.

**Everything checked once, up front.** The module looks for the mana bar and the functions it needs before creating anything. If one is missing, it draws nothing.

**Written from the client's API.** The detection is a few lines against documented functions, so no code is copied. EllesmereUI's license was not checked, and it serves only as evidence.

## Risks / Trade-offs

- [The marker is hard to see on a bar 10 units high, more so on a small screen] → The size is one constant. The final reply lists it as the first thing to look at in the game.
- [An effect that makes a spell free is used up before the cost is read, so a free cast starts the marker, or the reverse] → The cost is read directly in the completed cast's event. The order in the client is unverified and listed for a look in the game.
- [A spell triggered by another one reports a mana cost that was not paid] → Accepted; the marker would start early for that cast.
- [Another addon replaces the player frame] → The marker hides with the game's frame. The README says so.
- [A client update renames the mana bar's function or the atlas] → `tools/forever-source.ps1` reports the missing text.

## Assumptions

- The five second rule in Forever lasts five seconds from the completed cast, as player guides and both addons say.
- The player's own casts and their cost types stay readable in combat and instances.
- A child frame on the player frame's mana bar does not disturb the protected player frame. The module never moves, hides or changes the game's frames.
