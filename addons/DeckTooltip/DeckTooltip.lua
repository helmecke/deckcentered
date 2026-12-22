local ADDON_NAME, ns = ...

ns.placementDefaults = { anchor = "TOP", x = 0, y = 80 }

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, addonName)
    if addonName ~= ADDON_NAME then return end
    DeckTooltipDB = type(DeckTooltipDB) == "table" and DeckTooltipDB or {}
    DeckTooltipDB.enabled = DeckTooltipDB.enabled ~= false
end)
