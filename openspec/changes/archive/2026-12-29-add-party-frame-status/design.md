# Design

## Context

Source evidence from Gethe/wow-ui-source at
`2b3f09328bec9bc7ccc08aa3a15090d0307d86ac` (Forever 1.60.1 71619). Nothing was
observed in the client. Paths are under `Interface/AddOns/`; `API/` is
`Blizzard_APIDocumentationGenerated/`, `UF/` is `Blizzard_UnitFrame/`.

Our frame is a 120x53 `SecureUnitButtonTemplate` button. Its art, portrait,
name, bars, mark frame and aura container are its own regions and children; the
incoming heal bars are children of its health bar. The portrait is 37x37 at
7,-6 from the top left; name and bars start at x 44 and further right. Aura
icons lie above the button (row) or right of it (column), outside it.

## Goals / Non-Goals

**Goals:** see proposal.md. No secret value read, compared or computed.

**Non-Goals:** sounds, tooltips, a resurrection offer timer, a rez-spell range
check, fade animations, settings for size, color or place.

## Decisions

### Decision log

"Player" is the addon's owner, whose choice reached the planner through the lead
session. "Lead" is the lead session and "Planner" the planning agent (Sonnet
5.6); their choices are not confirmed by the player.

| # | Decision | By | Reason | Conditions / supersedes |
| --- | --- | --- | --- | --- |
| 1 | Add range fading, ready check marks, incoming resurrection and summon in one icon slot, and an aggro mark | Player, 2026-12-29 | Chose all recommended features | |
| 2 | Built after `add-party-frame-incoming-heals`, delta on top of it | Lead | Same checkout and requirement | |
| 3 | Few switches in the current settings structure, on by default | Lead | Family rule and a short page | |
| 4 | Two switches: fading, and all marks together | Planner | See "Switches" | |
| 5 | Fade the secure button itself to 0.5 | Planner | `SetAlpha` is not protected; no restructuring | If the client refuses it, a later change fades a child |
| 6 | Unknown range and offline show fully; another phase fades | Planner | As Blizzard's compact frames for range; "Offline" already says it | |
| 7 | Ready check, summon and resurrection share one slot on the portrait, in that order | Planner | One free place; a ready check is short and asks for an answer | |
| 8 | Marks stay 10 s after a check ends, without fading out | Planner | Blizzard's party frames use 10 s; the fade adds code only | |
| 9 | No icon while a resurrection offer waits for acceptance | Planner | The game reports the cast only; no own timer | |
| 10 | Aggro is threat state 2 or 3; a crossed-swords badge, no red outline | Planner | See "Aggro" | |
| 11 | Marks ignore the frame's fading | Planner | Blizzard's ready check mark does (`UF/Shared/CompactUnitFrame.xml:87-90`) | |
| 12 | Finished ready check marks stay the full 10 s through group changes | Lead | The spec holds; same rule as Blizzard's compact frames | Narrows "`GROUP_ROSTER_UPDATE` and `PLAYER_ENTERING_WORLD` query too" |
| 13 | A held mark is dropped when the frame's member changes | Lead, from the independent review | A mark must not move to another member; `UnitGUID` is readable for party members | A secret GUID keeps decision 12 alone |

### Range

| Item | Evidence | Use |
| --- | --- | --- |
| `UnitInRange(unit)` | `inRange, checkedRange`, both secret (`SecretReturns`, `API/UnitDocumentation.lua:1700-1714`) | Passed on only |
| `C_CurveUtil.EvaluateColorValueFromBoolean` | Takes a secret boolean from addon code (`API/CurveUtilDocumentation.lua:49-64`) | Turns the two booleans into one alpha |
| `Frame:SetAlpha` | Not a protected function; takes secrets (`API/SimpleFrameAPIDocumentation.lua:1134-1143`; protected ones carry `IsProtectedFunction`, as at `:20`) | On the button, also in combat |
| `UNIT_IN_RANGE_UPDATE` | Secret payload (`API/UnitDocumentation.lua:4329-4337`); Blizzard registers it per unit (`UF/Shared/CompactUnitFrame.lua:366`) | `RegisterUnitEvent`, payload ignored |

