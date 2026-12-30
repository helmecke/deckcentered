-- What the Quick wheel offers from the bags: the best consumable of each kind
-- and the quest items that can be used. No frames.
-- Item kinds and quest item rules adapted from Controller Companion 2.1.0,
-- Consumables.lua and QuestItems.lua (fitzsimmons6), and healthstone and mana
-- gem IDs from Easy Controller 1.31.0, ConsumableWheel.lua (moust4ki).
-- See CONTROLLERCOMPANION-MIT.txt, EASYCONTROLLER-MIT.txt and DEVELOPMENT.md.
local _, ns = ...

-- The consumables page's slots, clockwise from the top.
local FOOD, DRINK, HEALTH_POTION, MANA_POTION, BANDAGE, STONE, ELIXIR, SCROLL = 1, 2, 3, 4, 5, 6, 7, 8

-- The game's own spells, whose names are in the client's language.
local SPELL_FIRST_AID, SPELL_WELL_FED = 746, 19705
local FOOD_SPELLS = { 433, 1248377 }          -- Food, Nutritious Food
local DRINK_SPELLS = { 430, 24355, 1249906 }  -- Drink, under both German names, Nutritious Drink
local HEALING_SPELL, MANA_SPELL = 439, 437  -- Healing Potion, Restore Mana
local function Set(...)
    local set = {}
    for index = 1, select("#", ...) do set[select(index, ...)] = true end
    return set
end
local HEALTHSTONES = Set(5512, 19004, 19005, 5511, 19006, 19007, 5509, 19008, 19009, 5510, 19010, 19011, 9421,
    19012, 19013)
local MANA_GEMS = Set(5514, 5513, 8007, 8008)
-- Eaten for health, drunk for mana, or elixirs, though no text of theirs says
-- so in every language.
local EATEN = Set(
    1401,                                                   -- Green Tea Leaf, which "heals damage"
    23172,                                                  -- Refreshing Red Apple, untranslated in German
    11950, 21537, 23176,                                    -- berries, dumplings, energy drink
    11952, 14894, 15723, 17747, 255663,                     -- health and mana, some at once
    19060, 19061, 19062, 272053, 272054, 272055,            -- Warsong Gulch and Darkspear rations
    20062, 20063, 20064, 20222, 20223, 20224, 20225, 20226, 20227)  -- Arathi Basin rations
local DRUNK = Set(13813, 19318)     -- sunfruit juice, Alterac spring water
local ELIXIRS = Set(22192, 22193)   -- Bloodkelp
-- Food and drinks that buff without naming Well Fed.
local BUFFS = Set(11950, 13810, 13813, 19318, 23176, 232436, 232438)
-- Usable only in a battleground or in certain zones: the area restrictions of
-- their spells, and the draughts by their text.
local LIMITED = Set(
    19066, 19067, 19068, 19307, 20065, 20066, 20067, 20232, 20234, 20235, 20237, 20243, 20244,  -- bandages
    272056, 272057, 272058,                                                                     -- Darkspear bandages
    19060, 19061, 19062, 272053, 272054, 272055,                                                -- rations
    20062, 20063, 20064, 20222, 20223, 20224, 20225, 20226, 20227,
    17348, 17349, 17351, 17352,                                                                 -- draughts
    223913, 223914,                                                             -- Major and Greater Healing Potion
    255663)                                                                     -- Windstone
local CONSUMABLE, QUEST_ITEM = 0, 12                                  -- item classes
local POTION, ELIXIR_CLASS, FLASK, SCROLL_CLASS, FOOD_DRINK, BANDAGE_CLASS, OTHER = 1, 2, 3, 4, 5, 7, 8
local UNKNOWN_ICON = 134400  -- the question mark

-- A restricted answer counts as none.
local function Plain(value)
    if issecretvalue(value) then return nil end
    return value
end

local function Contains(text, word)
    return word ~= nil and text:find(word:lower(), 1, true) ~= nil
end

-- The tooltips of the last look through the bags: the item by the ID under
-- which the game reports a change, and the text read by item.
local instances, texts = {}, {}
-- The items that had their one new look for a changed text.
local reread = {}

