# Design

## Context

See [proposal.md](proposal.md) for motivation and [the minimap-experience spec](specs/minimap-experience/spec.md) for behavior.

Read on 2026-12-30 in Gethe's Forever source for the installed build, 1.60.1 (71619), commit `2b3f09328`:

- `Minimap` is 198×198 inside `MinimapCluster.MinimapContainer`, which Edit Mode scales. The round frame art, `MinimapCompassTexture`, lies on `MinimapBackdrop`. Its 215×226 in `Minimap.xml` is only a default: `Camelot/Minimap.lua` sizes it, the backdrop and the container to the art's atlas, while `Minimap` keeps its size. According to the independent review of this change, the build also has a 253×253 `ui-hud-minimap-frame-c60` art whose rim ends at about 105.75 units; no file of the commit names it.
- `MainStatusTrackingBarContainer` and `SecondaryStatusTrackingBarContainer` each own one bar frame per kind in `bars`, including an experience bar. `shownBarIndex` says which one is shown. Experience has the lowest priority, so a tracked reputation takes the main container and experience moves to the second.
- The containers animate their own alpha when bars change, and `SetShownBar` and `FadeIn` branch on that alpha. `ApplyPendingBarToShow` is where a container switches bars. `UpdateDividers` releases and acquires the tick marks again.
- The experience bar shows text and a rested tooltip in `OnEnter`. Its `ExhaustionTick` is a button with a tooltip of its own.
- `GameRulesUtil.CanShowExperienceBar()` decides whether the game shows an experience bar: below the effective maximum level, experience gain on, no game rule against it.
- `EventRegistry` fires `EditMode.Enter` and `EditMode.Exit`.

The WowAddons index for the same build lists `StatusBar:SetRenderMode`, `Enum.StatusBarRenderMode.Radial` and `SetRadialProgressBarStartOffset`, `...EndOffset`, `...Reverse` and `...Feather` on textures, with offset 0 at the bottom. Blizzard's own UI uses radial textures in `Blizzard_Gamepad/UI/Reticle/GamepadReticle.xml`: its full circle, `LoadBar`, sets only `startOffset="0.5"`, and the half circles set `endOffset`. This supports setting only the start offset for the ring. ControllerForever uses radial textures for the same kind of ring.

Nothing above was observed in the client by us.

Observed by the user on 2026-12-30, with the ring shown after a login: the main container's experience bar, frame and tick marks were visible at alpha 1 with their mouse input off, while the second container's experience bar, never faded in, stayed at alpha 0. With the hooks on the fade in, the user saw the bar stay hidden after a reload and after tracking and untracking a reputation, and come back complete with the ring off.

## Goals / Non-Goals

**Goals:**

- Let the game's own rule decide when there is experience to show, so ring and bar never disagree.
- Change the game's bar only in ways that are undone at once and need no reload.

**Non-Goals:**

- No public API, no shared ring code in the core and no other minimap changes in this module.
- No fallback drawing for clients without radial status bars: the game's bar is the fallback.

## Decisions

### Decisions of the user

Made during intent grounding on 2026-12-30.

| # | Decision | Condition or reason | Supersedes |
| --- | --- | --- | --- |
| U1 | A minimap XP ring like ControllerForever's, with the thin width. | First request. | |
| U2 | The game's XP bar is hidden while the ring is shown. | A tracked reputation keeps its bar; the bar is restored when the ring is off. | |
| U3 | On/off is the only setting; the ring is always gold and thin. | Matches the user's saved ControllerForever settings. | |
| U4 | All effects: tip glow, sliding fill and level-up sweep. | | |
| U5 | Rested experience shows as a paler stretch. | | |
| U6 | No numbers, neither as a plate nor as a tooltip. | Turning the ring off brings the game's bar and its numbers back. | |
| U7 | The whole plan was confirmed: a module of its own, on by default for all characters, the round minimap only, no ring at the maximum level or with experience gain off, the game's bar back in Edit Mode and whenever the ring is not shown, its space left reserved, and other rings not detected. | Presented as a summary with these points. | |

### Decisions of the agent

**A module of its own, `DeckCentered_Minimap`.** It follows the family's naming. The saved variable is `DeckMinimapDB` and the provider ID `DeckMinimap`, as in the other modules. Three files: `Ring.lua` draws, `GameBar.lua` hides and restores the game's bar, `DeckCentered_Minimap.lua` reads experience, listens to events and registers the switch.

**Radial status bars over one ring picture.** The ring is a child of `Minimap`, so it moves, scales, fades and hides with it. It has a dark track texture and three radial `StatusBar`s, for rested, fill and sweep, each starting at the top. Rested is drawn from the top up to its end, below the fill. The alternative, many short line segments, needs dozens of textures and shows joints on a thin curve.

**Geometry in the minimap's units.** The band is 3 units wide with a 1 unit dark edge on both sides, and starts 108 units from the center, outside the frame art's rim: beyond half of the XML default of 215 and, by the review's measure, beyond the 105.75 units of the `c60` art. Its size derives from `Minimap:GetWidth()` and follows `OnSizeChanged`. It lies below `MinimapBackdrop`, so the compass pointer and the minimap's buttons stay on top, and takes no mouse. These numbers are a starting point that the player may want corrected after seeing it.