Alpha is `value(checked, value(inRange, 1, 0.5), 1)`, which is Blizzard's rule
"faded when checked and not in range" (`UF/Shared/CompactUnitFrame.lua:1048-1065`)
without reading either value. 0.5 is Blizzard's alpha (`:1065`). No polling: the
event plus every refresh the frame already runs.

Fading the button fades everything below it: art, portrait, name, bars, heal
segments, target mark, status text and the aura container's icons. That the
engine's aura icons inherit the alpha is inferred.

- Offline (`UnitIsConnected` plainly false): alpha 1.
- Dead: the game's answer as it is; no rez-spell check.
- Another phase: a plain non-nil `UnitPhaseReason` fades
  (`SecretWhenUnitIdentityRestricted`, `API/UnitDocumentation.lua:2651`); a
  secret one is ignored. Event `UNIT_PHASE`.

Alternative: fade a non-secure child that holds all regions, rejected: it moves
every existing region, the heal bars and the aura container, for a restriction
the source does not show. Alternative: `SetAlphaFromBoolean(inRange)`, as
installed addons do, rejected: it also fades a member whose range was not
checked.

### Ready check

`GetReadyCheckStatus` is not in the generated docs; Blizzard calls it
(`UF/Shared/CompactUnitFrame.lua:1371`, `UF/Mainline/PartyMemberFrame.lua:575`).
Its secrecy is therefore unknown: a secret answer counts as none, and it is
checked with `issecretvalue` before any comparison or table lookup. States
`ready`, `notready`, `waiting` map to `UI-LFG-ReadyMark-Raid`,
`-DeclineMark-Raid`, `-PendingMark-Raid` (the atlases behind
`UF/Shared/CompactUnitFrame.lua:2112-2124`).

Events (`API/PartyInfoDocumentation.lua:839-868`): `READY_CHECK` and
`READY_CHECK_CONFIRM` query every frame; payloads are not read (`READY_CHECK`'s
is secret under chat messaging lockdown). `GROUP_ROSTER_UPDATE` and
`PLAYER_ENTERING_WORLD` query too. On `READY_CHECK_FINISHED` nothing is queried:
a stored `waiting` becomes `notready`, and the stored states are dropped after
10 s (`DEFAULT_READY_CHECK_STAY_TIME`,
`Blizzard_FrameXMLBase/Constants.lua:378`), unless a newer check started.

While they are held, only a new `READY_CHECK` queries again; roster updates,
entering the world and late confirms keep them. Blizzard's compact frames do the
same: `CompactUnitFrame_UpdateReadyCheck` returns while the mark decays and no
check runs (`UF/Shared/CompactUnitFrame.lua:1366-1374`). The module knows a new
check from its event instead of `GetReadyCheckTimeLeft`.

A frame whose unit no longer exists drops its mark, and so does a frame whose
member changed: the answer is kept with `UnitGUID`, which is secret only for
units that are neither player-controlled nor in the party or raid
(`API/UnitDocumentation.lua:1241`, `API/SecretPredicatesDocumentation.lua:129-132`).
A member who moves to another place shows no mark for the rest of the hold. If
either GUID is secret, the mark stays with the place, as on the compact frames,
which reset it only when a frame's unit token changes
(`CompactUnitFrame_SetUnit`, `:240-248`).

Alternative: Blizzard's `ReadyCheckStatusTemplate` and `ReadyCheck_*` functions,
rejected: they own the frame's `OnUpdate` and hiding, which a slot shared with
two other marks would have to work around.

### Resurrection and summon

- `UnitHasIncomingResurrection` is not in the generated docs; Blizzard calls it
  (`UF/Shared/CompactUnitFrame.lua:1473`). Only a plain true counts. Event
  `INCOMING_RESURRECT_CHANGED` (`API/UnitDocumentation.lua:3622`). Atlas
  `RaidFrame-Icon-Rez`.
