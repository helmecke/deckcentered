# Design

## Context

See [proposal.md](proposal.md) for motivation and [the quick-wheel spec](specs/quick-wheel/spec.md) for behavior. What shapes the approach:

- `CustomWheel.lua` publishes the registered windows as wheel number 0 through `ns.SetCustomWheel`. `SecureWheel.lua` writes each page's actions as attributes of one protected ring, which only addon code outside combat can do.
- The `OPEN` snippet always sets page 1. A launcher's second click closes its wheel.
- `ns.BuildWheelPages` takes dense entry lists only, and `WheelRing.lua` decides that a page is empty by `#entries == 0`. Fixed slots need gaps.
- Rewriting an open wheel closes it. Bags change far more often than registered windows do.
- The ring draws an icon and a label per slot, with no count or cooldown.
- `SettingsRegistry.lua` already gives any provider a subpage of toggles.

Checked on 2026-12-30 against the WowAddons index for Forever 1.60.1 (71619). It lists `C_Item.GetItemCount`, `C_Container.GetItemCooldown`, `C_Container.GetContainerItemQuestInfo`, `C_Item.GetItemSpell`, `C_Item.GetItemInfoInstant`, `C_TooltipInfo.GetItemByID`, `BAG_UPDATE_DELAYED`, `BAG_UPDATE_COOLDOWN` and `Enum.ItemConsumableSubclass`. `GetQuestLogSpecialItemInfo` exists at runtime but is undocumented. The index labels `Cooldown:SetCooldown` protected, while installed Forever addons call it on cooldown frames of their own. Nothing here was observed in the client.

## Goals / Non-Goals

**Goals:**

- Reuse the combat-safe wheel, its launchers and its lifecycle rules unchanged where possible.
- Keep page macros valid when a page is added later, such as one for chat messages.

**Non-Goals:**

- No new public API: item pages, gaps, counts, cooldowns and page launchers stay internal to the core.
- No page for chat messages, no player-chosen items and no in-game macro creation.
- No change to party wheels or to wheels that addons register.

## Decisions

### Decisions of the user

Made during intent grounding on 2026-12-30.

| # | Decision | Condition or reason | Supersedes |
| --- | --- | --- | --- |
| U1 | The wheel is not called Custom. | First request. | |
| U2 | Consumables first, quest items on the second page, start page selectable by macro. | First request. | |
| U3 | Two separate wheels, one for items and one for addon windows. | First round of questions. | |
| U4 | Everything goes into one wheel, and each page can be started by macro. | Free-text answer to the question about the item wheel's name. | U3 |
| U5 | The best item of each kind, on one page. | Keeps quest items on page 2. | |
| U6 | Only quest items that can be used. | Quest starters and hand-in items stay out. | |
| U7 | With the wheel open, another page's macro switches to its page. | The shown page's macro closes the wheel. | |
| U8 | Eight kinds: food, drink, health potion, mana potion, bandage, healthstone or mana gem, elixir or flask, scroll. | Only one elixir and one scroll show. | |
| U9 | The slot of a missing kind stays empty. | Each direction can be learned. | |
| U10 | Icons show count and cooldown. | | |
| U11 | A page macro only starts on its page; the shoulders still reach the others. | Settles whether U4 meant showing one page alone. | |
| U12 | A wheel for chat messages could follow. | Not part of this change; the name and macros must allow for it. | |
| U13 | The name is Quick wheel. | "Addon wheel" was picked while U3 held; "DeckCentered wheel" was too long. | "Addon wheel" |
| U14 | The whole plan was confirmed, including the points marked "confirmed" below. | | |

### Decisions of the agent

**One wheel, still number 0.** `CustomWheel.lua` becomes `QuickWheel.lua` and `ns.SetCustomWheel` becomes `ns.SetQuickWheel`, which accepts items as well as callbacks. The pages stay in the core, because the wheel already lives there (confirmed). A separate module was considered under U3; with one wheel it would need a public way to contribute pages.

**Old names stay as inputs.** The binding ID `DECKCENTERED_CUSTOM_WHEEL` is kept, since a renamed binding would silently drop the player's key; only its displayed name changes. `DeckCenteredCustomWheelLauncher` stays as a second launcher beside the new `DeckCenteredQuickWheel`, so existing macros work (confirmed). A comment at each says why.

**Page launchers with stable keys.** Three more secure buttons join the general one:

| Macro | Key |
| --- | --- |
| `/click DeckCenteredQuickWheel Macro` | none: first page |
| `/click DeckCenteredQuickWheelConsumables Macro` | `consumables` |
| `/click DeckCenteredQuickWheelQuestItems Macro` | `quest` |
| `/click DeckCenteredQuickWheelAddonWindows Macro` | `windows` |

Each group may carry a key. `Write` stores the first and last page of each key as ring attributes, such as `w0-quest-first` and `w0-quest-last`, and clears those of groups that are gone. A launcher with a `start` attribute reads them in the snippet:

1. No such page: do nothing. The button's `PostClick` tells the player why.
2. Wheel closed, or another wheel open: open on the first page of the key.
3. This wheel open, current page inside the range: hide.
4. This wheel open, another page: set `page` and run `arm`, as the shoulder buttons do.

