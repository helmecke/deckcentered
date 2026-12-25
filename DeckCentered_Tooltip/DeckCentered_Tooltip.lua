local ADDON_NAME, ns = ...
-- The provider ID and the settings names predate the folder name.
local ID = "DeckTooltip"
local NAME = "DeckCentered: Tooltip"

ns.placementDefaults = { anchor = "TOP", x = 0, y = 80 }

local label = GetLocale() == "deDE" and "Karte für Welt-Tooltips anzeigen" or "Show world tooltip card"
local variable = "DeckTooltipEnabled"
local initialized, registered = false, false
local nativeSetting

local function Refresh()
    if ns.RefreshWorldCard then ns.RefreshWorldCard() end
end

local function GetEnabled()
    return DeckTooltipDB.enabled
end

local function SetEnabled(enabled)
    if nativeSetting then
        nativeSetting:SetValue(enabled)
    else
        DeckTooltipDB.enabled = enabled
        Refresh()
    end
end

local function RegisterNativeSettings()
    if not (Settings and Settings.RegisterAddOnSetting and Settings.RegisterVerticalLayoutCategory
        and Settings.CreateCheckbox and Settings.RegisterAddOnCategory) then return end
    local category = Settings.RegisterVerticalLayoutCategory(ID)
    nativeSetting = Settings.RegisterAddOnSetting(category, variable, "enabled", DeckTooltipDB, "boolean", label, true)
    nativeSetting:SetValueChangedCallback(Refresh)
    Settings.CreateCheckbox(category, nativeSetting)
    Settings.RegisterAddOnCategory(category)
end

local function RegisterHostSettings()
    if registered or not initialized or not DeckCentered
        or type(DeckCentered.RegisterSettings) ~= "function" then return end
    local spec = {
        version = 1,
        id = ID,
        name = NAME,
        settings = {
            {
                id = "enabled",
                type = "toggle",
                category = "display",
                label = label,
                get = GetEnabled,
                set = SetEnabled,
            },
        },
    }
    if DeckCentered.supportsPlacement == true then
        spec.settings[#spec.settings + 1] = {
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
        }
    end
    registered = DeckCentered:RegisterSettings(spec) == true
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
    if addonName == "DeckCentered" then
        -- Wait for the host's own ADDON_LOADED handlers.
        C_Timer.After(0, RegisterHostSettings)
        return
    end
    if initialized or addonName ~= ADDON_NAME then return end
    DeckTooltipDB = type(DeckTooltipDB) == "table" and DeckTooltipDB or {}
    DeckTooltipDB.enabled = DeckTooltipDB.enabled ~= false
    initialized = true
    ns.StartWorldTooltip()
    RegisterNativeSettings()
    RegisterHostSettings()
end)
