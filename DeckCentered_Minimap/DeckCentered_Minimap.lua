-- Experience as a thin ring around the minimap.
local ADDON_NAME = ...

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, addonName)
    if addonName ~= ADDON_NAME then return end
    DeckMinimapDB = type(DeckMinimapDB) == "table" and DeckMinimapDB or {}
    DeckMinimapDB.enabled = DeckMinimapDB.enabled ~= false
end)
