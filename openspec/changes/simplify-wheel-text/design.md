# Design

## Context

See [proposal.md](proposal.md) for motivation and the [controller-wheel delta](specs/controller-wheel/spec.md) for behavior.

`DeckCentered/WheelRing.lua` draws every shared wheel. Above the ring are `header`, `headerBar`, `groupLabel`, `dotRow`, `pageLeft` and `pageRight`; below it `footerBar`, `selected` and `prompts`. `Party` puts the spell name into `groupLabel`, and `Highlight` puts the aimed name or the empty message into `selected`. `Wheel.lua` and `SecureWheel.lua` build the close hint and pass it in. The ring art is open to about 73 units from the center.

A party wheel's spell is the ring's `spell` attribute, a name or an ID. A change of it already redraws the wheel. `C_Spell.GetSpellTexture` and `C_Spell.GetSpellName` take either, may return nothing and allow tainted callers (Forever `1.60.1 (71619)` API documentation).

## Goals / Non-Goals

**Goals:** remove the text that the confirmed behavior drops, along with the strings, parameters and frames that only served it.

**Non-Goals:** any greying, a dispel marker, a setting, D-pad actions or a hook for them, a change of the layout fit.

## Decisions

### Confirmed with the user

All recorded on 2026-12-26.

| # | Who | Decision | Reason, conditions and what it supersedes |
| --- | --- | --- | --- |
| 1 | User, original request | Spell icon and name in the middle; grey out members who already have the pressed buff for more than 5 minutes; for dispels grey out members without a debuff to remove. | Starting point. |
| 2 | User | In fights, keep the state from before the fight. | Superseded by 4. |
| 3 | User | Buffs still open the wheel and grey nobody. The user first asked "don't implement, party seams not appropriate, what do you think?" and then chose this. | Lead's reason in support: group versions and ranks would need a list, for little gain on hour-long buffs. Supersedes the buff part of 1. |
| 4 | User | No greying for dispels. | Reason presented: addon code cannot read party auras in fights nor change what a pick does there, and before a fight almost nobody has a debuff, so a frozen state would mislead. The aura limit rests on Blizzard API documentation and in-game notes in ControllerForever's source; not tested by us. Supersedes the dispel part of 1, and 2. |
| 5 | User | The spell name shows only in the middle, no longer above the ring. | Supersedes the name above the ring from `add-party-wheel`. |
| 6 | User | "Wheels with no extra action don't need bottom tooltip, Wheels with no Pages don't need Top tooltip". Later clarified with a screenshot: "action" means D-pad actions such as Emotes and Sit/Stand. | Supersedes the earlier plan to keep "Party" above and the aimed name below. The user was told this removes the aimed name, the title of one-page wheels and the close hint, and confirmed. |
| 7 | Lead proposed, user confirmed | The empty message moves to the middle. | Its place below the ring is removed by 6. |

Also out of scope as confirmed: any greying, a dispel marker, a new setting, D-pad actions.

### Lead's technical decision

- Size and position of the wheel stay as they are: the `FIT_*` values are not changed, although less is drawn above and below the ring.

### Implementation choices

- **The middle.** One icon of 40 units, 18 above the center, and one text of 120 units width hanging from 6 below the center, centered, at most two lines. Both lie within 73 units of the center. `Party` sets them; `Render` hides the icon and clears the text. A spell without a texture hides the icon; one without a name leaves the text empty.
- **Empty message.** Its own text at the center, 120 units wide, at most three lines, so that it does not sit where the spell's name hangs. `Highlight` sets it from the entry count, so it clears with entries and on a party wheel. Three lines of 120 fit the hub and the German "Keine Addon-Fenster registriert"; a longer `emptyText` from an addon is cut off.
- **Top block.** `Render` shows its parts only when `#data.pages > 1`; `Party` always hides them. `headerBar` must be hidden too, and shown again on the next wheel with pages. The shoulder prompts are part of the block, so they keep following whether the shoulders are bound.
- **Passing the spell.** `SecureWheel.lua` passes the spell attribute to `party`, which asks `C_Spell` for texture and name. This keeps both lookups in the drawing. `party` no longer takes the wheel's data, whose title it was the only use of.
- **Removed.** `footerBar`, `selected`, `prompts`, the `close` argument of `render` and `party`, the close-hint code in `Wheel.lua` and `SecureWheel.lua`, and the strings `wheelAim` and `wheelLauncherClose`. `labels.close` and `ns.WheelGlyph` stay: the settings window and the shoulder prompts use them. In `Wheel.lua`, the redraw after a binding change stays for the shoulder prompts.

## Risks / Trade-offs

- [No text names the aimed entry] → Slot labels and member names are on the ring and the aim is marked there. Accepted by the user (6).
- [No hint says how to aim or close] → Accepted by the user (6); the READMEs describe both.
- [A long single word cannot wrap and is cut off] → Spell names are mostly several short words.

## Assumptions

Not observed in the client:

- The icon and two lines of text look right in the open middle at 1280x800, and German spell names are readable there.
- Long names wrap in the client. The tests check only the two-line limit, that wrapping is not switched off and that the text box fits the middle with lines up to 14 high; real wrapping is only visible in the client.
