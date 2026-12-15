local ADDON_NAME = ...

local text = {
    showClock = "Show clock",
    twelveHour = "12-hour format",
}
if GetLocale() == "deDE" then
    text.showClock = "Uhr anzeigen"
    text.twelveHour = "12-Stunden-Format"
end

local clock = CreateFrame("Frame", nil, UIParent)
clock:SetSize(110, 24)
clock:SetPoint("TOP", UIParent, "TOP", 0, -8)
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

    registered = DeckCentered:RegisterSettings({
        version = 1,
        id = "DeckClock",
        name = "DeckClock",
        settings = {
            {
                id = "visible",
                type = "toggle",
                category = "display",
                label = text.showClock,
                get = function() return DeckClockDB.visible end,
                set = SetVisible,
            },
            {
                id = "twelveHour",
                type = "toggle",
                category = "display",
                label = text.twelveHour,
                get = function() return DeckClockDB.twelveHour end,
                set = function(value)
                    DeckClockDB.twelveHour = value
                    UpdateTime()
                end,
            },
        },
    }) == true
end

SLASH_DECKCLOCK1 = "/deckclock"
SlashCmdList.DECKCLOCK = function()
    if initialized then
        SetVisible(not DeckClockDB.visible)
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, addonName)
    if addonName == ADDON_NAME then
        DeckClockDB = type(DeckClockDB) == "table" and DeckClockDB or {}
        DeckClockDB.twelveHour = DeckClockDB.twelveHour == true
        if type(DeckClockDB.visible) ~= "boolean" then
            DeckClockDB.visible = true
        end
        initialized = true
        SetVisible(DeckClockDB.visible)
        RegisterSettings()
    elseif addonName == "DeckCentered" then
        -- Wait until all ADDON_LOADED handlers have initialized the host.
        C_Timer.After(0, RegisterSettings)
    end
end)
