local ADDON_NAME, ns = ...

SLASH_DECKCENTERED1 = "/dc"
SlashCmdList.DECKCENTERED = function(message)
    if message and message:match("%S") then
        DEFAULT_CHAT_FRAME:AddMessage("DeckCentered: /dc")
        return
    end
    ns.OpenSettings()
end

local function RegisterSettingsLauncher()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
        return
    end

    local panel = CreateFrame("Frame")
    panel.name = "DeckCentered"

    local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    button:SetSize(180, 26)
    button:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    button:SetText(ns.labels.openWindow)
    button:SetScript("OnClick", function()
        if not ns.OpenSettings() then
            return
        end
        if SettingsPanel and SettingsPanel:IsShown() then
            SettingsPanel:Hide()
        end
    end)

    local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, addonName)
    if addonName ~= ADDON_NAME then
        return
    end
    self:UnregisterEvent("ADDON_LOADED")
    DeckCenteredDB = type(DeckCenteredDB) == "table" and DeckCenteredDB or {}
    for _, feature in ipairs(ns.features) do
        if type(DeckCenteredDB[feature.key]) ~= "boolean" then DeckCenteredDB[feature.key] = feature.default end
        feature.start(ns.OpenSettings)
    end
    RegisterSettingsLauncher()
end)
