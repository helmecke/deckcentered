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
| 8 | User, after trying the change in the game (screenshots of the hub and the action bar) | "icon is off i'd like the icon round like on the action bar" | The hub showed a square icon; the gamepad action bar's buttons are round with a thin rim. Supersedes the square icon of the first build. |

Also out of scope as confirmed: any greying, a dispel marker, a new setting, D-pad actions.

### Lead's technical decision

- Size and position of the wheel stay as they are: the `FIT_*` values are not changed, although less is drawn above and below the ring.
- Icon and name are centered together vertically. This is the lead's reading of "off" in 8: the screenshot showed them above the middle.

### Implementation choices

- **The middle.** One round icon, its rim, and one text of 120 units width, at most two lines, 2 units under the button. All lie within 73 units of the center. `Party` sets them; `Render` hides icon and rim and clears the text. A spell without a texture hides icon and rim; one without a name leaves the text empty.
- **Action button art.** From Forever `1.60.1 (71619)`, revision `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`, `Interface/AddOns/Blizzard_GamepadActionBars`: `ActionBarButton.xml` masks the icon, which fills the button, with the atlas `CircleMask` 3 units inside it; `ActionBarButton.lua` sets the normal texture of a round button to the atlas `gamepad-actionbar-circleslot-border-normal` and stretches it over the whole button; `ActionBarStyles.lua` makes an expanded round button 38 units. The hub uses the same proportions at 47.5 units, so the visible icon stays 40. The icon is not cropped besides the mask, as on the bar. The drop shadow, glow and pressed art are states or depth, not the rim, and are left out. Without the rim atlas the icon stays round; without `CircleMask` the portrait mask stands in, as for slot icons.
- **Centering.** The block is the 47.5 button, the gap and the text's measured height (`GetStringHeight`), or whichever of icon and name there is. A measure that is restricted, not a number, or outside 0 to 32 counts as 28, two lines; 32 is the most that keeps the text inside 73 units. It is laid out again only when the result changes.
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

- The user saw the hub with a one-line name in the client (8). Not seen there: the round icon with its rim, the centering, two lines and German spell names at 1280x800.
- The client measures a wrapped name's height as soon as its text is set. If it does not, the name counts as two lines only when the measure is unusable.
- Long names wrap in the client. The tests check only the two-line limit, that wrapping is not switched off and that the text box fits the middle with lines up to 14 high; real wrapping is only visible in the client.
