-- What the Quick wheel takes from the bags: kinds, ranking and quest items.
local M = {}
local secrets = {}
function issecretvalue(value) return secrets[value] == true end
-- A restricted value: any use of it but asking issecretvalue fails.
local function Secret()
    local secret = newproxy(true)
    local meta = getmetatable(secret)
    for _, name in ipairs({ "__lt", "__le", "__concat", "__index", "__len", "__add", "__tostring" }) do
        meta[name] = function() error("restricted value used: " .. name) end
    end
    secrets[secret] = true
    return secret
end
-- The client's spell names, in the language the items are read in.
local SPELL_NAMES = {
    en = { [433] = "Food", [430] = "Drink", [24355] = "Drink", [746] = "First Aid", [19705] = "Well Fed",
        [1248377] = "Nutritious Food", [1249906] = "Nutritious Drink", [439] = "Healing Potion",
        [437] = "Restore Mana" },
    de = { [433] = "Essen", [430] = "Trinken", [24355] = "Getränk", [746] = "Erste Hilfe", [19705] = "Satt",
        [1248377] = "Nahrhaftes Mahl", [1249906] = "Nahrhaftes Getränk", [439] = "Heiltrank",
        [437] = "Mana wiederherstellen" },
}
local language = "en"
C_Spell = { GetSpellName = function(id) return SPELL_NAMES[language][id] end }
assert(loadfile("tests/lib/item_mock.lua"))()(M)
local ns = {}
assert(loadfile("DeckCentered/QuickWheelItems.lua"))("DeckCentered", ns)

local FOOD, DRINK, HEALING, MANAPOTION, BANDAGE, STONE, ELIXIR, SCROLL = 1, 2, 3, 4, 5, 6, 7, 8

-- A food of a level and required level, and the like.
local function Food(id, name, level, more)
    local item = { name = name, level = level, minLevel = level, spell = "food", sub = 5 }
    for key, value in pairs(more or {}) do item[key] = value end
    M.items[id] = item
    return id
end
local function Potion(id, name, text, more)
    local item = { name = name, level = 10, sub = 1, spell = "Potion", lines = { text } }
    for key, value in pairs(more or {}) do item[key] = value end
    M.items[id] = item
    return id
end
local function Read(...)
    M.bag = { ... }
    return ns.ReadBagItems()
end
-- The item IDs of the consumables, "-" for an empty slot.
local function Slots(consumables)
    local ids = {}
    for slot = 1, 8 do ids[slot] = consumables[slot] and tostring(consumables[slot].item) or "-" end
    return table.concat(ids, " ")
end
local function Titles(quests)
    local titles = {}
    for index, entry in ipairs(quests) do titles[index] = entry.title end
    return table.concat(titles, ", ")
end

