## Context

Source evidence from Gethe/wow-ui-source at
`2b3f09328bec9bc7ccc08aa3a15090d0307d86ac` (Forever 1.60.1 71619). Nothing was
observed in the client. Paths are under `Interface/AddOns/`; `API/` is
`Blizzard_APIDocumentationGenerated/`, `UF/` is `Blizzard_UnitFrame/`, `AC/` is
`Blizzard_AuraContainer/`.

### How Blizzard's classic party frame draws absorbs

- The party frame hands a total absorb bar and an over-absorb glow to the unit
  frame code (`UF/Mainline/PartyMemberFrame.lua:352-353`), which refreshes on
  `UNIT_ABSORB_AMOUNT_CHANGED` (`UF/Mainline/UnitFrame.lua:94`) and reads
  `UnitGetTotalAbsorbs` (`:256`).
- Order: health, heal absorb, own heals, others' heals, then the shield,
  appended to the end of the last of these (`:352-356`). It is cut to the
  missing health; when health, heals and shield reach the maximum, a glow shows
  instead of the excess (`:286-303`).
- Fill: the status atlas of the health art
  (`UF/Mainline/PartyFrameTemplates.xml:5`), tinted
  `HEALTHBAR_TOTAL_ABSORB_COLOR` (`UF/Shared/UnitFrame.xml:13-15`). Over it the
  tiled file `Interface\RaidFrame\Shield-Overlay`
  (`UF/Shared/StatusBarOverlaySegment.xml:66`), one draw sublevel higher
  (`StatusBarOverlaySegment.lua:38`).
- Glow: `Interface\RaidFrame\Shield-Overshield`, additive, 16 wide
  (`UF/Shared/UnitFrame.xml:30-31`), from 7 units inside the right end of the
  health bar (`UF/Mainline/UnitFrame.lua:49-50`). Fill, stripes and glow are cut
  by the health mask (`PartyFrameTemplates.xml:229-230`).

Blizzard's code runs secure and does arithmetic on these values; addon code
cannot.

### Weakened Soul

- Spell ID 6788. The build's spell name table holds one spell named "Weakened
  Soul" (wago.tools, `SpellName`, build 1.60.1.71619; the only other match is
  "Weakened Soul Duration Decrease", 459603), and Wowhead's Forever entry for
  6788 describes the 15 second lockout. That Power Word: Shield still applies it
  is community evidence, not source.
- The container's filter strings (`Blizzard_FrameXMLUtil/AuraUtil.lua:270-292`)
  have none that means it. `HARMFUL|RAID` holds only removable debuffs.
- Candidate filters can name spell IDs, but for a harmful aura on a unit the
  player can assist they apply only to spells the game marks
  `NeverSecret` (`AC/Blizzard_AuraContainerUtil.lua:52-80`). Otherwise an
  include list rejects the aura outright (`:106-111`), in and out of combat.
  The source does not list which spells are marked.
- A third party's client probe on Forever reports that a harmful group filtered
  by spell ID stays empty while unfiltered groups show Weakened Soul
  (github.com/issachar-vin/healium-forever, pull request 13, 2026-12-02), and
  other Forever addons fall back to matching "a player's debuff of 15 seconds or
  less". No source found says 6788 was marked since.
- `isPriorityAura` covers Forbearance for paladins and the game's unpublished
  priority list, not a chosen spell
  (`Blizzard_FrameXMLUtil/Mainline/AuraUtil.lua:1-19`).

## Goals / Non-Goals

**Goals:** see proposal.md. No health, heal or absorb value read, compared or
computed by addon code.

**Non-Goals:** Weakened Soul or any stand-in for it, heal absorbs, a shield
amount as text, shield estimates, a new switch, changes to aura icons.

## Decisions

### Decision log

"Player" is the addon's owner, whose words reached the planner through the lead
session. "Lead" is the lead session and "Planner" the planning agent (Sonnet
5.6); their choices are not confirmed by the player.