Macros name content, not a page number, so a later page cannot change what they open. A page number in the macro's button argument was rejected for that reason.

**Gaps and empty texts are internal.** `ns.BuildWheelPages` gains an internal option for a group with fixed slots, which is one page of at most eight entries with holes, and for an empty text per group. Public specs are validated as before, so a list with holes from an addon is still rejected. `WheelRing.lua` tests a page for emptiness with `next(entries)`. `Write` and the snippets already treat an unset slot as empty.

**Reading the bags.** A new file, `QuickWheelItems.lua`, returns the two groups and touches no frame, so it can be tested with plain mocks. It adapts Controller Companion's `Consumables.lua` and `QuestItems.lua` and Easy Controller's healthstone and mana gem IDs, all MIT. ControllerForever's license forbids copying, so it served only for comparison.

- Kind, decided after review (agent decisions), checked against the item tables of build 1.60.1.71619:
  - Food and drink: an item whose spell has the client's name of Food or Nutritious Food is food, of Drink (two spells, since German names them differently) or Nutritious Drink a drink. That keeps an item that restores both in the slot of its own spell, and Scorpid Surprise, which "heals damage", in food.
  - Other items of the food and drink subclass count by what they restore: health makes food, mana alone a drink, neither nothing. So alcohol, Thistle Tea and Deviate Fish get no slot.
  - What an item restores is what the first sentence of its use text names through the client's `HEALTH` and `MANA` words. Later sentences are bonuses and side effects, which only mention them.
  - Subclass "other": the client's names of the Healing Potion and Restore Mana spells make potions. Rations, water, holiday food, the two Bloodkelp elixirs and Green Tea Leaf have short ID lists, because no text says in every language that they are eaten, drunk or an elixir.
  - Bandage by the First Aid spell or subclass, scroll and elixir or flask by subclass, healthstone and mana gem by ID.
  - A potion whose use text names neither resource is left out; one that names both counts as health. Controller Companion treats every other potion as a health potion.
- Buff food and buff drinks rank below plain ones, so that they are not used by accident (drinks: agent decision after review). They are recognized by the client's name of the Well Fed spell in their tooltip, and by a short ID list for those that buff without saying so.
- What restores health and mana at once and is filed as "other" is in the food ID list (agent decision after review).
- One order ranks a slot, as the spec lists it: healthstone, usable, works everywhere, no buff, item level, bandage skill, conjured, item ID. Usability comes before the battleground limit (agent decision after review).
- Items that work only in a battleground or in certain zones are an ID list, taken from the area restrictions of their spells and, for the draughts, their text. They rank below every other item of their kind (agent decision after review).
- Bandages of one item level are ranked by the First Aid skill their tooltip asks for, since every crafted bandage up to Heavy Mageweave has item level 1 (agent decision after review). A general rule, so new bandages need no entry. The last tie still goes to the higher item ID: the three healthstones of a tier share both levels, and there it rises with the warlock's improved rank.
- A tooltip can arrive after the item's name. The reader keeps the `dataInstanceID` of the tooltips it read, and `TOOLTIP_DATA_UPDATE` for one of them marks the items outdated if that item's text differs from what was read. Events without an ID are ignored, and each item gets this one time, so neither another addon's tooltips nor the wheel's own reads can make it read without end (agent decision after review). Any bag or quest event reads all text afresh anyway.
- Required level excludes an item. `C_Item.IsUsableItem` only lowers its rank, because it may also answer for a passing state.
- Conjured is read from the tooltip through `ITEM_CONJURED`. Without that text there is no preference.
- A quest item has the bag's quest flag or the quest item class and an item spell, or a quest in the log names it as its special item. Watched quests are also asked by ID (`GetNumQuestWatches`, `GetQuestIDForQuestWatchIndex`, `GetLogIndexForQuestID`), as Blizzard's tracker does, which may reach quests under collapsed headers; `QUEST_WATCH_LIST_CHANGED` marks the items outdated. It is taken out of the consumables.
- Items whose data has not loaded are requested and read again when it arrives.

**When contents change.** Bag, quest log, level and item data events only mark the items as outdated. They are read again on the next frame outside combat while the Quick wheel is closed, so several events cost one read. While a fight or the open wheel holds a read back, it is tried again every 0.1 s rather than every frame, which the addon check asks of an `OnUpdate`; the new contents can therefore follow a closing by up to 0.1 s. An open wheel is not rewritten, since that would close it; the read waits until after it closes. It must not run in the ring's `OnHide`: a picked callback is looked up after the ring hides, so new contents could swap the entry. `PLAYER_REGEN_DISABLED` still precedes the lockdown and brings a closed wheel up to date. Window registrations and page switches keep today's rule and close an open wheel at once.

**A page macro on a hidden wheel.** A wheel lost in combat stays shown but undrawn, and snippets cannot know it is lost (agent decision after review). A page macro that turns its page is followed by its `PostClick`, which is addon code and draws the wheel again as at an opening, if its input is free; none of that writes protected attributes. A page macro for the very page it is on closes the ring in the snippet, which addon code cannot reopen in combat, so that press releases the wheel and the next shows it. Registered wheels and the general launchers keep their rules.

