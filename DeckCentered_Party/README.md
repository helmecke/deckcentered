DeckCentered: Party lets a World of Warcraft Forever controller player cast a helpful spell on a party member with one press and one flick of the right stick, without changing target.

## What it does

In a party, pressing a spell on Blizzard's gamepad action bars that can go on a party member opens a wheel of the party instead of casting. This covers heals, helpful effects, dispels and resurrections, in and out of combat. Aim at a member with the right stick and let go: the spell is cast on them, at the rank in the slot you pressed, and your target stays as it was.

The wheel has one equal share each for you and every party member: halves for two people, fifths for five. You are at the top, and the others follow clockwise in party order, except the tank: their share is always the one just left of yours, so you can flick there without looking. The tank is the member with the tank role; without one, a warrior, druid or paladin, in that order, taking those with no role before damage dealers. A healer is never chosen. If you have the tank role or nobody fits, the whole wheel keeps party order. The tank is chosen outside combat: if the party changes during a fight, the last share may belong to someone else until it ends. The middle shows the spell you pressed: its round icon, as on the action bar, over its name. Each share shows a portrait and name, and fills with the member's class color from the middle outward as far as their health goes, so the most hurt member stands out. The border of the share you aim at lights up. Dead members have an empty share, a grey portrait and the game's word for "Dead". The wheel sounds like the game's radial; **Wheel sounds** on the **Quick wheel** subpage turns that off.

A member the spell cannot reach is greyed out (portrait, health and name) and never lights up: too far away, not loaded by your game, offline or in another phase, or dead for any spell but a resurrection. A released member's ghost is greyed for a resurrection only when offline: it may have wandered far from the body, so the game decides whether the body is in range. This changes while the wheel is open. Letting go on a greyed share casts nothing, not on you either, and leaves the wheel open: aim at someone else at once, or press the same spell or **B** to close. Right after such a let-go, a flick back towards the far side of the wheel may count only once the stick has rested.

In combat the game allows fewer checks. If a member is visible to your game but only too far away, the wheel closes and the game answers with its out-of-range error. The same happens for a resurrection on a dead member who is far away or offline, and for Ritual of Summoning on an offline member; neither can be cast on you instead.

One limit in combat: a heal on a member who is not loaded by your game, offline or in another phase is only held back if the game itself says you cannot help them. We expect it does, but have not seen it. If it does not, Auto Self Cast could put that heal on you.

Ritual of Summoning works on members who are far away or in another phase. Outside combat it cannot pick an offline member.

A press casts as it always does when:

- you are solo, alone in your party or in a raid,
- you already target yourself, a party member or a pet of your party,
- the spell can heal or harm and you target an enemy,
- there is no right stick to aim with.

Spells that cannot go on another player, such as self-only, pet and totem spells, attacks, items, macros and spell flyouts are never touched. Neither are keyboard bars and other addons' bars, except paddles set up with GamepadExtraButtons.

## How to use the addon

1. Copy the `DeckCentered` and `DeckCentered_Party` folders to `World of Warcraft/_forever_/Interface/AddOns/` and start the game. The module is on by default.
2. Join a party, press a friendly spell on a gamepad bar, aim with the right stick and let go.
3. Press the same spell again, or **B**, to close the wheel without casting. Press another friendly spell to switch to it, then aim again.
4. To turn it off for all your characters, type `/dc`, select the **Party** subpage and switch off **Party wheel for friendly spells**. Switching off also closes the wheel; from then on the press casts as usual. A change made during combat applies when the fight ends.

Spells you learn count at once, or when the fight ends if you learn them in combat.

While the wheel is open, the rules of DeckCentered's [combat-safe wheels](../README.md#in-combat) apply, including the [stick setting](../README.md#the-stick-setting).

### Back paddles

Blizzard's bars have no slots for back paddles. [GamepadExtraButtons](https://www.curseforge.com/wow/addons/gamepadextrabuttons) adds them, with one action each for no trigger, **LT**, **RT** and both. If it is installed, a friendly spell on any of these slots opens the wheel too, so your thumbs stay on the sticks. There is nothing to set up. Put the spell itself on the slot, not a macro.

## Questions

**Can I use this with ControllerForever?** Turn off ControllerForever's **Open on a Friendly Spell** option, or do not install DeckCentered: Party. Both react to the same presses.

**Does a mouse click on a gamepad bar slot open the wheel too?** Yes. You still aim with the right stick.

**My paddles stopped opening the wheel. Why?** This works with GamepadExtraButtons 0.6.2 and relies on the names of its buttons. An update of it can change them; the paddles then cast as usual and the wheel keeps working on Blizzard's bars. Please report it. Other paddle addons are not supported.

**Has the wheel on paddles been tried in the game?** Yes, a player has used it and it felt good. The special cases, such as dispels with an enemy targeted or paddles added during a session, are only checked against the source of Forever and of GamepadExtraButtons, and with simulated tests.

**Does it check range or cooldowns?** It checks the pressed spell's range to grey members out. Line of sight and cooldowns are left to the game, which also has the last word on every cast. A press that casts directly, such as on a targeted party member, is not checked.

**Why did a resurrection or other spell not open the wheel?** The module finds spells in your spellbook when it loads and whenever your spells change outside combat. If a spell that can go on a party member still casts directly, please report its name.
