local ADDON_NAME, ns = ...

local text = {
    showClock = "Show clock",
    twelveHour = "12-hour format",
    clock = "Clock",
    showClockHelp = "Shows the server time on the screen. /deckclock switches it too.",
    twelveHourHelp = "Shows the time with AM and PM instead of counting to 24.",
    clockHelp = "Where the clock appears on the screen.",
}
if GetLocale() == "deDE" then
    text.showClock = "Uhr anzeigen"
    text.twelveHour = "12-Stunden-Format"
    text.clock = "Uhr"
    text.showClockHelp = "Zeigt die Serverzeit auf dem Bildschirm. Auch /deckclock schaltet sie um."
    text.twelveHourHelp = "Zeigt die Zeit mit AM und PM statt im 24-Stunden-Format."
    text.clockHelp = "Wo die Uhr auf dem Bildschirm erscheint."
end

local clock = CreateFrame("Frame", nil, UIParent)
local defaults = { anchor = "TOP", x = 0, y = 8 }
local size = { width = 110, height = 24 }

local function ApplyPlacement()
    ns.ScreenPlacement.apply(clock, ns.ScreenPlacement.resolve(defaults, DeckClockDB.placement), size)
end
clock:EnableMouse(false)
clock:Hide()

local display = clock:CreateFontString(nil, "OVERLAY", "GameFontNormal")
display:SetPoint("CENTER")

local function UpdateTime()
    local hour, minute = GetGameTime()
    if not hour or not minute then
        display:SetText("--:--")
        return
    end
    if DeckClockDB.twelveHour then
        display:SetText(string.format("%d:%02d %s", (hour + 11) % 12 + 1, minute, hour < 12 and "AM" or "PM"))
    else
        display:SetText(string.format("%02d:%02d", hour, minute))
    end
end

local elapsedTime = 0
clock:SetScript("OnUpdate", function(_, elapsed)
    elapsedTime = elapsedTime + elapsed
    if elapsedTime >= 10 then
        elapsedTime = 0
        UpdateTime()
    end
end)

local function SetVisible(visible)
    DeckClockDB.visible = visible
    if visible then
        UpdateTime()
        clock:Show()
    else
        clock:Hide()
    end
end

local registered = false
local initialized = false
local function RegisterSettings()
    if registered or not initialized or not DeckCentered
        or type(DeckCentered.RegisterSettings) ~= "function" then
        return
    end

    local spec = {
        version = 1,
        id = "DeckClock",
        name = "DeckClock",
        settings = {
            {
                id = "visible",
                type = "toggle",
                category = "display",
                label = text.showClock,
                tooltip = text.showClockHelp,
                default = true,
                get = function() return DeckClockDB.visible end,
                set = SetVisible,
            },
            {
                id = "twelveHour",
                type = "toggle",
                category = "display",
                label = text.twelveHour,
                tooltip = text.twelveHourHelp,
                default = false,
                parent = "visible",
                get = function() return DeckClockDB.twelveHour end,
                set = function(value)
                    DeckClockDB.twelveHour = value
                    UpdateTime()
                end,
            },
        },
    }
    if DeckCentered.supportsPlacement == true then
        spec.settings[#spec.settings + 1] = {
            id = "clockPlacement",
            type = "placement",
            category = "display",
            label = text.clock,
            tooltip = text.clockHelp,
            parent = "visible",
            defaults = defaults,
            editable = { anchor = true, x = true, y = true },
            get = function() return DeckClockDB.placement end,
            set = function(value)
                DeckClockDB.placement = value
                ApplyPlacement()
            end,
        }
    end
    registered = DeckCentered:RegisterSettings(spec) == true
end

SLASH_DECKCLOCK1 = "/deckclock"
SlashCmdList.DECKCLOCK = function()
    if initialized then
        SetVisible(not DeckClockDB.visible)
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("DISPLAY_SIZE_CHANGED")
loader:RegisterEvent("UI_SCALE_CHANGED")
loader:SetScript("OnEvent", function(_, event, addonName)
    if event ~= "ADDON_LOADED" then
        if initialized then C_Timer.After(0, ApplyPlacement) end
        return
    end
    if addonName == ADDON_NAME then
        DeckClockDB = type(DeckClockDB) == "table" and DeckClockDB or {}
        DeckClockDB.twelveHour = DeckClockDB.twelveHour == true
        if type(DeckClockDB.visible) ~= "boolean" then
            DeckClockDB.visible = true
        end
        initialized = true
        ApplyPlacement()
        SetVisible(DeckClockDB.visible)
        RegisterSettings()
    elseif addonName == "DeckCentered" then
        -- Wait until all ADDON_LOADED handlers have initialized the host.
        C_Timer.After(0, RegisterSettings)
    end
end)
