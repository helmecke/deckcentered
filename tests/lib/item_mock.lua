-- Bags, items, their tooltips and the quest log, as the Quick wheel reads them.
-- Installs globals on the test's controller M, which describes the items:
--   M.items[id] = { name, level, minLevel, class, sub, icon, lines, spell,
--       usable, quest, unloaded, uses, cooldown }
-- where spell is "food", "drink", "firstAid" or any name, and lines are the
-- tooltip's below the name. M.bag[slot] = id or { id, stack }; M.worn[slot]
-- the ID worn in an inventory slot, M.wornCooldown[slot] its cooldown. equip is
-- an item's equip location.
return function(M)
    M.items, M.bag, M.log, M.requested, M.reads, M.level = {}, {}, {}, {}, 0, 60
    M.tooltips = {}
    M.worn, M.wornCooldown = {}, {}
    local function Restricted(slot) assert(not issecretvalue(slot), "restricted slot passed back") end
    function GetInventoryItemID(unit, slot)
        assert(unit == "player")
        return M.worn[slot]
    end
    function GetInventoryItemTexture(unit, slot)
        assert(unit == "player")
        local item = M.items[M.worn[slot]]
        if M.worn[slot] then return item and item.icon or 1000 + M.worn[slot] end
    end
    function GetInventoryItemCooldown(unit, slot)
        assert(unit == "player")
        Restricted(slot)
        if M.wornCooldown[slot] then return unpack(M.wornCooldown[slot]) end
        return 0, 0, 1
    end
    local SPELLS = { food = 433, drink = 430, firstAid = 746 }
    local function Item(id)
        local item = M.items[id]
        if item and not item.unloaded then return item end
    end
    -- The reagent bag's items; the others are all in the backpack.
    M.reagent = {}
    local function Slot(slot, bag)
        local held = (bag == 5 and M.reagent or M.bag)[slot]
        if type(held) == "table" then return held[1], held[2] end
        return held, 1
    end
    HEALTH, MANA, ITEM_CONJURED, ITEM_SPELL_TRIGGER_ONUSE = "Health", "Mana", "Conjured Item", "Use:"
    Enum = Enum or {}
    Enum.BagIndex = { Backpack = 0, ReagentBag = 5 }
    C_Container = {
        GetContainerNumSlots = function(bag)
            if bag == 5 then return #M.reagent end
            if bag ~= 0 then return 0 end
            M.reads = M.reads + 1  -- one per look through the bags
            return 40
        end,
        GetContainerItemInfo = function(bag, slot)
            local id, stack = Slot(slot, bag)
            if id then return { itemID = id, iconFileID = 9000, stackCount = stack } end
        end,
        GetContainerItemQuestInfo = function(bag, slot)
            local item = M.items[Slot(slot, bag)]
            local quest = item and item.quest
            return { isQuestItem = quest == true or quest == "starts", questID = quest == "starts" and 7 or nil,
                isActive = false }
        end,
    }
    -- How often each item's count and cooldown were asked for.
    M.counted, M.cooled = {}, {}
    C_Container.GetItemCooldown = function(id)
        M.cooled[id] = (M.cooled[id] or 0) + 1
        local item = M.items[id]
        if item and item.cooldown then return unpack(item.cooldown) end
        return 0, 0, 1
    end
    C_Item = {
        GetItemCount = function(id, bank, uses)
            assert(bank == false and uses == true, "charges not counted")
            M.counted[id] = (M.counted[id] or 0) + 1
            local count = 0
            for slot = 1, 40 do
                local held, stack = Slot(slot)
                if held == id then count = count + stack * (M.items[id].uses or 1) end
            end
            return count
        end,
        GetItemInfo = function(id)
            local item = Item(id)
            if not item then return end
            return item.name, "|Hitem:" .. id .. "|h", 1, item.level or 1, item.minLevel or 0, "type", "subtype", 20,
                item.equip or "INVTYPE_NON_EQUIP_IGNORE", item.icon or 1000 + id, 1, item.class or 0, item.sub or 0
        end,
        GetItemSpell = function(id)
            local item = Item(id)
            local spell = item and item.spell
            if spell then return SPELLS[spell] and C_Spell.GetSpellName(SPELLS[spell]) or spell, 1 end
        end,
        IsUsableItem = function(id)
            local item = Item(id)
            if not item or item.usable == nil then return true, false end
            return item.usable, false
        end,
        GetItemNameByID = function(id)
            assert(not issecretvalue(id), "restricted item ID passed back")
            local item = Item(id)
            if item then return item.name end
        end,
        IsEquippableItem = function(id)
            local equip = M.items[id] and M.items[id].equip
            return equip ~= nil and equip ~= "INVTYPE_NON_EQUIP_IGNORE"
        end,
        RequestLoadItemDataByID = function(id) M.requested[id] = (M.requested[id] or 0) + 1 end,
    }
    C_TooltipInfo = { GetItemByID = function(id)
        local item = Item(id)
        if not item then return end
        local lines = { { leftText = item.name } }
        -- A "late" tooltip has its name only, so far.
        for _, text in ipairs(not item.late and item.lines or {}) do lines[#lines + 1] = { leftText = text } end
        -- Each call is a new instance, M.tooltips[instance] its item. A
        -- "ticking" tooltip never reads the same twice.
        M.tooltips[#M.tooltips + 1] = id
        if item.ticking then lines[#lines + 1] = { leftText = "Ready in " .. #M.tooltips } end
        return { lines = lines, dataInstanceID = #M.tooltips }
    end }
    -- M.watched[i] = { log index, item } is a watched quest whose entry the
    -- log does not count, as under a collapsed header; its ID is 1000 + index.
    M.watched = {}
    C_QuestLog = {
        GetNumQuestLogEntries = function() return #M.log, #M.log end,
        GetNumQuestWatches = function() return #M.watched end,
        GetQuestIDForQuestWatchIndex = function(watch) return M.watched[watch] and 1000 + M.watched[watch][1] end,
        GetLogIndexForQuestID = function(questID)
            assert(not issecretvalue(questID), "restricted quest ID passed back")
            for _, watched in ipairs(M.watched) do
                if 1000 + watched[1] == questID then return watched[1] end
            end
        end,
    }
    function GetQuestLogSpecialItemInfo(index)
        assert(not issecretvalue(index), "restricted log index passed back")
        local id = M.log[index]
        for _, watched in ipairs(M.watched) do
            if watched[1] == index then id = watched[2] end
        end
        if id then return "|Hitem:" .. id .. "::|h[item]|h", 1, 0 end
    end
    function UnitLevel(unit)
        assert(unit == "player")
        return M.level
    end
end
