local ADDON_NAME, ns = ...

SLASH_DECKCENTERED1 = "/dc"
SlashCmdList.DECKCENTERED = function(message)
    if message and message:match("%S") then
        DEFAULT_CHAT_FRAME:AddMessage("DeckCentered: /dc")
        return
    end
    ns.OpenSettings()
end

-- The Quick wheel's own subpage: a switch per item page and one for the sounds
-- of every wheel, on unless saved off.
local function RegisterQuickWheel()
    local saved = type(DeckCenteredDB.quickWheel) == "table" and DeckCenteredDB.quickWheel or {}
    DeckCenteredDB.quickWheel = saved
    local L = ns.labels
    local function Switch(key, label, tooltip)
        return { id = key, type = "toggle", category = "controller", label = label, tooltip = tooltip,
            default = true,
            get = function() return saved[key] ~= false end,
            set = function(value)
                saved[key] = value
                ns.PublishQuickWheel()
            end }
    end
    DeckCentered:RegisterSettings({ version = 1, id = "QuickWheel", name = L.wheelQuick, settings = {
        Switch("consumables", L.wheelConsumables, L.wheelConsumablesSwitch),
        Switch("quest", L.wheelQuestItems, L.wheelQuestItemsSwitch),
        Switch("equipment", L.wheelEquipment, L.wheelEquipmentSwitch),
        Switch("sounds", L.wheelSounds, L.wheelSoundsSwitch),
    } })
    -- The wheel was published before the saved switches loaded.
    ns.PublishQuickWheel()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, addonName)
    if addonName ~= ADDON_NAME then
        return
    end
    self:UnregisterEvent("ADDON_LOADED")
    DeckCenteredDB = type(DeckCenteredDB) == "table" and DeckCenteredDB or {}
    -- The switches of the removed gamepad shortcuts.
    DeckCenteredDB.menuDoubleTap, DeckCenteredDB.nativeWheelSettings = nil, nil
    RegisterQuickWheel()
    ns.CreateSettingsPages()
end)
