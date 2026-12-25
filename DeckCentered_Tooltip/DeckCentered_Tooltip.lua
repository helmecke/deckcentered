local ADDON_NAME, ns = ...
-- The provider ID predates the folder name.
local ID = "DeckTooltip"
local NAME = "DeckCentered: Tooltip"

ns.placementDefaults = { anchor = "TOP", x = 0, y = 80 }

local label = GetLocale() == "deDE" and "Karte für Welt-Tooltips anzeigen" or "Show world tooltip card"
local initialized = false

local function Refresh()
    if ns.RefreshWorldCard then ns.RefreshWorldCard() end
end

local function RegisterSettings()
    DeckCentered:RegisterSettings({
        version = 1,
        id = ID,
        name = NAME,
        settings = {
            {
                id = "enabled",
                type = "toggle",
                category = "display",
                label = label,
                get = function() return DeckTooltipDB.enabled end,
                set = function(enabled)
                    DeckTooltipDB.enabled = enabled
                    Refresh()
                end,
            },
            {
                id = "tooltipPlacement",
                type = "placement",
                category = "display",
                label = NAME,
                defaults = ns.placementDefaults,
                editable = { anchor = true, x = true, y = true },
                get = function() return DeckTooltipDB.placement end,
                set = function(value)
                    DeckTooltipDB.placement = value
                    Refresh()
                end,
            },
        },
    })
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("DISPLAY_SIZE_CHANGED")
loader:RegisterEvent("UI_SCALE_CHANGED")
loader:SetScript("OnEvent", function(_, event, addonName)
    if event ~= "ADDON_LOADED" then
        if initialized then C_Timer.After(0, Refresh) end
        return
    end
    if initialized or addonName ~= ADDON_NAME then return end
    DeckTooltipDB = type(DeckTooltipDB) == "table" and DeckTooltipDB or {}
    DeckTooltipDB.enabled = DeckTooltipDB.enabled ~= false
    initialized = true
    ns.StartWorldTooltip()
    RegisterSettings()
end)
