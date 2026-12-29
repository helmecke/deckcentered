DeckCentered: Party lets a World of Warcraft Forever controller player cast a helpful spell on a party member with one press and one flick of the right stick, without changing target.

## What it does

In a party, pressing a spell on Blizzard's gamepad action bars that can go on a party member opens a wheel of the party instead of casting. This covers heals, helpful effects, dispels and resurrections, in and out of combat. Aim at a member with the right stick and let go: the spell is cast on them, at the rank in the slot you pressed, and your target stays as it was.

The wheel has one equal share each for you and every party member: halves for two people, fifths for five. You are at the top, the others follow clockwise. The middle shows the spell you pressed: its round icon, as on the action bar, over its name. Each share shows a portrait and name, and fills with the member's class color from the middle outward as far as their health goes, so the most hurt member stands out. The border of the share you aim at lights up. Dead members have an empty share, a grey portrait and "Dead", and can still be picked.

A press casts as it always does when:

- you are solo, alone in your party or in a raid,
- you already target yourself, a party member or a pet of your party,
- the spell can heal or harm and you target an enemy,
- there is no right stick to aim with.

Spells that cannot go on another player, such as self-only, pet and totem spells, attacks, items, macros and spell flyouts are never touched. Neither are keyboard bars and other addons' bars.

## How to use the addon

1. Copy the `DeckCentered` and `DeckCentered_Party` folders to `World of Warcraft/_forever_/Interface/AddOns/` and start the game. The module is on by default.
2. Join a party, press a friendly spell on a gamepad bar, aim with the right stick and let go.
3. Press the same spell again, or **B**, to close the wheel without casting. Press another friendly spell to switch to it, then aim again.
4. To turn it off for all your characters, type `/dc`, select the **DeckCentered: Party** subpage and switch off **Party wheel for friendly spells**. Switching off also closes the wheel; from then on the press casts as usual. A change made during combat applies when the fight ends.

Spells you learn count at once, or when the fight ends if you learn them in combat.

While the wheel is open, the rules of DeckCentered's [combat-safe wheels](../README.md#in-combat) apply, including the [stick setting](../README.md#the-stick-setting).

## Questions

**Can I use this with ControllerForever?** Turn off ControllerForever's **Open on a Friendly Spell** option, or do not install DeckCentered: Party. Both react to the same presses.

**Does a mouse click on a gamepad bar slot open the wheel too?** Yes. You still aim with the right stick.

**Does it check range or cooldowns?** No. The game decides whether the cast works.

**Why did a resurrection or other spell not open the wheel?** The module finds spells in your spellbook when it loads and whenever your spells change outside combat. If a spell that can go on a party member still casts directly, please report its name.
