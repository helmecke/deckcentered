local frames, events = {}, {}
local noop = function() end
local Widget = {
    SetFrameStrata = noop, SetSize = noop, SetAllPoints = noop, SetTexture = noop,
    SetWidth = noop, SetScale = noop, ClearAllPoints = noop,
    SetAlpha = noop, RegisterEvent = noop,
}
function Widget:Show() self.shown = true end
function Widget:Hide() self.shown = false end
function Widget:SetScript(event, callback) self[event] = callback end
function Widget:SetPoint(_, anchor) self.anchor = anchor end
function Widget:GetEffectiveScale() return 1 end
local function NewWidget()
    return setmetatable({}, { __index = Widget })
end
Widget.CreateTexture = NewWidget
function Widget:CreateFontString()
    self.label = NewWidget()
    return self.label
end
function Widget:SetText(text) self.text = text end
function Widget:SetFrameRef(_, frame) self.target = frame end
function Widget:Execute()
    self.target:Hide()
    events["Gamepad.HideMainMenu"]()
end
function CreateFrame()
    local frame = NewWidget()
    frames[#frames + 1] = frame
    return frame
end
UIParent = NewWidget()
EventRegistry = {
    RegisterCallback = function(_, event, callback) events[event] = callback end,
}
local pending
C_Timer = { After = function(_, callback) pending = callback end }
local bound = false
GamepadMode = { IsBindingGroupActive = function() return bound end }
DeckCenteredDB = { nativeWheelSettings = true }
local ns = {}
function GetLocale() return "enUS" end
assert(loadfile("DeckCentered/Locales.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/SettingsRegistry.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/InputState.lua"))("DeckCentered", ns)
ns.GamepadModeEnabled = function() return true end
ns.NativeInputBlocked = function() return false end

local right = { buttons = { "time", "calendar", [5] = "pvp" } }
GamepadRadial = NewWidget()
local wheel = GamepadRadial
wheel.mainMenuPages = { {}, {}, right }
wheel.SegmentList = {}
wheel.inputBindings = {}
wheel.IsShown = function(self) return self.shown end
wheel.IsForbidden = function() return false end
for i = 1, 8 do
    local segment = NewWidget()
    segment.GetIconOffset = function() return 0, 0 end
    segment.GetIconLabelAnchor = segment.GetIconOffset
    wheel.SegmentList[i] = segment
end

local opened = 0
assert(loadfile("DeckCentered/NativeWheelSettings.lua"))("DeckCentered", ns)
ns.StartNativeWheelSettings(function() opened = opened + 1 end)
local observer = frames[1]
local function ShowWheel(page)
    wheel.currentPage = page
    wheel:Show()
    events["Gamepad.ShowMainMenu"]()
end
local function Sample(index, distance)
    wheel.currentIndex, wheel.lastDistanceSq = index, distance
    if observer.shown then observer:OnUpdate(0.016) end
end

ShowWheel(wheel.mainMenuPages[2])
Sample(8, 1)
assert(not frames[2], "only the right page shows the shortcut")
wheel.currentPage = right
Sample(3, 1)
Sample(0, 0)
local overlay = frames[2]
assert(overlay.label.text == "DeckCentered")
assert(overlay.shown and overlay.anchor == wheel.SegmentList[8], "first empty wedge remains free")
assert(not pending and wheel.shown, "releasing on Questie's wedge doesn't open settings")

Sample(8, 1)
wheel.isCancelled = true
Sample(0, 0)
wheel.isCancelled = false
Sample(0, 0)
assert(not pending and wheel.shown, "cancelled selection doesn't activate")

Sample(8, 1)
Sample(0, 0)
assert(not wheel.shown and not overlay.shown and opened == 0 and pending, "dismiss before opening")
pending()
pending = nil
assert(opened == 1, "open after the wheel releases bindings")

ShowWheel(right)
Sample(8, 1)
Sample(0, 0)
bound = true
pending()
pending = nil
assert(opened == 1, "do not open while native bindings remain active")

DeckCenteredDB.nativeWheelSettings = false
ShowWheel(right)
Sample(8, 1)
Sample(0, 0)
assert(not overlay.shown and not pending and wheel.shown, "opt-out leaves the native wheel alone")
print("native wheel settings: ok")