-- Every kind in its slot.
Food(1, "Bread", 5)
M.items[2] = { name = "Water", spell = "drink", sub = 5 }
Potion(3, "Healing Potion", "Use: Restores 70 to 90 health.")
Potion(4, "Mana Potion", "Use: Restores 140 mana.")
M.items[5] = { name = "Linen Bandage", spell = "firstAid", sub = 7 }
M.items[5512] = { name = "Minor Healthstone", spell = "Healthstone", sub = 0 }
M.items[7] = { name = "Elixir of the Mongoose", spell = "Elixir", sub = 2 }
M.items[8] = { name = "Scroll of Stamina", spell = "Stamina", sub = 4 }
M.items[9] = { name = "Flask of the Titans", spell = "Flask", sub = 3, level = 50 }
M.items[10] = { name = "Linen Cloth", class = 7, sub = 5 }
local consumables, quests = Read(1, 2, 3, 4, 5, 5512, 7, 8, 10)
assert(Slots(consumables) == "1 2 3 4 5 5512 7 8", Slots(consumables))
assert(#quests == 0)
local bread = consumables[FOOD]
assert(bread.title == "Bread" and bread.icon == 1001 and bread.itemID == 1)
assert(Read(9)[ELIXIR].item == 9 and Read(7, 9)[ELIXIR].item == 9, "a flask and an elixir share a slot")
-- A bandage known by its class alone, and a food by its class alone.
M.items[11] = { name = "Odd Bandage", sub = 7 }
M.items[12] = { name = "Odd Meal", sub = 5, spell = "Eating", lines = { "Use: Restores 61 health." } }
assert(Slots(Read(11, 12)) == "12 - - - 11 - - -")
-- A bandage known by its spell alone.
M.items[13] = { name = "Field Dressing", spell = "firstAid", class = 7 }
assert(Read(13)[BANDAGE].item == 13)

-- Some kinds missing: the others keep their slots.
assert(Slots(Read(1, 3, 8)) == "1 - 3 - - - - 8")
assert(next((Read())) == nil)

-- A potion of neither kind stays out; one of both counts as health; the
-- client's own words count, not the English ones.
Potion(20, "Swiftness Potion", "Use: Increases run speed.")
assert(next((Read(20))) == nil)
Potion(21, "Rejuvenation Potion", "Use: Restores 90 to 150 mana and health.")
assert(Slots(Read(21)) == "- - 21 - - - - -")
HEALTH, MANA, ITEM_SPELL_TRIGGER_ONUSE = "Gesundheit", "Mana", "Benutzen:"
Potion(22, "Heiltrank", "Benutzen: Stellt 70 bis 90 Punkte Gesundheit wieder her.")
Potion(23, "Manatrank", "Benutzen: Stellt 140 Mana wieder her.")
assert(Slots(Read(22, 23)) == "- - 22 23 - - - -")
assert(next((Read(3))) == nil, "an English word in a German client")
HEALTH, ITEM_SPELL_TRIGGER_ONUSE = "Health", "Use:"

-- Level: the highest item level the character can use; too high ones stay out.
M.level = 30
Food(30, "Rye", 15)
Food(31, "Mutton", 25)
Food(32, "Feast", 35)
assert(Read(30, 31, 32)[FOOD].item == 31 and Read(32, 31, 30)[FOOD].item == 31)
assert(next((Read(32))) == nil, "an item of too high a level")
M.level = 60
-- One the game reports unusable ranks below the others.
M.items[30].usable, M.items[31].usable = nil, false
assert(Read(31, 30)[FOOD].item == 30 and Read(31)[FOOD].item == 31)
M.items[31].usable = nil
-- Buff food ranks below plain food, whatever its level.
Food(33, "Spiced Wolf", 45, { lines = { "If you spend 10 seconds eating you will become Well Fed." } })
assert(Read(33, 30)[FOOD].item == 30 and Read(33)[FOOD].item == 33)
-- A buff drink ranks below a plain one, whatever its level.
M.items[34] = { name = "Tea", spell = "drink", level = 30, lines = { "You will become Well Fed." } }
assert(Read(2, 34)[DRINK].item == 2 and Read(34)[DRINK].item == 34)
-- Between equals the conjured one, but never before a higher level.
M.items[35] = { name = "Conjured Water", spell = "drink", level = 25, lines = { "Conjured Item" } }
M.items[36] = { name = "Bought Water", spell = "drink", level = 25 }
assert(Read(35, 36)[DRINK].item == 35 and Read(36, 35)[DRINK].item == 35)
M.items[36].level = 30
assert(Read(35, 36)[DRINK].item == 36)
-- A healthstone comes before a mana gem, however strong.
M.items[5514] = { name = "Mana Agate", spell = "Gem", level = 50 }
assert(Read(5514, 5512)[STONE].item == 5512 and Read(5512, 5514)[STONE].item == 5512)
assert(Read(5514)[STONE].item == 5514)

-- Every healthstone and mana gem, by its ID.
for _, id in ipairs({ 5512, 19004, 19005, 5511, 19006, 19007, 5509, 19008, 19009, 5510, 19010, 19011, 9421,
    19012, 19013, 5514, 5513, 8007, 8008 }) do
    M.items[id] = { name = "Stone " .. id, spell = "Stone", sub = 0 }
    assert(Slots(Read(id)) == "- - - - - " .. id .. " - -", "stone " .. id)
end
-- The reagent bag is looked through too.
M.reagent = { 3 }
assert(Slots(Read(1)) == "1 - 3 - - - - -")
M.reagent = {}

-- Quest items: only those with a use, or that a quest in the log offers.
M.items[40] = { name = "Flare", class = 12, spell = "Flare" }
M.items[41] = { name = "Wolf Pelt", class = 12 }
M.items[42] = { name = "Torn Letter", quest = "starts" }
M.items[43] = { name = "Totem", class = 15, spell = "Totem", quest = true }
M.items[44] = { name = "Torch", class = 7 }
M.items[45] = { name = "Hearthstone", class = 15, spell = "Hearthstone" }
consumables, quests = Read(40, 41, 42, 43, 44, 45)
assert(Titles(quests) == "Flare, Totem", Titles(quests))
assert(next(consumables) == nil)
assert(quests[1].item == 40 and quests[1].itemID == 40 and quests[1].icon == 1040)
M.log = { 44 }
assert(Titles(select(2, Read(40, 44, 45))) == "Flare, Torch")
M.log = {}
-- A watched quest the log does not list by index, looked up by its ID.
M.watched = { { 50, 44 } }
assert(Titles(select(2, Read(40, 44, 45))) == "Flare, Torch")
M.watched = {}
assert(Titles(select(2, Read(40, 44, 45))) == "Flare")
-- No item is on both pages: a quest's food, or potion, is a quest item.
M.items[46] = { name = "Quest Stew", spell = "food", sub = 5, quest = true, level = 50 }
Potion(47, "Quest Draught", "Use: Restores health.", { class = 12 })
M.items[48] = { name = "Log Bread", spell = "food", sub = 5, level = 50 }
M.log = { 48 }
consumables, quests = Read(46, 47, 48, 1)
assert(Slots(consumables) == "1 - - - - - - -", Slots(consumables))
assert(Titles(quests) == "Log Bread, Quest Draught, Quest Stew", Titles(quests))
M.log = {}
-- One entry per item, however many stacks.
assert(#select(2, Read({ 40, 5 }, 40)) == 1)

-- Ten quest items make two pages, by name.
DeckCentered = {}
ns.labels, ns.AddSurface = { wheelEmpty = "none" }, function() end
assert(loadfile("DeckCentered/Wheel.lua"))("DeckCentered", ns)
local bag = {}
for index = 1, 10 do
    M.items[60 + index] = { name = ("Errand %02d"):format(11 - index), class = 12, spell = "Use" }
    bag[index] = 60 + index
end
quests = select(2, Read(unpack(bag)))
local data = assert(ns.BuildWheelPages({ version = 1, title = "Quick", groups = {
    { title = "Quest items", entries = quests } } }, { item = true }, true))
assert(#data.pages == 2 and #data.pages[1].entries == 8 and #data.pages[2].entries == 2)
assert(data.pages[1].entries[1].title == "Errand 01" and data.pages[2].entries[2].title == "Errand 10")

-- Data not there yet: the item is asked for and left out.
M.items[1].unloaded = true
local _, _, waiting = Read(1)
assert(waiting[1] and M.requested[1] == 1)
assert(next((Read(1))) == nil)
M.items[1].unloaded = nil
consumables, _, waiting = Read(1)
assert(consumables[FOOD].item == 1 and next(waiting) == nil)

-- Restricted and missing answers cause no error.
local originals = {}
local function Answering(owner, name, answer)
    originals[#originals + 1] = { owner, name, owner[name] }
    owner[name] = answer
end
local function Restore()
    for _, original in ipairs(originals) do original[1][original[2]] = original[3] end
    originals = {}
end
local function Survives(owner, name, answer)
    Answering(owner, name, answer)
    M.log = { 44 }
    local ok, err = pcall(function() Read(1, 3, 5512, 36, 40, 43, 44) end)
    M.log = {}
    Restore()
    assert(ok, name .. ": " .. tostring(err))
end
local function Nothing() end
local function Restricted() return Secret() end
local function Many()
    return Secret(), Secret(), Secret(), Secret(), Secret(), Secret(), Secret(), Secret(), Secret(), Secret(),
        Secret(), Secret(), Secret()
end
for _, answer in ipairs({ Nothing, Restricted, Many }) do
    Survives(C_Item, "GetItemInfo", answer)
    Survives(C_Item, "GetItemSpell", answer)
    Survives(C_Item, "IsUsableItem", answer)
    Survives(C_QuestLog, "GetNumQuestLogEntries", answer)
    Survives(_G, "GetQuestLogSpecialItemInfo", answer)
    Survives(_G, "UnitLevel", answer)
    Survives(C_Spell, "GetSpellName", answer == Nothing and Nothing or function() return "Food" end)
end
Survives(C_TooltipInfo, "GetItemByID", Nothing)
Survives(C_TooltipInfo, "GetItemByID", function() return { lines = { { leftText = Secret() }, {} } } end)
Survives(C_Container, "GetContainerItemQuestInfo", Nothing)
Survives(C_Container, "GetContainerItemQuestInfo", function() return { isQuestItem = Secret() } end)
Survives(C_Container, "GetContainerItemInfo", Nothing)
Survives(C_Container, "GetContainerItemInfo", function() return { itemID = Secret() } end)
Survives(C_Container, "GetContainerItemInfo", function() return { itemID = 1, iconFileID = Secret() } end)
Survives(_G, "GetQuestLogSpecialItemInfo", nil)
M.watched = { { 50, 44 } }
for _, name in ipairs({ "GetNumQuestWatches", "GetQuestIDForQuestWatchIndex", "GetLogIndexForQuestID" }) do
    Survives(C_QuestLog, name, function() return nil end)
    Survives(C_QuestLog, name, function() return Secret() end)
end
M.watched = {}
-- A withheld level excludes nothing; a withheld answer about use ranks as usual.
Answering(_G, "UnitLevel", Restricted)
assert(Read(32)[FOOD].item == 32)
Restore()
Answering(C_Item, "IsUsableItem", Restricted)
assert(Read(30, 31)[FOOD].item == 31)
Restore()

-- Real items, in an English and a German client.
local REAL = assert(loadfile("tests/lib/real_items.lua"))()
local CLIENT = {
    en = { health = "Health", mana = "Mana", conjured = "Conjured Item", use = "Use:", requires = "Requires %s (%d)" },
    de = { health = "Gesundheit", mana = "Mana", conjured = "Herbeigezauberter Gegenstand", use = "Benutzen:",
        requires = "Benötigt %s (%d)" },
}
local NAMES = { "food", "drink", "health potion", "mana potion", "bandage", "stone", "elixir", "scroll" }
-- Loads every real item into the mock as a client of that language shows it.
local function Client(code)
    language = code
    local client = CLIENT[code]
    HEALTH, MANA, ITEM_CONJURED, ITEM_SPELL_TRIGGER_ONUSE = client.health, client.mana, client.conjured, client.use
    M.items = {}
    for id, row in pairs(REAL) do
        local text = row[code == "en" and 4 or 5]
        local lines = { client.use .. " " .. text[3] }
        if row[6] then
            table.insert(lines, 1, client.requires:format(SPELL_NAMES[code][746], row[6]))
        end
        M.items[id] = { name = text[1], spell = text[2], sub = row[1], level = row[2], minLevel = row[3],
            lines = lines }
    end
end
-- Each item alone takes the named slot, or none.
local function Alone(expected)
    for _, code in ipairs({ "en", "de" }) do
        Client(code)
        for id, name in pairs(expected) do
            local slots = Slots(Read(id))
            local want = { "-", "-", "-", "-", "-", "-", "-", "-" }
            for slot = 1, 8 do
                if NAMES[slot] == name then want[slot] = tostring(id) end
            end
            assert(slots == table.concat(want, " "), code .. " " .. M.items[id].name .. ": " .. slots)
        end
    end
end
-- The winner of a slot among several items, in both languages and any order.
local function Wins(slot, winner, ...)
    for _, id in ipairs({ ... }) do assert(REAL[id], "no fixture for " .. id) end
    local ids = { ... }
    for _, code in ipairs({ "en", "de" }) do
        Client(code)
        for turn = 1, #ids do
            local first = table.remove(ids, 1)
            ids[#ids + 1] = first
            local entry = Read(unpack(ids))[slot]
            assert(entry and entry.item == winner,
                code .. ": " .. (entry and entry.title or "nothing") .. " instead of " .. M.items[winner].name)
        end
    end
end

-- The food and drink slots, by what an item restores.
Alone({
    [4536] = "food",    -- Shiny Red Apple
    [159] = "drink",    -- Refreshing Spring Water
    [5473] = "food",    -- Scorpid Surprise, which "heals damage"
    [1401] = "food",    -- Green Tea Leaf heals and restores mana
    [13724] = "food",   -- Enriched Manna Biscuit restores both
    [282018] = "food",  -- Restorative Bread, both while drinking, no Drink spell
    [19696] = "food",   -- Harvest Bread
    [23172] = "food",   -- Refreshing Red Apple, whose German text is English
    [17198] = "food",   -- Egg Nog
    [1072] = "drink",   -- Full Moonshine restores mana only
    [249865] = "drink", -- Peace Tea
    [249867] = "drink", -- Root Tea
    [249876] = "drink", -- Wicked Smoothie
})
for _, id in ipairs({ 2595, 4600, 6522, 7676, 12217, 21151 }) do Alone({ [id] = false }) end
-- The tea's own spell, the bourbon and the Thistle Tea, beside real food.
Client("en")
assert(Slots(Read(4544, 2595, 7676, 249867, 6522)) == "4544 249867 - - - - - -", Slots(Read(4544, 2595, 7676, 249867)))
-- A potion that only mentions health is no healing potion.
Alone({ [12190] = false, [3928] = "health potion", [3827] = "mana potion", [2456] = "health potion",
    [18253] = "health potion", [4596] = "health potion" })
Wins(HEALING, 3928, 3928, 12190)
-- Neither mentioning nor costing health restores it, except for a Drink's own
-- spell, which never goes by its text.
Client("en")
M.items[1] = { name = "Spiked Tea", spell = "Tea", sub = 5,
    lines = { "Use: Restores 100 mana over 10 sec.  Also increases your maximum health by 10." } }
M.items[2] = { name = "Bitter Tea", spell = "Tea", sub = 5,
    lines = { "Use: Restores 100 mana. Costs 50 health." } }
M.items[3] = { name = "Blood Tea", spell = "Drink", sub = 5,
    lines = { "Use: Restores 100 mana at the cost of 50 health." } }
M.items[4] = { name = "Hearty Ale", spell = "Ale", sub = 5, lines = { "Use: A strong ale.  Good for your health." } }
for id, slot in pairs({ DRINK, DRINK, DRINK }) do
    assert(Read(id)[slot] and not Read(id)[FOOD], M.items[id].name)
end
assert(next((Read(4))) == nil, "an ale that mentions health")
-- The nutritious spells are food and drink spells too.
M.items[5] = { name = "Rich Tea", spell = "Nutritious Drink", sub = 5,
    lines = { "Use: Restores 100 health and 100 mana." } }
M.items[6] = { name = "Rich Meal", spell = "Nutritious Food", sub = 5, lines = { "Use: Restores 100 mana." } }
assert(Read(5)[DRINK] and not Read(5)[FOOD] and Read(6)[FOOD] and not Read(6)[DRINK])
Client("de")
M.items[1] = { name = "Scharfer Tee", spell = "Tee", sub = 5,
    lines = { "Benutzen: Stellt im Verlauf von 10 Sek. 100 Mana wieder her. Erhöht außerdem die Gesundheit um 10." } }
assert(Read(1)[DRINK] and not Read(1)[FOOD])
Client("en")

-- What the game files as other consumables, and the German drinks.
Alone({
    [18839] = "health potion",  -- Combat Healing Potion
    [223913] = "health potion", [223914] = "health potion",
    [18841] = "mana potion",    -- Combat Mana Potion
    [19060] = "food", [19061] = "food", [19062] = "food", [20064] = "food", [272053] = "food",
    [11950] = "food", [21537] = "food",
    [19318] = "drink",          -- Bottled Alterac Spring Water
    [13813] = "drink",          -- Blessed Sunfruit Juice
    [19997] = "drink",          -- Harvest Nectar, "Getränk" in German
    [21241] = "drink",          -- Winter Veil Eggnog
    [22192] = "elixir", [22193] = "elixir",  -- Bloodkelp elixirs
})

-- What works only in a battleground or a zone fills a slot nothing else can,
-- whatever its level.
Wins(BANDAGE, 8545, 8545, 19068)          -- Heavy Mageweave before Warsong silk
Wins(BANDAGE, 1251, 1251, 19066, 19307)   -- even Linen before both runecloth ones
Wins(BANDAGE, 19307, 19307, 19067)        -- among themselves by level
Wins(FOOD, 4540, 4540, 19060)             -- Tough Hunk of Bread before a ration
Wins(HEALING, 118, 118, 17348, 223913)    -- Minor Healing Potion before the limited ones
Wins(MANAPOTION, 3827, 3827, 17351)
Alone({ [19068] = "bandage", [19060] = "food", [17348] = "health potion", [17351] = "mana potion" })
-- Crafted bandages by strength, which their one item level does not tell.
local crafted = { 1251, 2581, 3530, 3531, 6450, 6451, 8544, 8545 }
for count = 2, #crafted do Wins(BANDAGE, crafted[count], unpack(crafted, 1, count)) end
Wins(BANDAGE, 14530, 8545, 14529, 14530)
-- By the skill they ask for, not by their IDs.
Client("de")
local function Dressing(id, rank)
    M.items[id] = { name = "Verband " .. rank, spell = "Erste Hilfe", sub = 7,
        lines = { ("Benötigt Erste Hilfe (%d)"):format(rank) } }
end
Dressing(1, 175)
Dressing(2, 1)
assert(Read(1, 2)[BANDAGE].item == 1 and Read(2, 1)[BANDAGE].item == 1)
-- The healthstones of one level still go by their improved rank's higher ID.
for _, id in ipairs({ 5512, 19004, 19005 }) do
    M.items[id] = { name = "Minor Healthstone", spell = "Healthstone", sub = 0 }
end
assert(Read(5512, 19005, 19004)[STONE].item == 19005 and Read(19005, 19004, 5512)[STONE].item == 19005)
Client("en")

-- Buff drinks rank below plain ones, as buff food does.
Wins(DRINK, 1205, 1205, 249867)   -- Melon Juice before Root Tea of its level
Wins(DRINK, 159, 159, 249866)     -- the weakest water before Royal Tea
Wins(DRINK, 159, 159, 19318)      -- and before the buffing Alterac water
Wins(DRINK, 159, 159, 13813)
Wins(FOOD, 4540, 4540, 13810)     -- Tough Hunk of Bread before Blessed Sunfruit
Wins(FOOD, 4540, 4540, 11950)
-- The energy drink's own level is the lowest there is.
Client("en")
M.items[1] = { name = "Crumb", spell = "Food", sub = 5, level = 1 }
assert(Read(1, 23176)[FOOD].item == 1 and Read(23176)[FOOD].item == 23176)
Wins(FOOD, 4540, 4540, 232436)
Wins(FOOD, 4540, 4540, 232438)

-- Health and mana together, also at once: food. Potions stay potions.
Alone({
    [11952] = "food",   -- Night Dragon's Breath
    [15723] = "food",   -- Tea with Sugar
    [17747] = "food",   -- Razorlash Root
    [14894] = "food",   -- Lily Root
    [255663] = "food",  -- Windstone, in Skywall only
    [11951] = "food",   -- Whipper Root Tuber, health at once
    [9144] = "health potion",  -- Wildvine Potion
})
Wins(FOOD, 4540, 4540, 255663)

-- One the game reports as unusable ranks below a usable limited one.
Client("en")
M.items[14530].usable = false       -- Heavy Runecloth Bandage, beyond the skill
assert(Read(14530, 19068)[BANDAGE].item == 19068 and Read(19068, 14530)[BANDAGE].item == 19068)
M.items[19068].usable = false       -- neither: the one that works everywhere
assert(Read(14530, 19068)[BANDAGE].item == 14530 and Read(19068, 14530)[BANDAGE].item == 14530)

-- Every entry of the ID lists, with made-up stats.
Client("en")
local function Made(id, spell, level)
    M.items[id] = { name = "Item " .. id, spell = spell, sub = 8, level = level }
end
local function Listed(slot, ...)
    for _, id in ipairs({ ... }) do
        Made(id, "Thing", 1)
        assert(Read(id)[slot], "not in its slot: " .. id)
    end
end
Listed(FOOD, 1401, 23172, 11950, 21537, 23176, 11952, 14894, 15723, 17747, 255663, 19060, 19061, 19062,
    272053, 272054, 272055, 20062, 20063, 20064, 20222, 20223, 20224, 20225, 20226, 20227)
Listed(DRINK, 13813, 19318)
Listed(ELIXIR, 22192, 22193)
-- A plain food of the lowest level and ID beats a stronger listed one.
Made(1, "Food", 1)
local function Below(...)
    for _, id in ipairs({ ... }) do
        Made(id, "Food", 50)
        assert(Read(1, id)[FOOD].item == 1 and Read(id)[FOOD].item == id, "not ranked below: " .. id)
    end
end
Below(11950, 13810, 13813, 19318, 23176, 232436, 232438)          -- buffs
Below(19066, 19067, 19068, 19307, 20065, 20066, 20067, 20232, 20234, 20235, 20237, 20243, 20244,
    272056, 272057, 272058, 19060, 19061, 19062, 272053, 272054, 272055,
    20062, 20063, 20064, 20222, 20223, 20224, 20225, 20226, 20227,
    17348, 17349, 17351, 17352, 223913, 223914, 255663)           -- battleground and zone items
-- A bandage's skill is the First Aid one, not another number in its tooltip.
M.items[2] = { name = "Field Kit", spell = "First Aid", sub = 7,
    lines = { "Requires Engineering (300)", "Requires First Aid (100)" } }
M.items[3] = { name = "Dressing", spell = "First Aid", sub = 7, lines = { "Requires First Aid (200)" } }
assert(Read(2, 3)[BANDAGE].item == 3 and Read(3, 2)[BANDAGE].item == 3)

-- The worn items with a use: the trinkets each in their own place, the rest
-- after them in the order of their slots.
local function Gear(worn)
    M.worn = worn
    return (ns.ReadWornItems())
end
local function Places(entries)
    local out = {}
    for place = 1, 9 do out[#out + 1] = entries[place] and entries[place].worn or "-" end
    return table.concat(out, " ")
end
for id = 601, 612 do M.items[id] = { name = "Gear " .. id, spell = "Use" } end
M.items[620] = { name = "Plain Gear" }
assert(Places(Gear({})) == "- - - - - - - - -")
assert(Places(Gear({ [13] = 620, [14] = 601, [6] = 602, [16] = 603, [1] = 604, [5] = 620 })) == "- 14 1 6 16 - - - -")
assert(Places(Gear({ [13] = 601 })) == "13 - - - - - - - -")
local same = Gear({ [13] = 601, [14] = 601 })
assert(Places(same) == "13 14 - - - - - - -" and same[1].macro == "/use 13" and same[2].macro == "/use 14")
assert(same[1].title == "Gear 601" and same[1].icon == 1601 and same[1].item == nil and same[1].itemID == nil)
-- Every slot can hold one; a page holds eight.
local all = {}
for slot = 1, 19 do all[slot] = 601 end
local full = Gear(all)
assert(Places(full) == "13 14 1 2 3 4 5 6 -", Places(full))
for place in pairs(full) do assert(place >= 1 and place <= 8) end
-- A name still loading is asked for.
M.items[610].unloaded = true
M.requested = {}
M.worn = { [13] = 610, [14] = 601 }
local found, loading = ns.ReadWornItems()
assert(Places(found) == "- 14 - - - - - - -" and loading[610] and M.requested[610] == 1)
M.items[610].unloaded = nil
-- Restricted or missing answers leave the slot out.
M.worn = { [13] = 601 }
local function Withheld(owner, name, answer, places)
    local original = owner[name]
    owner[name] = answer
    local ok, entries = pcall(Gear, { [13] = 601 })
    owner[name] = original
    assert(ok, name .. ": " .. tostring(entries))
    assert(Places(entries) == places, name .. ": " .. Places(entries))
    return entries
end
local none = "- - - - - - - - -"
Withheld(_G, "GetInventoryItemID", function() return Secret() end, none)
Withheld(_G, "GetInventoryItemID", nil, none)
for _, answer in ipairs({ function() return Secret() end, false }) do
    local entries = Withheld(_G, "GetInventoryItemTexture", answer or nil, "13 - - - - - - - -")
    assert(entries[1].icon == 134400)
end
Withheld(C_Item, "GetItemNameByID", function() return Secret() end, none)
Withheld(C_Item, "GetItemSpell", function() return Secret() end, none)

-- The bag pages hold nothing that can be equipped, also not what the log
-- names: picking it there would equip it.
M.items[630] = { name = "Bag Trinket", spell = "Use", class = 12, equip = "INVTYPE_TRINKET" }
M.items[631] = { name = "Quest Sword", spell = "Use", class = 12, equip = "INVTYPE_WEAPON" }
M.items[632] = { name = "Logged Belt", spell = "Use", equip = "INVTYPE_WAIST" }
M.items[633] = { name = "Worn Twin", spell = "Use", class = 12, equip = "INVTYPE_WAIST" }
M.items[634] = { name = "Worn Elixir", spell = "Use", sub = 2, equip = "INVTYPE_TRINKET" }
-- What cannot be equipped stays, however the client says so.
M.items[635] = { name = "Letter", spell = "Use", class = 12 }
M.items[636] = { name = "Totem", spell = "Use", class = 12, equip = "INVTYPE_NON_EQUIP_IGNORE" }
M.items[637] = { name = "Named Stick", spell = "Use" }
M.items[638] = { name = "Brew", spell = "Use", sub = 2 }
M.worn, M.log, M.bag = { [6] = 633 }, { 632, 637 }, { 630, 631, 632, 633, 634, 635, 636, 637, 638 }
local consumables, quests = ns.ReadBagItems()
assert(Titles(quests) == "Letter, Named Stick, Totem", Titles(quests))
assert(consumables[ELIXIR].item == 638)
M.items[638] = nil
assert(not next((ns.ReadBagItems())))
-- Once worn, it is on the equipment page.
assert(Places(Gear({ [16] = 631 })) == "- - 16 - - - - - -")
M.worn, M.log = {}, {}

print("quick wheel items: ok")
