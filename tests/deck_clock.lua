-- examples/DeckClock: standalone use, both load orders with the core's real
-- registry and older hosts.
local frames, timers = {}, {}
local function noOp() end
local Frame = {}
Frame.__index = Frame
function Frame:RegisterEvent() end
function Frame:SetScript(name, script) self.scripts[name] = script end
function Frame:EnableMouse() end
function Frame:Show() self.shown = true end
function Frame:Hide() self.shown = false end
function Frame:IsShown() return self.shown end
function Frame:SetSize(width, height) self.width, self.height = width, height end
function Frame:GetWidth() return self.width end
function Frame:GetHeight() return self.height end
function Frame:GetSize() return self.width, self.height end
function Frame:GetScale() return 1 end
function Frame:GetEffectiveScale() return 1 end
function Frame:SetScale() end
function Frame:ClearAllPoints() self.point = nil end
function Frame:SetPoint(...) self.point = { ... } end
function Frame:SetUserPlaced() end
function Frame:CreateFontString()
    local string = { SetPoint = noOp }
    function string.SetText(_, value) self.time = value end
    return string
end
function CreateFrame()
    local frame = setmetatable({ scripts = {}, shown = true }, Frame)
    frames[#frames + 1] = frame
    return frame
end
UIParent = CreateFrame()
UIParent:SetSize(1280, 800)
SlashCmdList = {}
C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
function GetGameTime() return 23, 42 end
function GetLocale() return "enUS" end
function geterrorhandler() return error end
function issecretvalue() return false end

local function Flush()
    local pending = timers
    timers = {}
    for _, callback in ipairs(pending) do callback() end
end

-- A /reload: only the saved variables and the given host survive.
local function LoadClock()
    local first = #frames + 1
    local ns = {}
    for line in io.lines("examples/DeckClock/DeckClock.toc") do
        local file = line:match("^([%w_]+%.lua)%s*$")
        if file then assert(loadfile("examples/DeckClock/" .. file))("DeckClock", ns) end
    end
    local clock, loader = frames[first], frames[#frames]
    loader.scripts.OnEvent(loader, "ADDON_LOADED", "DeckClock")
    return clock, function(...) loader.scripts.OnEvent(loader, ...) end
end

local function LoadCore()
    local ns = {}
    for _, file in ipairs({ "Locales", "ScreenPlacement", "SettingsRegistry" }) do
        assert(loadfile("DeckCentered/" .. file .. ".lua"))("DeckCentered", ns)
    end
    return ns
end

local function Controls(ns)
    assert(#ns.providers == 1 and ns.providers[1].id == "DeckClock" and ns.providers[1].name == "DeckClock")
    local byKey = {}
    for _, control in ipairs(ns.providers[1].controls) do byKey[control.key] = control end
    return byKey, #ns.providers[1].controls
end

-- Standalone: the command toggles a passive clock and keeps both preferences.
DeckCentered, DeckClockDB = nil, nil
local clock = LoadClock()
assert(clock:IsShown() and clock.time == "23:42" and DeckClockDB.visible == true and DeckClockDB.twelveHour == false)
assert(clock.width == 110 and clock.height == 24 and clock.point[1] == "TOP" and clock.point[5] == -8)
SlashCmdList.DECKCLOCK()
assert(not clock:IsShown() and DeckClockDB.visible == false)
DeckClockDB.placement = { anchor = "BOTTOMLEFT", x = 24, y = 48 }
local Event
clock, Event = LoadClock()
assert(not clock:IsShown(), "a saved hidden clock stays hidden without the host")
assert(clock.point[1] == "BOTTOMLEFT" and clock.point[4] == 24 and clock.point[5] == 48)
for _, event in ipairs({ "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED" }) do
    UIParent:SetSize(120, 800)
    Event(event)
    assert(clock.point[4] == 24, "geometry waits until after the event")
    Flush()
    assert(clock.point[4] == 10 and DeckClockDB.placement.x == 24)
    UIParent:SetSize(1280, 800)
    Event(event)
    Flush()
    assert(clock.point[4] == 24)
end
SlashCmdList.DECKCLOCK()
assert(clock:IsShown())
print("standalone clock: ok")

-- The clock first, then the core.
DeckCentered, DeckClockDB = nil, { visible = false, twelveHour = true }
clock, Event = LoadClock()
local core = LoadCore()
Event("ADDON_LOADED", "DeckCentered")
assert(#core.providers == 0, "waits until the host's handlers have run")
Flush()
local controls, count = Controls(core)
assert(count == 6, "two switches, three placement controls and the reset")
assert(controls.visible.get() == false and controls.twelveHour.get() == true)
Event("ADDON_LOADED", "DeckCentered")
Flush()
assert(#core.providers == 1, "registers once")

-- The core first, then the clock.
DeckCentered = nil
core = LoadCore()
clock, Event = LoadClock()
controls, count = Controls(core)
assert(count == 6 and controls.twelveHour.get() == true, "preferences survive a reload")
Event("ADDON_LOADED", "DeckCentered")
Flush()
assert(#core.providers == 1)

local visible, format, anchor = controls.visible, controls.twelveHour, controls["clockPlacement.anchor"]
assert(visible.default == true and format.default == false and format.parent == visible)
assert(anchor.parent == visible and controls["clockPlacement.reset"].parent == visible)
assert(visible.tooltip:find("/deckclock", 1, true) and format.tooltip:find("AM and PM", 1, true)
    and anchor.tooltip:find("clock appears", 1, true))
assert(visible.enabled() and not format.enabled() and not anchor.enabled(), "hidden clock")
visible.set(true)
assert(clock:IsShown() and format.enabled() and anchor.enabled() and DeckClockDB.twelveHour == true)
format.set(false)
assert(clock.time == "23:42" and DeckClockDB.visible == true, "each switch changes its own preference")
print("optional settings and both load orders: ok")

function GetLocale() return "deDE" end
DeckCentered, DeckClockDB = nil, nil
core = LoadCore()
LoadClock()
controls = Controls(core)
assert(controls.visible.label == "Uhr anzeigen" and controls.visible.tooltip:find("Serverzeit", 1, true)
    and controls.twelveHour.tooltip:find("AM und PM", 1, true)
    and controls["clockPlacement.anchor"].tooltip:find("Uhr", 1, true))
function GetLocale() return "enUS" end

-- A version 1 host with switches only rejects any other type.
local rows
DeckCentered = { RegisterSettings = function(_, spec)
    if spec.version ~= 1 then return false end
    for _, setting in ipairs(spec.settings) do
        if setting.type ~= "toggle" then return false end
    end
    rows = spec.settings
    return true
end }
DeckClockDB = nil
clock = LoadClock()
assert(rows and #rows == 2)
rows[1].set(false)
rows[2].set(true)
assert(not clock:IsShown() and rows[1].get() == false and rows[2].get() == true)
print("legacy host with both switches: ok")