local function Lines(itemID)
    local data = C_TooltipInfo.GetItemByID(itemID)
    local lines = {}
    for _, line in ipairs(data and data.lines or {}) do
        local text = Plain(line.leftText)
        if type(text) == "string" then lines[#lines + 1] = text end
    end
    return lines, data and Plain(data.dataInstanceID)
end

local function TooltipLines(itemID)
    local lines, instance = Lines(itemID)
    if instance then instances[instance] = itemID end
    texts[itemID] = table.concat(lines, "\n")
    return lines
end

local function TooltipText(itemID)
    return table.concat(TooltipLines(itemID), "\n"):lower()
end

-- What an item's use does, as the first sentence of its use text says. Later
-- sentences are bonuses and side effects, which only mention health or mana.
local function Effect(itemID)
    for _, text in ipairs(TooltipLines(itemID)) do
        if ITEM_SPELL_TRIGGER_ONUSE and text:find(ITEM_SPELL_TRIGGER_ONUSE, 1, true) == 1 then
            return (text:match("^(.-[.!])%s+%u") or text):lower()
        end
    end
    return ""
end

local function Named(spell, ids)
    for _, id in ipairs(ids) do
        if spell == C_Spell.GetSpellName(id) then return true end
    end
    return false
end

-- The consumables slot an item belongs in, or nil.
local function Kind(itemID, classID, subclassID, spell)
    if HEALTHSTONES[itemID] or MANA_GEMS[itemID] then return STONE end
    if spell and spell == C_Spell.GetSpellName(SPELL_FIRST_AID)
        or classID == CONSUMABLE and subclassID == BANDAGE_CLASS then return BANDAGE end
    -- Its own spell decides for what restores both health and mana.
    if spell and Named(spell, FOOD_SPELLS) then return FOOD end
    if spell and Named(spell, DRINK_SPELLS) then return DRINK end
    if classID ~= CONSUMABLE or not spell then return end
    if EATEN[itemID] then return FOOD end
    if DRUNK[itemID] then return DRINK end
    if ELIXIRS[itemID] then return ELIXIR end
    -- Potions among the other consumables, known by their spell's name.
    if subclassID == OTHER then
        if spell == C_Spell.GetSpellName(HEALING_SPELL) then return HEALTH_POTION end
        if spell == C_Spell.GetSpellName(MANA_SPELL) then return MANA_POTION end
    end
    if subclassID == FOOD_DRINK then
        -- Alcohol and the like restore neither and get no slot.
        local effect = Effect(itemID)
        if Contains(effect, HEALTH) then return FOOD end
        if Contains(effect, MANA) then return DRINK end
        return
    end
    if subclassID == SCROLL_CLASS then return SCROLL end
    if subclassID == ELIXIR_CLASS or subclassID == FLASK then return ELIXIR end
    if subclassID == POTION then
        -- Only what names the resource counts, so that no other potion is
        -- drunk by mistake.
        local effect = Effect(itemID)
        if Contains(effect, HEALTH) then return HEALTH_POTION end
        if Contains(effect, MANA) then return MANA_POTION end
    end
end

-- The First Aid skill a bandage asks for, which orders the crafted ones: all up
-- to Heavy Mageweave share one item level.
local function Skill(itemID)
    local name = C_Spell.GetSpellName(SPELL_FIRST_AID)
    for _, text in ipairs(TooltipLines(itemID)) do
        local rank = name and text:find(name, 1, true) and text:match("%((%d+)%)")
        if rank then return tonumber(rank) end
    end
    return 0
end

-- Whether a is the better of two items of one slot.
local function Better(a, b)
    if a.healthstone ~= b.healthstone then return a.healthstone end
    if a.usable ~= b.usable then return a.usable end
    -- One that works only in some places fills a slot nothing else can.
    if a.limited ~= b.limited then return b.limited end
    if a.buffed ~= b.buffed then return b.buffed end
    if a.level ~= b.level then return a.level > b.level end
    if a.skill ~= b.skill then return a.skill > b.skill end
    if a.conjured ~= b.conjured then return a.conjured end
    return a.itemID > b.itemID
end

local function Candidate(itemID, slot, level)
    local text = TooltipText(itemID)
    return { itemID = itemID, level = level,
        healthstone = HEALTHSTONES[itemID] == true,
        limited = LIMITED[itemID] == true,
        skill = slot == BANDAGE and Skill(itemID) or 0,
        usable = Plain(C_Item.IsUsableItem(itemID)) ~= false,
        buffed = (slot == FOOD or slot == DRINK)
            and (BUFFS[itemID] == true or Contains(text, C_Spell.GetSpellName(SPELL_WELL_FED))),
        conjured = Contains(text, ITEM_CONJURED) }
end

-- The items the quests in the log offer for use.
local function LogItems()
    local found = {}
    -- Undocumented; the quest tracker's item buttons call it.
    local special = GetQuestLogSpecialItemInfo
    if not special then return found end
    local function Look(index)
        local link = Plain(special(index))
        local itemID = type(link) == "string" and tonumber(link:match("item:(%d+)"))
        if itemID then found[itemID] = true end
    end
    for index = 1, Plain(C_QuestLog.GetNumQuestLogEntries()) or 0 do Look(index) end
    -- The count above is of the entries shown, so also ask for the watched
    -- quests by ID, as the tracker does. Never by expanding a header: that
    -- would change the player's log.
    for watch = 1, Plain(C_QuestLog.GetNumQuestWatches()) or 0 do
        local questID = Plain(C_QuestLog.GetQuestIDForQuestWatchIndex(watch))
        local index = questID and Plain(C_QuestLog.GetLogIndexForQuestID(questID))
        if index then Look(index) end
    end
    return found
end

local function Entry(itemID, name, icon)
    return { title = name, icon = icon or UNKNOWN_ICON, item = itemID, itemID = itemID }
end

-- Whether the game's report of a changed tooltip calls for another look: only
-- for an item whose text the last one read, only if that text differs now, and
-- once per item, so that no run of reports reads without end.
function ns.BagTooltipChanged(instance)
    local itemID = instances[Plain(instance) or false]
    if not itemID or reread[itemID] or table.concat((Lines(itemID)), "\n") == texts[itemID] then return false end
    reread[itemID] = true
    return true
end

-- What an inventory slot holds now: its item, name, icon and whether it has a
-- use. Nothing for an empty slot; no name while the game has none.
function ns.WornItem(slot)
    -- Undocumented, as the texture below; the paper doll calls both.
    local itemID = GetInventoryItemID and Plain(GetInventoryItemID("player", slot))
    if not itemID then return end
    return itemID, Plain(C_Item.GetItemNameByID(itemID)),
        GetInventoryItemTexture and Plain(GetInventoryItemTexture("player", slot)),
        Plain((C_Item.GetItemSpell(itemID))) ~= nil
end

-- The inventory slots in the order of the equipment page: the upper and lower
-- trinket, each in its own place, then the rest.
local WORN = { 13, 14, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 15, 16, 17, 18, 19 }

-- Returns the worn items with a use by their place on the page, with holes, and
-- those whose data was not there yet, which were asked for. A pick goes by the
-- slot: "/use" with its number never equips, unlike the secure item action.
function ns.ReadWornItems()
    local worn, waiting, last = {}, {}, 2
    for index, slot in ipairs(WORN) do
        local itemID, name, icon, usable = ns.WornItem(slot)
        if itemID and not name then
            waiting[itemID] = true
            C_Item.RequestLoadItemDataByID(itemID)
        elseif usable then
            local place = index
            if index > 2 then
                last = last + 1
                place = last
            end
            -- A page holds eight.
            if place <= 8 then
                worn[place] = { title = name, icon = icon or UNKNOWN_ICON, macro = "/use " .. slot, worn = slot }
            end
        end
    end
    return worn, waiting
end

-- Returns the consumables by slot, with holes; the quest items by name; and the
-- items whose data was not there yet, which were asked for.
function ns.ReadBagItems()
    instances, texts = {}, {}
    local best, consumables, quests, waiting, seen = {}, {}, {}, {}, {}
    local log, playerLevel = LogItems(), Plain(UnitLevel("player"))
    -- The backpack, the bags and, where there is one, the reagent bag.
    for bag = Enum.BagIndex.Backpack, Enum.BagIndex.ReagentBag do
        for slot = 1, tonumber(Plain(C_Container.GetContainerNumSlots(bag))) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local itemID = info and Plain(info.itemID)
            if itemID and not seen[itemID] then
                local name, _, _, level, minLevel, _, _, _, equipLoc, icon, _, classID, subclassID =
                    C_Item.GetItemInfo(itemID)
                name, icon = Plain(name), Plain(icon) or Plain(info.iconFileID)
                if not name then
                    waiting[itemID] = true
                    C_Item.RequestLoadItemDataByID(itemID)
                -- A trinket is used only when worn, and what is worn has
                -- its own page: a pick here would equip it.
                elseif Plain(equipLoc) == "INVTYPE_TRINKET" or Plain(C_Item.IsEquippedItem(itemID)) then
                    seen[itemID] = true
                else
                    seen[itemID] = true
                    classID, subclassID = Plain(classID), Plain(subclassID)
                    local spell = Plain((C_Item.GetItemSpell(itemID)))
                    local quest = C_Container.GetContainerItemQuestInfo(bag, slot)
                    local flagged = quest and Plain(quest.isQuestItem)
                    if log[itemID] or spell and (flagged or classID == QUEST_ITEM) then
                        quests[#quests + 1] = Entry(itemID, name, icon)
                    else
                        local kind = Kind(itemID, classID, subclassID, spell)
                        minLevel = Plain(minLevel)
                        if kind and not (minLevel and playerLevel and minLevel > playerLevel) then
                            local found = Candidate(itemID, kind, Plain(level) or 0)
                            if not best[kind] or Better(found, best[kind]) then
                                best[kind] = found
                                consumables[kind] = Entry(itemID, name, icon)
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(quests, function(a, b)
        if a.title ~= b.title then return a.title < b.title end
        return a.itemID < b.itemID
    end)
    return consumables, quests, waiting
end
