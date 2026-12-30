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
C_Spell = { GetSpellName = function(id)
    return ({ [433] = "Food", [430] = "Drink", [746] = "First Aid", [19705] = "Well Fed" })[id]
end }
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
M.items[12] = { name = "Odd Meal", sub = 5, spell = "Eating" }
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
HEALTH, MANA = "Gesundheit", "Mana"
Potion(22, "Heiltrank", "Benutzen: Stellt 70 bis 90 Punkte Gesundheit wieder her.")
Potion(23, "Manatrank", "Benutzen: Stellt 140 Mana wieder her.")
assert(Slots(Read(22, 23)) == "- - 22 23 - - - -")
assert(next((Read(3))) == nil, "an English word in a German client")
HEALTH = "Health"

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
-- A drink that says so is no buff food.
M.items[34] = { name = "Tea", spell = "drink", level = 30, lines = { "You will become Well Fed." } }
assert(Read(2, 34)[DRINK].item == 34)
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
-- A withheld level excludes nothing; a withheld answer about use ranks as usual.
Answering(_G, "UnitLevel", Restricted)
assert(Read(32)[FOOD].item == 32)
Restore()
Answering(C_Item, "IsUsableItem", Restricted)
assert(Read(30, 31)[FOOD].item == 31)
Restore()

print("quick wheel items: ok")
