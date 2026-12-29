# Design

## Context

Source evidence from Gethe/wow-ui-source at
`2b3f09328bec9bc7ccc08aa3a15090d0307d86ac` (Forever 1.60.1 71619). Nothing was
observed in the client. Paths are under `Interface/AddOns/`; `API/` is
`Blizzard_APIDocumentationGenerated/`, `UF/` is `Blizzard_UnitFrame/`.

Blizzard's frames:

- `UF/Mainline/UnitFrame.lua:243-255` (classic party, player, target, pet):
  reads `UnitGetIncomingHeals`, clamps in Lua (overflow 1.0, `:242`) and draws
  own heals, then the rest. `UF/Shared/CompactUnitFrame.lua:1185-1201` does the
  same with overflow 1.05 (`:1199`). Both run secure code, so they may do math
  on values addon code cannot.
- Fill atlas `UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Status`
  (`UF/Mainline/PartyFrameTemplates.xml:5`), tinted
  `HEALTHBAR_MY_HEAL_PREDICTION_COLOR` and
  `HEALTHBAR_OTHER_HEAL_PREDICTION_COLOR` (`UF/Shared/UnitFrame.xml:5,10`) and
  covered by the health mask (`PartyFrameTemplates.xml:226-227`).

Our frame: `button.health` is a 70x10 `StatusBar` with a mask; a frame two
levels above it holds the target mark and the status text.

## Goals / Non-Goals

**Goals:** see proposal.md. No heal or health value read, compared or computed
by addon code.

**Non-Goals:** estimates for heals over time, absorbs, heal absorbs, overheal
display, settings for colors or size, other party frame features.

## Decisions

### Decision log

"Player" is the addon's owner, whose choice reached the planner through the lead
session. "Lead" is the lead session and "Planner" the planning agent (Sonnet
5.6); their choices are not confirmed by the player.

| # | Decision | By | Reason | Conditions / supersedes |
| --- | --- | --- | --- | --- |
| 1 | Party frames show incoming heals | Player, 2026-12-29 | Requested | |
| 2 | Two overlaid bars fed by the heal prediction calculator, own heals over all heals | Lead, from the planner's research | No arithmetic on secrets, no chaining off a possibly empty fill | |
| 3 | Clamp to missing health; nothing when dead or offline | Lead | Stays inside the art; a dead member cannot be healed | |
| 4 | Classic art and Blizzard's prediction colors | Lead | Matches the classic frames | |
| 5 | Account-wide switch, on by default, next to the aura switch, in the current settings structure | Lead | Family rule: individual opt-outs | |
| 6 | No heal-over-time estimates, absorbs or overheal display | Lead | Scope | |
| 7 | Plain anchoring to the health fill; no clip frame | Planner, on the lead's request to settle it | See "Anchor on the secret fill" | |
| 8 | The frame with target mark and status text moves one level up | Planner | Keeps both heal bars above the health bar and below the mark | |
| 9 | Do not follow the game's `raidFramesDisplayIncomingHeals` | Planner | Decision 5 gives the module its own switch; Blizzard's classic frames ignore that CVar too | |
| 10 | A missing color global gets a color of the module's own instead of turning heals off | Lead, from the independent review | The source only names the globals | Narrows "Missing API" |
| 11 | Refresh on `UNIT_HEAL_ABSORB_AMOUNT_CHANGED` too | Lead, from the independent review | The calculator reduces the amount by heal absorbs; Blizzard refreshes on it | |

### Calculator instead of raw values

| Call or result | Secret to addon code | Use |
| --- | --- | --- |
| `UnitHealth` (`API/UnitDocumentation.lua:1526`), `UnitGetIncomingHeals` (`:1269`) | Always (`SecretReturns`) | Health already passes into the bar; the raw heal call is not used |
| `UnitHealthMax` (`:1472`) | For units that are not player-controlled; treated as possibly secret | Passes into `SetMinMaxValues` |
| `UnitGetDetailedHealPrediction(unit, "player", calc)` (`:1257`) | Returns nothing; fills the calculator | Plain unit strings as arguments |
| `calc:GetIncomingHeals()` | `amount`, `amountFromHealer`, `amountFromOthers`, `clamped`: not annotated in the docs; treated as secret | The first two pass into `SetValue` |

No result is compared, tested for truth, defaulted with `or`, added or
formatted. For a dead or offline member the code writes literal zeros in a
branch on the existing plain `dead` and `offline` flags, instead of the results.
`SetValue` and `SetMinMaxValues` accept secrets from addon code
(`AllowedWhenTainted`, `API/SimpleStatusBarAPIDocumentation.lua:229,355`).

One calculator serves all four buttons, set up once:
`SetIncomingHealClampMode(Enum.UnitIncomingHealClampMode.MissingHealth)` and
`SetIncomingHealOverflowPercent(1.0)`; those setters take no secrets.

