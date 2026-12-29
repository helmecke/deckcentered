local ADDON_NAME, ns = ...

SLASH_DECKCENTERED1 = "/dc"
SlashCmdList.DECKCENTERED = function(message)
    if message and message:match("%S") then
        DEFAULT_CHAT_FRAME:AddMessage("DeckCentered: /dc")
        return
    end
    ns.OpenSettings()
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
    ns.CreateSettingsPages()
end)
