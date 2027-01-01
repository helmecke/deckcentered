local ADDON_NAME, ns = ...
-- The provider ID predates the folder name.
local ID = "DeckTooltip"
local NAME = "Tooltip"

ns.placementDefaults = { anchor = "TOP", x = 0, y = 80 }

local de = GetLocale() == "deDE"
local label = de and "Welt-Tooltips platzieren" or "Place world tooltips"
local help = de and "Zeigt den Tooltip des Spiels zu Einheiten und Objekten, die du in der Welt betrachtest, "
    .. "an der unten gewählten Stelle. Ausgeschaltet platziert ihn das Spiel, wie im Bearbeitungsmodus eingestellt."
    or "Shows the game's tooltip of units and objects you inspect in the world at the place chosen below. "
    .. "Switched off, the game places it, as set in its Edit Mode."
local placementHelp = de and "Wo der Welt-Tooltip des Spiels auf dem Bildschirm erscheint."
    or "Where the game's world tooltip appears on the screen."
local initialized = false

local function Refresh()
    if ns.UpdateWorldTooltip then ns.UpdateWorldTooltip() end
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
                tooltip = help,
                default = true,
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
                tooltip = placementHelp,
                parent = "enabled",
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
loader:SetScript("OnEvent", function(_, _, addonName)
    if initialized or addonName ~= ADDON_NAME then return end
    DeckTooltipDB = type(DeckTooltipDB) == "table" and DeckTooltipDB or {}
    DeckTooltipDB.enabled = DeckTooltipDB.enabled ~= false
    initialized = true
    ns.StartWorldTooltip()
    RegisterSettings()
end)