Alternative: `UnitGetIncomingHeals` twice, as Blizzard does, rejected: the clamp
needs subtraction and `others` needs `all - mine`.

### Two bars over one start point

Each button gets `healAll` and `healMine`, `StatusBar` children of
`button.health`, 70x10, with the status atlas, the health mask on their fill,
no mouse, and `TOPLEFT`/`BOTTOMLEFT` on the health fill's right corners.
`healAll` is one level above the health bar in the others' color and shows
`amount`; `healMine` is one level above that in the own color and shows
`amountFromHealer`. What remains visible is own heals, then others.

Alternative: the others' bar anchored to the own bar's fill, rejected: an empty
fill may keep an old width, and code cannot test for zero.

### Anchor on the secret fill

The fill's size is secret, so anything anchored to it has secret geometry.

- Nothing is blocked: `SetPoint` takes the region, not a secret
  (`API/SimpleScriptRegionResizingAPIDocumentation.lua`, `SetPoint`,
  `AllowedWhenUntainted`), and the bars are not protected.
- The documented effect of secret anchoring is that geometry getters return
  secrets (`SecretWhenAnchoringSecret`,
  `API/SecretPredicatesDocumentation.lua:75-78`). Our code reads no geometry of
  the bars. The effect goes to what is anchored to them, not up to the health
  bar or the button.
- Blizzard anchors its prediction masks to the health fill
  (`UF/Shared/StatusBarOverlaySegment.lua:75-76`), from secure code. Its unit
  frames use masks, not clipping.
- Reference only (no code reused; EllesmereUI 10.2.7 as installed):
  `EllesmereUI_Glows.lua:920-926` and `EUI_RaidFrames_Absorb.lua:175-178` report
  that a `SetClipsChildren` bound anchored to a secret rect stops drawing its
  children in restricted content, while masks keep rendering. ControllerForever
  4.2.9 anchors its heal bar straight to the health fill
  (`ControllerForever_CFFrames.lua:1564`).

Chosen: plain `StatusBar` anchored to the fill, shaped by a mask that is
anchored to the health bar itself, with no `SetClipsChildren` anywhere. The
missing-health clamp makes clipping unnecessary.

Alternatives: a clip frame over the missing health, rejected on the report
above. No anchor to the fill (one bar behind the health showing health plus
heals), impossible: it needs the sum of two secrets.

### Events and order

`UNIT_HEAL_PREDICTION` joins the unit events, and so does
`UNIT_HEAL_ABSORB_AMOUNT_CHANGED`: `amount` includes reductions from heal
absorbs (`API/UnitHealPredictionCalculatorAPIDocumentation.lua:186`), and
Blizzard refreshes on it (`UF/Mainline/UnitFrame.lua:87`). Every unit event already runs the
whole `Refresh`, which now also sets maximum and heals from a fresh calculator
fill, so the order in which health and prediction events arrive does not matter.
Between them the bars stay joined to the health fill by their anchor. Roster
changes and `OnShow` refresh too, so a new member never keeps the old one's
heals.

### Missing API

Heal bars are created, and the two heal events registered, only when
`CreateUnitHealPredictionCalculator`, `UnitGetDetailedHealPrediction`, the clamp
enum and the three calculator methods exist. Otherwise the heal code does
nothing.

The two color globals are only named in the source (`UF/Shared/UnitFrame.xml`);
they come from client color data. A missing one is replaced by a `CreateColor`
value: pale cyan for own heals, blue for others', both unlike the green health
fill. The switch stays in the settings, as the aura switch
does without its container.

### Secure frames, targeting and deferral

The bars are ordinary frames below `button.health`. They are created and
anchored once at load and never moved. The switch only shows or hides them, so
it applies at once. `Targeting.lua`, the layout step, unit watch and the combat
deferral are untouched; nothing protected is anchored to a heal bar.

### Code placement

A new `Heals.lua` beside `Auras.lua`, with attach, refresh and shown, loaded
before the main file. The main file keeps the health mask on the button, calls
the three functions and registers the switch `heals` in the same way as `auras`,
with `parent = "enabled"`: "Party frame incoming heals" / "Eingehende Heilung an
Gruppenfenstern".

## Risks / Trade-offs

- [Source cannot show which heals the server reports; heals over time are
  expected to be missing] → State it in the README; estimate nothing.
- [A bar anchored to the secret fill may not draw in restricted content] → No
  clip frame; if it fails, only the heal segments are missing.
- [The calculator may use another health value than the bar's predicted
  `UnitHealth`] → The health mask cuts anything past the art.
- [The overflow value 1.0 meaning "no overflow" comes from the parameter's
  description, and Blizzard has no caller] → The mask cuts overflow anyway.
- [Test secrets cannot catch `if secret` or `==`] → Keep the results in one
  function that only passes them on; review it for that.
- [Prediction is off in Blizzard's raid frame options but on here] → The module's
  switch turns it off.
