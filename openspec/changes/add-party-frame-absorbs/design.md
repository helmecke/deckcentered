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

### Candidate filters that need no spell identity

- `isFromPlayerOrPlayerPet` (`AC/Blizzard_AuraContainerUtil.lua:141`),
  `maxDuration` (`:161-166`, inclusive, permanent auras always out) and
  `excludeDispelTypes` (`:114-118`) apply outside the identity check, so they
  work on a teammate's debuffs. `AC/Blizzard_CustomAuraContainer.lua:72-142`
  accepts all three. The flag means cast by any player or their pet.
- A leading `!` negates a filter component
  (`Blizzard_FrameXMLUtil/AuraUtil.lua:294-318`), and `AddAuraGroup` checks
  filter strings with that function (`AC/Blizzard_CustomAuraContainer.lua:288`).
  Blizzard's `Blizzard_DeprecatedAuraFilters/Deprecated_AuraFilters.lua:8` uses
  `!CANCELABLE`. How the engine evaluates it is not in the source.
- Two groups of one container flow on one line in the order added, with the
  first group's element spacing between them, and an empty group takes no room
  (`Blizzard_SharedXMLBase/AnchorUtil.lua:637-735`,
  `AC/Blizzard_CustomAuraContainer.lua:675-750`). The limit is per group
  (`AC/Blizzard_AuraContainerGroups.lua`, `RefreshAuraGroup`); no option limits
  a container or a line.
- The healium-forever author reports from a probe in the Forever client
  (github.com/issachar-vin/healium-forever, pull request 13) that
  `isFromPlayerOrPlayerPet` shows Weakened Soul from any priest, and now and
  then Forbearance or Recently Bandaged. Only the idea is taken; no code.
- Spell data of build 1.60.1.71619 (wago.tools, `SpellMisc`, `SpellDuration`,
  `SpellCategories`): Weakened Soul (6788) lasts 15 s, has no dispel type and
  mechanic 19 (shielded). Forbearance (25771) and Recently Bandaged (11196) last
  60 s, so the limit of 15 s drops both.

## Goals / Non-Goals

**Goals:** see proposal.md. No health, heal or absorb value read, compared or
computed by addon code.

**Non-Goals:** heal absorbs, a shield amount as text, shield estimates, a new
switch, changes to the buff icons.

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
| 5 | Leave Weakened Soul out; no substitute | Planner, applying the lead's rule for an unsafe source | No filter selects it (see Context) | Superseded by 11 |
| 6 | Extend the heal calculator with `GetDamageAbsorbs`, clamped to `MissingHealth` | Planner | The clamp is Blizzard's rule, done by the game; no second mechanism | |
| 7 | Chain the shield bar to the end of the others' heal fill | Planner | Blizzard's order without arithmetic | Supersedes, for this bar only, the caution in `add-party-frame-incoming-heals` against chaining off a possibly empty fill |
| 8 | Stripes are a second status bar with a tiled texture | Planner | A bar at zero draws nothing; no dependence on the fill's size | |
| 9 | Switch label "Party frame incoming heals and absorbs"; saved key `heals` unchanged | Planner | The label must say what it hides | |
| 10 | No heal absorbs | Planner | The request names absorb shields; heal absorbs take from heals and already lower them | |
| 11 | Show Weakened Soul through a harmful group with `isFromPlayerOrPlayerPet` and `maxDuration = 15`, in the debuff line | Lead | The two filters work on a teammate (see Context); the client probe is a third party's | Supersedes 5, brings 3 back. Not confirmed by the player |
| 12 | One slot of it after four removable debuffs | Planner, applying the lead's rule of at most five icons | No limit spans two groups | A fifth removable debuff no longer shows |
| 13 | Exclude removable, crowd control and dispel-typed debuffs from it | Planner, within the lead's rule to narrow only at no cost | Weakened Soul is none of these | |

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

### Short debuffs cast by players

A second group `lockout` in the debuff container, added after `debuffs`:

- filter `HARMFUL|!RAID|!CROWD_CONTROL`, so no aura is in both groups and no
  stun or fear takes the slot;
- `candidateFilters`: `isFromPlayerOrPlayerPet = true`, `maxDuration = 15`,
  `excludeDispelTypes` Magic, Curse, Disease, Poison and Bleed;
- `maxFrameCount` 1, `debuffs` 4, so the line keeps at most five icons and four
  removable debuffs never hide Weakened Soul;
- `ExpirationOnly` reversed, so the one lasting longest takes the slot: Weakened
  Soul starts at the full 15 s;
- the same setup as a debuff icon. The switch hides the container as before.

One container keeps the anchoring untouched: it centers in the row and sits by
the column as before, and an empty group leaves no gap.

The group is off while the client does not see the member, like the buffs. The
source does not show whether the client knows then who cast a debuff, so the
guard is on the safe side. Removable debuffs stay on.

Alternatives: a container of its own, rejected: a second anchor chain to center
one line. Five removable slots and one more, rejected: six icons are wider than
a frame. One group for both, impossible: candidate filters all have to hold.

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

The mock's container gets negated filters, the crowd control filter, the three
candidate filters and the sort direction, and fails on other names. An unseen
member's debuffs pass the player filter there, the worst case.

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

- [Another debuff passes: cast by a player or pet, 15 s or less, not removable
  by the player, no crowd control, no dispel type, for example a snare or a
  physical damage effect in PvP] → It shows in the slot and can keep Weakened
  Soul out while it lasts longer; the README says so.
- [With one slot, a fifth removable debuff is not shown] → Four still show.
- [The client evaluates `isFromPlayerOrPlayerPet` or the negated filters
  differently than the source and the third party's probe suggest] → No error is
  expected; the icon is missing or an extra one shows. Only the client shows it.

## Assumptions

- The pinned source matches the installed client.

## Open Questions

None. The Weakened Soul question was decided by the lead (decision 11).