- `C_IncomingSummon.HasIncomingSummon` and `IncomingSummonStatus` carry no
  secret annotation (`API/IncomingSummonDocumentation.lua:11-38`); still guarded
  with `issecretvalue`. Event `INCOMING_SUMMON_CHANGED`
  (`API/UnitDocumentation.lua:3632`). Atlases
  `RaidFrame-Icon-SummonPending`, `-Accepted`, `-Declined`
  (`UF/Shared/CompactUnitFrame.lua:1416-1431`).

Both end when the game stops reporting them. The "Dead" text sits on the health
bar and the icon on the portrait, so neither changes the other.

### Aggro

`UnitThreatSituation(unit)` is `SecretWhenUnitThreatStateRestricted`
(`API/UnitDocumentation.lua:3279-3292`), and that predicate says queries with a
single unit token are generally not secret
(`API/SecretPredicatesDocumentation.lua:160-162`). The mark is therefore
feasible. It needs a comparison, so a secret or nil result shows nothing and is
checked first. An installed addon treats it the same way. Events:
`UNIT_THREAT_SITUATION_UPDATE` per unit
(`UF/Shared/CompactUnitFrame.lua:349`), plus every refresh.

States 2 and 3 mean the member is the one being attacked. State 1, more threat
than the tank without being attacked, shows nothing: a mark that means "heal or
help this one" should not warn of what has not happened. Blizzard's classic
frames mark from 1 (`UF/Mainline/UnitFrame.lua:1020-1022`).

Look: atlas `UI-HUD-UnitFrame-Player-CombatIcon`, the game's crossed swords
(`UF/Mainline/PlayerFrame.xml:360`), 16x16, centered on the portrait's bottom
left corner. It differs from the yellow outline by shape and place.

Alternative: the classic frames' red flash `...-PortraitOn-InCombat`
(`UF/Mainline/PartyFrameTemplates.xml:113`), rejected: it is an outline along the
same edge as the yellow target mark and differs from it by color.

### Layout

One frame per button, child of the button above its mark frame, without mouse,
with `SetIgnoreParentAlpha(true)`, holds two textures:

- slot, 22x22, centered on the portrait (x 14.5 to 36.5, y -13.5 to -35.5);
- aggro badge, 16x16, on the portrait's lower left (x -2 to 14, y -29 to -45;
  moved up when the row's buffs came below the frames).

Both stay left of the name and bars (x 44 and more) and inside the button's
height, so no aura icon is touched in either layout.

### Switches

`range` "Party frame range fading" / "Gruppenfenster außer Reichweite
abdunkeln" and `marks` "Party frame status marks" / "Statussymbole an
Gruppenfenstern", after the `heals` switch, `parent = "enabled"`, default on.

Fading changes how a whole frame looks, so it is a choice of its own. The three
marks are small icons about the same question, what is happening to this member,
and one switch keeps the page short. One switch for all four would force a player
who dislikes fading to lose ready check marks, which the compact frame no longer
shows. Four switches would add more rows than the page needs.

Both act on our own unprotected state (alpha and textures), so they apply at
once, also in combat and under open party targeting.

### Code placement and missing APIs

A new `Status.lua` beside `Heals.lua` with attach, refresh and the two setters,
loaded before the main file. Its per-button frame registers its own events and
repaints only its button, ignoring payloads. The main file calls attach and
refresh and registers the switches.

Each part is set up, and its events registered, only when its calls exist
(registering an unknown event raises an error): fading needs `UnitInRange` and
`EvaluateColorValueFromBoolean`, phase `UnitPhaseReason`, each mark its own call.
Secure attributes, clicks, anchoring, `Targeting.lua`, unit watch and the combat
deferral are untouched.

## Risks / Trade-offs

- [The client might refuse a secret alpha on a secure button, or block it in
  combat, although the docs do not say so] → One call site; a later change can
  fade a child instead.
- [The range the game checks may not match a healing spell's] → Show what the
  game reports, as Blizzard does.
- [Ready check or resurrection results may be secret] → No mark; no error.
- [Threat may be secret in instances despite "generally not"] → No badge there.
- [Marks ignore parent alpha, so they also stay when something fades the whole
  UI by alpha] → Accepted; hiding the UI still hides them.
- [Atlas looks and sizes are unseen] → Names are from Blizzard's source.