| # | Decision | By | Reason | Conditions / supersedes |
| --- | --- | --- | --- | --- |
| 1 | "Add Absorb shields and power word shield debuff to party frames" | Player, 2027-01-02 | Requested | |
| 2 | The debuff meant is Weakened Soul | Lead | It stops a new Power Word: Shield | The lead's reading, not the player's words |
| 3 | Weakened Soul shows for every teammate who has it, whatever the player's class, under the aura switch, once, in the debuff line | Lead | Scope of the request | Applies only if it can be selected; see 5 |
| 4 | Absorbs belong with the incoming heals and use their switch | Lead | One health bar feature | |
| 5 | Leave Weakened Soul out; no substitute | Planner, applying the lead's rule for an unsafe source | No filter selects it (see Context) | Open for the player: see Open Questions. Suspends 3 |
| 6 | Extend the heal calculator with `GetDamageAbsorbs`, clamped to `MissingHealth` | Planner | The clamp is Blizzard's rule, done by the game; no second mechanism | |
| 7 | Chain the shield bar to the end of the others' heal fill | Planner | Blizzard's order without arithmetic | Supersedes, for this bar only, the caution in `add-party-frame-incoming-heals` against chaining off a possibly empty fill |
| 8 | Stripes are a second status bar with a tiled texture | Planner | A bar at zero draws nothing; no dependence on the fill's size | |
| 9 | Switch label "Party frame incoming heals and absorbs"; saved key `heals` unchanged | Planner | The label must say what it hides | |
| 10 | No heal absorbs | Planner | The request names absorb shields; heal absorbs take from heals and already lower them | |

### Calculator

`SetDamageAbsorbClampMode(Enum.UnitDamageAbsorbClampMode.MissingHealth)`, which
clamps to the health missing after incoming heals
(`API/UnitHealPredictionCalculatorSharedDocumentation.lua:13`). After the
existing `UnitGetDetailedHealPrediction` call (`API/UnitDocumentation.lua:1257`),
`GetDamageAbsorbs()` returns `amount` and `clamped`
(`API/UnitHealPredictionCalculatorAPIDocumentation.lua:86-100`). Both may be
secret: `amount` passes into `SetValue` of the two bars, `clamped` into
`SetAlphaFromBoolean(clamped, 1, 0)` on the glow, which takes secrets from addon
code (`API/SimpleRegionAPIDocumentation.lua:134-144`). Neither is tested,
compared or defaulted. Dead and offline members get literal zeros and a plain
alpha of 0, in the branch on the existing plain flags.

`UNIT_ABSORB_AMOUNT_CHANGED` (`API/UnitDocumentation.lua:4093`) joins
`Heals.events`; every unit event already runs the whole refresh.

### Bars and glow

Both new bars are `StatusBar` children of the health bar, 70x10, no mouse, fill
masked by the health mask, anchored `TOPLEFT`/`BOTTOMLEFT` to the right corners
of `healAll`'s fill:

- `absorb`, level +3 above the health bar: status atlas, shield color.
- `absorbStripes`, level +4: the overlay file, `SetHorizTile` and
  `SetVertTile` (`API/SimpleTextureBaseAPIDocumentation.lua:451,647`), untinted.

The glow is a texture of `absorbStripes` in layer `OVERLAY`, masked, 16 wide,
additive, anchored to the health bar's right end as above. The frame with the
target mark and status text moves from +3 to +5; the marks and role frames
follow it as now.

`healAll`'s fill is the end of "health and heals": with no heal its width is
zero at the health fill's end. The established unit frame framework oUF chains
its damage absorb bar to the heal bar's fill in the same way
(`elements/health.lua` in oUF's documentation).

Alternative: anchor the shield to the health fill under the heals, rejected: a
shield smaller than the heals would be hidden.

### Color

`HEALTHBAR_TOTAL_ABSORB_COLOR` comes from client color data like the heal
colors; a missing one is replaced by white.

### Availability and switch

The shield parts are made only when the heal prediction is, and also
`GetDamageAbsorbs`, `SetDamageAbsorbClampMode` and the damage absorb clamp enum
exist. Then the event is registered. `Heals.SetShown` shows or hides them with
the heal bars; the glow is a child of the stripes bar and goes with it. Bars are
ordinary frames, so this works in combat and under open targeting.

### Tests

The mock's calculator gets the two methods, with secret results in combat, and
fails on other names. Lua 5.1 cannot trap a secret in a condition, so a test
also reads `Heals.lua` and fails if a calculator result is used anywhere but as
an argument of a widget setter.

## Risks / Trade-offs

- [The source does not show that the server reports an amount for Power Word:
  Shield] → The game's own party frames rely on the same number; estimate
  nothing.
- [An empty heal fill could keep an old width in the client, moving the shield
  right] → The mask keeps it inside the bar; only the client shows it.
- [A tiled status bar texture may look stretched] → Looks only; the shield
  color segment below stays.
- [At exactly full with the shield, the glow does not show, while Blizzard's
  does] → Accepted; the calculator reports only an excess.

## Assumptions

- The pinned source matches the installed client.

## Open Questions

For the player; none blocks the shield:

- Weakened Soul: leave it out, or accept an approximate icon ("a debuff cast by
  a player that lasts 15 seconds or less"), which would also show other short
  debuffs cast by players? An exact one needs the game to mark spell 6788 never
  secret: `/dump C_Secrets.GetSpellAuraSecrecy(6788)` answers 0 if it does.
