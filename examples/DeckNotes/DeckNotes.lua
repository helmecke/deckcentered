local addonName = ...
local title = "Deck Notes"
local window

local function ShowWindow()
    if not window then
        window = CreateFrame("Frame", "DeckNotesExampleWindow", UIParent, "BasicFrameTemplateWithInset")
        window:SetSize(300, 100)
        window:SetPoint("CENTER")
        window.TitleText:SetText(title)
        local message = window:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        message:SetPoint("CENTER")
        message:SetText("This window belongs to Deck Notes.")
        UISpecialFrames[#UISpecialFrames + 1] = window:GetName()
    end
    window:Show()
end

SLASH_DECKNOTES1 = "/decknotes"
SlashCmdList.DECKNOTES = function()
    if window and window:IsShown() then window:Hide() else ShowWindow() end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= addonName and name ~= "DeckCentered" then return end
    if DeckCentered and type(DeckCentered.RegisterWindow) == "function" then
        local ok = DeckCentered:RegisterWindow({
            version = 1, id = addonName, title = title, icon = 134400, open = ShowWindow,
        })
        if ok then self:UnregisterEvent("ADDON_LOADED") end
    end
end)