**Count and cooldown.** Entries from the bags carry an item ID for display. The ring gets a count text and a cooldown frame per slot, created with the first item page and hidden on every other page. Both are read on render and on `BAG_UPDATE_DELAYED` and `BAG_UPDATE_COOLDOWN` while the wheel is drawn, never per frame. They are ordinary frames, so this works in combat. A value that `issecretvalue` reports, or a call that fails, hides that detail. The count includes charges. At 0 the icon is desaturated, but the slot's action stays, as attributes cannot change in combat.

**Settings.** The core registers a provider named after the wheel with two toggles, default on, stored as `DeckCenteredDB.quickWheel`. It registers after saved variables load and before `ns.CreateSettingsPages`.

### Assumptions

- The healthstone and mana gem IDs used by Easy Controller are valid on Forever.
- Item level orders food and potions by strength on Forever, as Controller Companion's comments state. It does not order crafted bandages, hence their own list.
- `IsUsableItem` answers false for a bandage beyond the character's First Aid skill. If it does not, a bandage that is too strong could take the slot.

**The header follows Blizzard's (user decision after trying it in the game).** Above a wheel with several pages stands the current page's title where the native menu says "Main Menu", and no second title sits in the band. This holds for every DeckCentered wheel, since they share the drawing. One-page and party wheels show nothing above the ring, as before. A group over several pages keeps its "1/2", so that its pages can be told apart. The values are those of `GamepadRadial.xml` at source `2b3f0932`:

- `HeaderText`: `GameFontNormalLarge` in white, its bottom 25 above the 590-high frame, whose art is 10 above its middle.
- `PageIndicator*`: 15 wide, 5 apart, their top 24 under the title.
- `Page*InputPrompt`: 26 by 26, 3 beside the outer dot and 2 low. `InputIconTextureMixin:ApplyTextureLayout` draws an atlas on the padded 76x75 canvas 5 past each side, so 36 wide. Ours drew that canvas 22 wide, about 0.6 of Blizzard's.

The prompts are plain frames and textures with these values, not `InputIconTextureFrameTemplate`, whose mixin would register an addon frame with Blizzard's icon set callbacks.

**Worn items.** The user chose a page of "worn items with a use" for their use trinket, with the upper and lower trinket fixed in the first two slots, its place between quest items and addon windows, its macro, switch and cooldown. The rest of the page's safety rules are the lead's.

- A pick runs `/use 13` (the inventory slot) as macro text. `SecureCmdItemParse` turns a bare number into the worn item's slot, and the `/use` handler (`SlashCommands.lua:378-388`) then calls `UseInventoryItem(slot)`: it never equips and accepts an empty slot. The secure item action was rejected: `SECURE_ACTIONS.item` (`SecureTemplates.lua:418-438`) equips an equippable item that is not worn, so an item ID could equip after a weapon swap, and with a bare slot number it asks `IsEquippableItem` about the link, which an empty slot does not have.
- Because the pick goes by slot, the drawing reads each worn entry's slot live, on `PLAYER_EQUIPMENT_CHANGED` and cooldown events: icon, name, grey state and cooldown (`GetInventoryItemCooldown`, as the paper doll calls it; a secret or missing answer shows no cooldown).
- A use is what `C_Item.GetItemSpell` names, as for bag items. A worn item without a name yet waits for `ITEM_DATA_LOAD_RESULT`.
- The other slots follow in ascending order (1 to 12, then 15 to 19). The page holds eight; what is beyond them is left out.
- The bag pages skip every item that can be equipped, also one the quest log names, so that no pick anywhere on the Quick wheel equips (lead decision). They ask `C_Item.IsEquippableItem`, the question `SECURE_ACTIONS.item` asks before it equips. `equipLoc` was not used: the client marks an item that cannot be equipped `INVTYPE_NON_EQUIP_IGNORE` or leaves it empty.

## Risks / Trade-offs

- [The game may withhold item cooldowns in combat] → The icon omits the cooldown and stays pickable; tests cover secret answers. This cannot be confirmed without the client.
- [An item's use text may name a resource in its first sentence without restoring it] → The kind can be wrong for an unusual item. The tests hold examples to extend when one turns up.
- [The ID lists cover the items of this build] → A new ration or battleground item needs an entry. Text-recognized items do not.
- [Quests under a collapsed log header are not listed by index] → Watched ones are also looked up by ID; whether that answers under a collapsed header is unconfirmed in the game. An unwatched one stays missed. Headers are never expanded, which would change the player's log, and quest items by flag or class are found anyway.
- [Only one elixir and one scroll show, chosen by level although their effects differ] → Accepted by the user in U8.
- [Bags change while a picked item is being used] → The snippet reads the action before the ring hides, and contents change only on a later frame.
- [Renaming files and labels touches many tests] → The rename lands first, on its own, with unchanged behavior.

## Migration Plan

Nothing to migrate: saved keys, macros and preferences keep working. Going back to the previous version leaves the unused `quickWheel` table in the saved data, and the new macros then do nothing.
