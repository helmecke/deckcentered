DeckCentered: Party Frames brings classic portrait party frames to World of Warcraft Forever's Gamepad UI, in a row or a column.

## What it does

With the Gamepad UI on, the game shows raid-style party frames. This module shows Blizzard's party portraits and bars for the other party members instead: name, health, incoming heals, absorb shields, power, "Dead" or "Offline" in the game's words, leader and role icons, and a yellow mark on the member you target. There is no frame for yourself or for pets. A click targets a member, a right click opens their menu, and resting the pointer on a frame shows the game's tooltip for that member, without its separate list of buffs. No tooltip shows while the game restricts who the member is or cannot build it.

Incoming heals the game reports show on a member's health bar, continuing from the current health in two colors, the game's heal prediction colors where it names them: your own first, those of others after them. They end at the end of the bar, so there is no overheal display, and a dead or offline member shows none. The module estimates nothing: what the game does not report does not show.

A shield that absorbs damage, such as Power Word: Shield, shows on the health bar as on Blizzard's party frames: a striped segment in the game's shield color after the current health and the incoming heals. It ends at the end of the bar. While the shield is larger than what the member is missing, also at full health, a glow shows at the bar's right end. Heal absorbs, which take from heals, are not drawn.

The game's option **Replace Player Frame Portraits** (Options, Interface) applies to these frames as it does to Blizzard's: with it on, a member's portrait is their class icon. It applies at once, also in combat. **Replace My Frame Portrait** has no effect here, because you have no frame.

Two small icons say who the member is. They fade with the frame and stay on a dead or offline member:

- **leader**, on the upper left of the portrait: the group leader's crown, or the guide icon in a group restricted by the group finder;
- **role**, right of the name: tank, healer or damage. A member only has a role once somebody chose one, with "Set role" in the unit menu, a role poll or the group finder, so many parties show none.

A frame is faded while the game reports its member as out of range or in another phase. It shows fully when the member is in range, when the game could not check the range and when the member is offline. The range is the one the game checks, which may not match your healing spells.

Marks on a member's portrait show what is happening to them. They stay fully visible on a faded frame:

- **ready check**: waiting, ready or not ready. When the check ends, a member who had not answered shows as not ready, and the marks stay for ten seconds;
- **incoming summon**: pending, accepted or declined;
- **incoming resurrection**, while someone is casting it. "Dead" stays on the health bar;
- **aggro**: crossed swords at the lower left of the portrait while an enemy is attacking the member.

The first three share one place, in this order: a ready check comes before a summon, a summon before a resurrection. A dead or offline member shows no aggro mark.

Each frame also shows icons for three things only, in and out of combat:

- **your buffs** on that member, however long they last, permanent ones included;
- **debuffs you can remove**, with a border in the color of their dispel type;
- **Weakened Soul**, the debuff that stops a new Power Word: Shield, from any priest.

The game gives addons no way to ask for Weakened Soul by name on a party member. The frames ask for a debuff instead that a player cast, that lasts 15 seconds or less, that you cannot remove, that is no crowd control and that has no dispel type. **Another such debuff can appear in that place**, mainly in PvP, for example an enemy's snare or a physical damage effect. Forbearance and Recently Bandaged last too long to show.

The game itself decides which auras these are. Each icon has a sweep for the time left and a number when there are several stacks. At most five buffs and five debuffs show; of your buffs, those running out soonest come first, so permanent ones drop out first. Of the debuffs, four are removable ones and the last place is kept for Weakened Soul, so a fifth removable debuff does not show. In the row the debuffs sit above their frame and your buffs below it. In the column both sit to its right, the debuffs above the buffs. The icons take no mouse, show no tooltip and change nothing about clicks or D-pad targeting.

Party targeting with the D-pad works as before. In the row you move with left and right, in the column with up and down. You and your pets can still be selected, past the ends of the frames: you before the first member, pets after the last. The targeting cursor shows on a member's frame only; for yourself and pets, your target tells you what is selected.

## How to use the addon

1. Copy the `DeckCentered` and `DeckCentered_PartyFrames` folders to `World of Warcraft/_forever_/Interface/AddOns/` and start the game. The module is on by default.
2. Type `/dc` and select the **Party Frames** subpage. Switch **Classic party frames** off for all your characters, or set **Party frame layout** to **Row** or **Column**.
3. Switch **Party frame buffs and debuffs** off to show no icons. It applies at once, also in combat, and the frames stay.
4. Switch **Party frame incoming heals and absorbs** off to show no heals or shields on the health bars. It also applies at once, and everything else stays.
5. Switch **Party frame range fading** off to show every frame fully. It also applies at once.
6. Switch **Party frame status marks** off to show none of the marks, ready check, resurrection, summon and aggro together, and no leader or role icons. The game's own ready check marks on its party frames stay hidden with those frames, so no ready check marks show then. It also applies at once.
7. Move the chosen layout with its **Horizontal offset** and **Vertical offset** sliders; **Reset placement** returns the default. The other layout's position and, with the frames off, all other options are greyed out.

## Limits

The game's own party frames stay, unchanged:

- with the Gamepad UI off, in Edit Mode and in raids;
- while the game's option to hover over raid and party members when targeting is on;
- if a game update changes the frames or targeting this module relies on.

Changes that the game forbids in combat wait until the fight ends: moving or switching the frames, turning them on or off, and recentering after someone leaves or joins. Until then the row can be off center.

The same changes also wait while party targeting is open, and apply when you close it.

About the incoming heals:

- Only heals the game reports show. Heals over time and other effects the game leaves out are likely to be missing.
- The game's own option for incoming heals on raid frames does not affect these frames; use the module's switch.
- If a game update removes the game's heal prediction, the frames work without heals and shields. If it removes only the shield amount, they work without shields.

If a game update removes the game's range or phase check, frames are not faded for it.

About the marks:

- If members change places during the ten seconds after a ready check, the frames with a new member show no mark for the rest of that time.
- A resurrection that is waiting to be accepted shows no mark; only the cast does.
- Where the game keeps a ready check, resurrection, summon or threat answer secret, that mark does not show.
- If a game update removes one of these calls, only its mark is missing.
- Marks are not dimmed when something else fades the whole interface; hiding the interface still hides them.

About leader, role and class icons:

- Where the game keeps a member's leadership, role or class secret, that icon does not show and the portrait stays.
- The icons are Blizzard's, at its small sizes. The leader icon sits on the portrait and not above the frame, where the row's debuffs are.

About the icons:

- "Your" buffs include those cast by your pet or vehicle, for example an Imp's Blood Pact.
- A member too far away to be seen, for example in another zone or instance, shows no buffs, not even yours, and no Weakened Soul: the game cannot tell there who cast them.
- The place for Weakened Soul holds one icon. If another debuff that passes has more time left, that one shows instead.
- Auras the game shows on nameplates only are left out.
- The row never goes closer than 22 units to the bottom or top of the screen, so that its icons stay on screen, even with the icons switched off. A lower or higher **Vertical offset** is kept but has no further effect.
- Only the screen edges are considered: icons can cover other parts of the interface. At the default place the buffs under the row reach into the left and right action bars, as the frames themselves do; low on the screen they can cover the experience bar.
- In a column pushed to the right edge of the screen, icons can end up off screen.
- If a game update removes the game's aura display, the frames work without icons.

While the classic frames show, the game's ready check marks and controller button prompts on its party frames are hidden with them. The classic frames show ready check marks of their own. The buttons themselves work as before.

## Questions

**Where are my raid frames?** Unchanged. In a raid this module does nothing.

**Can I use it with another party frame addon?** It was not made for that. It hides Blizzard's compact party frame.