**Our own pictures from a script.** `tools/ring-art.lua` makes the ring and the tip's glow deterministically, as `tools/wheel-art.lua` does. The TGA writer moves out of `wheel-art.lua` into a file both load; the wheel's pictures must stay byte for byte the same. Nothing of ControllerForever's code or art is used.

**What counts as experience to show.** The ring shows when `GameRulesUtil.CanShowExperienceBar()` is true, `UnitXPMax` is above zero and no value is secret. An account whose experience is banked at a trial limit gets no ring, because the game's bar explains that state and the ring cannot.

**Events.** `PLAYER_XP_UPDATE` and `PLAYER_LEVEL_UP` may animate. `UPDATE_EXHAUSTION`, `ENABLE_XP_GAIN`, `DISABLE_XP_GAIN`, `PLAYER_MAX_LEVEL_UPDATE` and `PLAYER_ENTERING_WORLD` redraw at once. The order of the first two on a level up is not known, so the sweep starts on `PLAYER_LEVEL_UP`, and the fill restarts from the top whenever the level's maximum changes or the share drops. One `OnUpdate` runs the slide and the sweep and stops itself when both are done.

**Hide parts of the container, not the container.** The container's alpha belongs to the game's animations, and holding it at 0 would send `SetShownBar` down another path. So `GameBar.lua` sets alpha 0 on the experience bar frame of both containers. Only while a container's `shownBarIndex` is experience, it also hides that container's `BarFrameTexture` and active tick marks. It switches off mouse input on the experience bar and its `ExhaustionTick`, which would otherwise open tooltips from an invisible bar. Previous values are remembered and restored.

Hooks on each container's `ApplyPendingBarToShow` and `UpdateDividers` apply this again after the game changes bars, without timers. The hooks stay for the session and do nothing while the bar is not hidden. Hiding or reparenting the containers was rejected: Edit Mode and the bottom bars' layout depend on them.

**Hide again after a fade in.** The containers' `FadeInAnimation` has `setToFinalAlpha`, and as it ends the client writes the final alpha on every part of the container as well, past `SetAlpha` and past both hooked methods. The game starts it after `ApplyPendingBarToShow`, so the hidden bar came back at every login, reload and bar change. `GameBar.lua` therefore also hooks the animation's `OnFinished` and `OnStop`. This follows from the user's observation and from a note in ControllerForever's source about the same bars; Blizzard's source does not state it. Because a fade writes these alphas too, the value remembered for a part is replaced whenever it is found above 0 before hiding. Hiding the bar frames with `Hide` instead was rejected: the manager waits for a bar's status bar to finish animating, which a hidden one may never do.

**The ring's visibility drives the bar.** `OnShow` and `OnHide` of the ring frame, plus the two Edit Mode events, are the only inputs to hiding and restoring. A hidden minimap and the switch therefore bring the bar back the same way. At the maximum level the ring hides too and the changed values are restored, but the game shows no experience bar there. When the ring cannot be drawn, nothing is changed.

**Everything checked once, up front.** The module looks for the minimap, the radial functions, both containers and their fields before creating anything. If something the ring needs is missing, nothing is drawn or hidden. If only the bar's parts are missing, the ring is drawn and the game's bar stays.

**Combat.** `SetAlpha` is allowed on any frame. Mouse input on a protected frame cannot change in combat, so if the experience bar turns out to be protected, that part waits for the end of the fight.

**Technical corrections made while building it.** Each keeps the spec's behavior.

- `UPDATE_EXHAUSTION` moves only the rested stretch, not the fill. It can come before `PLAYER_XP_UPDATE` for the same gain, and a redraw at once would take away the slide. Events before the first `PLAYER_ENTERING_WORLD` draw nothing, so login cannot slide.
- `UNIT_LEVEL` for the player is registered too, and the level in `PLAYER_LEVEL_UP`'s payload decides about the sweep: `UnitLevel` may still be the old one during that event, as the game's own bar manager also listens for `UNIT_LEVEL`. This order was not observed in the client.
- The ring lies below the frame art by its frame strata, `BACKGROUND`. `MinimapBackdrop` is one level above `Minimap`, which leaves no room below it for the ring's four layers.
- The radial methods exist only on objects, so the up-front check creates one hidden status bar that is never drawn. It also checks that the ring picture loads, as a new file needs a client restart.
- Mouse input is read and restored as its two settings, click and motion.
- The dark edge is part of the ring picture's color, so one picture and one tint give the band and its edges.

## Risks / Trade-offs

- [Radial drawing or the ring's look differs in the client] → Requirements are checked up front, and the game's bar remains without a ring. The final reply lists what to look at in the game.
- [The ring overlaps the compass pointer or is cut off at the screen edge] → It lies below the frame art and is about 5 units wider on each side. The width is one constant.
- [A client update renames the containers' fields] → The bar is then left alone, and `tools/forever-source.ps1` reports the missing text.
- [Another addon hides or skins the same bar, or replaces the minimap] → Values are restored to what was found. ControllerForever's XP Ring is documented as a conflict. A square minimap from another addon gets a round ring; the switch turns it off.
- [Hiding the bar leaves an empty line] → Accepted in U7. Moving other bars would change the player's layout.

## Assumptions

- Experience values are readable in combat and instances. The index does not mark them as secret; a secret value hides the ring and brings the game's bar back.
- Hooking the two container methods with `hooksecurefunc` does not disturb the game's layout code.
