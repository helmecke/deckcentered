-- Run from the repository root with Lua 5.1.
local frames, checks, messages = {}, {}, {}
local failFooter, failShow = false, false
local Frame = {}
Frame.__index = Frame

local function effective(frame)
    return frame.shown and (not frame.parent or effective(frame.parent))
end

local function snapshot(frame, result)
    result[frame] = effective(frame)
    for _, child in ipairs(frame.children) do snapshot(child, result) end
end

local function notify(frame, before)
    if not before[frame] and effective(frame) and frame.scripts.OnShow then
        frame.showEvents = frame.showEvents + 1
        frame.scripts.OnShow(frame)
    end
    for _, child in ipairs(frame.children) do notify(child, before) end
end

local function change(frame, fn)
    local before = {}
    snapshot(frame, before)
    fn()
    notify(frame, before)
end

function Frame:SetParent(parent)
    change(self, function()
        if self.parent then
            for i, child in ipairs(self.parent.children) do
                if child == self then table.remove(self.parent.children, i); break end
            end
        end
        self.parent = parent
        if parent then parent.children[#parent.children + 1] = self end
    end)
end
function Frame:SetScript(name, fn)
    self.scripts[name] = fn
    self.scriptAssignments[name] = (self.scriptAssignments[name] or 0) + 1
end
function Frame:RegisterEvent() end
function Frame:UnregisterEvent() end
function Frame:SetChecked(value) self.checked = not not value end
function Frame:GetChecked() return self.checked end
function Frame:SetID(value) self.id = value end
function Frame:GetID() return self.id end
function Frame:GetFrameLevel() return 1 end
function Frame:SetSize() end
function Frame:SetPoint() end
function Frame:ClearAllPoints() end
function Frame:SetClampedToScreen() end
function Frame:SetMovable() end
function Frame:EnableMouse() end
function Frame:RegisterForDrag() end
function Frame:SetFrameStrata() end
function Frame:SetFrameLevel() end
function Frame:SetClampRectInsets() end
function Frame:SetTitle() end
function Frame:SetText(value) self.text = value end
function Frame:LockHighlight() self.highlighted = true end
function Frame:UnlockHighlight() self.highlighted = false end
function Frame:EnableMouseWheel() end
function Frame:StartMoving() end
function Frame:StopMovingOrSizing() end
function Frame:CreateFontString(_, _, template)
    if failFooter and self.name == "DeckCenteredWindow" and template == "GameFontNormalSmall" then
        failFooter = false
        error("injected partial creation failure")
    end
    return setmetatable({ scripts = {}, children = {}, shown = true, showEvents = 0, scriptAssignments = {} }, Frame)
end
function Frame:Show()
    if failShow and self.name == "DeckCenteredWindow" then
        failShow = false
        error("injected show failure")
    end
    change(self, function() self.shown = true end)
end
function Frame:Hide() change(self, function() self.shown = false end) end
function Frame:IsShown() return self.shown end
function Frame:IsVisible() return effective(self) end

local function newFrame(name, parent)
    local frame = setmetatable({
        name = name, scripts = {}, children = {}, shown = true,
        showEvents = 0, scriptAssignments = {},
    }, Frame)
    if parent then frame:SetParent(parent) end
    if name then _G[name] = frame end
    return frame
end

function CreateFrame(kind, name, parent, template)
    -- Exercise the existing fallback tab branch.
    if template == "LargeSideTabButtonTemplate" then error("template unavailable") end
    local f = newFrame(name, parent or UIParent)
    f.kind, f.template = kind, template
    if kind == "CheckButton" then checks[#checks + 1] = f end
    frames[#frames + 1] = f
    return f
end

UIParent = newFrame()
UISpecialFrames, SlashCmdList = {}, {}
local nativePanel
Settings = {
    RegisterCanvasLayoutCategory = function(panel)
        nativePanel = panel
        panel:SetParent(SettingsPanel)
        return panel
    end,
    RegisterAddOnCategory = function() end,
}
SettingsPanel = newFrame("SettingsPanel", UIParent)
DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) messages[#messages + 1] = message end }
local updates = 0
local move, activate
function GetLocale() return "enUS" end
DeckCenteredDB = { enableEditModeControls = false, unrelated = "preserved" }
local menuEvents, radial, held, timer = {}, false, false
GamepadMode = { FrameControlsManager = {} }
GamepadRadial = { IsShown = function() return radial end }
Enum = { BindingContext = { GamepadModeInGameCore = 9 } }
C_KeyBindings = { IsBindingContextActive = function() return true end }
function GetBindingKey() return "PADFORWARD" end
function IsKeyDown() return held end
function GetTime() return 1 end
EventRegistry = { RegisterCallback = function(_, event, fn) menuEvents[event] = fn end }
C_Timer = { After = function(_, fn) timer = fn end }
Frame.HookScript = Frame.SetScript
local ns = {
    GamepadModeEnabled = function() return true end,
    NativeInputBlocked = function() return SettingsPanel:IsShown() end,
    settingsBlockers = { "SettingsPanel" },
    AttachSettingsInput = function(_, _, step, press) move, activate = step, press end,
    UpdateEditModeControls = function() updates = updates + 1 end,
    InitializeEditModeControls = function() end,
}
assert(loadfile("Locales.lua"))("DeckCentered", ns)
assert(loadfile("SettingsRegistry.lua"))("DeckCentered", ns)
assert(loadfile("MenuDoubleTap.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered.lua"))("DeckCentered", ns)
local loader = frames[1]
loader.scripts.OnEvent(loader, "ADDON_LOADED", "DeckCentered")
local function gesture()
    local tick
    for _, frame in ipairs(frames) do
        if frame.scripts.OnUpdate and frame.scripts.OnEvent then tick = frame.scripts.OnUpdate end
    end
    held = false
    tick()
    held, radial = true, true
    menuEvents["Gamepad.ShowMainMenu"]()
    held = false
    tick()
    held, radial = true, false
    menuEvents["Gamepad.HideMainMenu"]()
    if timer then timer(); timer = nil end
end
assert(#checks == 0, "native settings has no Edit Mode checkbox")
assert(DeckCenteredDB.unrelated == "preserved", "saved variables remain intact")
assert(DeckCenteredDB.menuDoubleTap == true)
local launcher
for _, frame in ipairs(frames) do
    if frame.parent == nativePanel and frame.template == "UIPanelButtonTemplate" then launcher = frame end
end
assert(launcher and launcher.scripts.OnClick, "native launcher exists")

-- Run a cold gesture in a separate process to preserve the partial-creation case.
if arg[1] == "cold" then
    SettingsPanel:Hide()
    assert(not DeckCenteredWindow)
    gesture()
    assert(DeckCenteredWindow:IsShown() and DeckCenteredWindow.deckCenteredSelectedTab == 1)
    print("cold gesture: ok")
    return
end

-- A partial window creation failure must leave Settings open.
failFooter = true
launcher.scripts.OnClick(launcher)
assert(SettingsPanel:IsShown() and #messages == 1, "partial failure keeps Settings open")
assert(#checks == 0, "partial window has no Edit Mode checkbox")
assert(not DeckCenteredWindow:IsShown(), "partial window hidden")

SettingsPanel:Hide()
gesture()
assert(DeckCenteredWindow:IsShown(), "first successful open by gesture before /dc")
DeckCenteredWindow:Hide()
SettingsPanel:Show()
launcher.scripts.OnClick(launcher)
assert(not SettingsPanel:IsShown() and DeckCenteredWindow:IsShown(), "successful launcher closes Settings")
assert(#checks == 0, "General page has no Edit Mode checkbox")
local toggle = DeckCenteredWindow.deckCenteredTabs[1].buttons[1]
assert(toggle.text == "Double-tap Menu to open settings: On")
toggle.scripts.OnClick(toggle)
assert(DeckCenteredDB.menuDoubleTap == false and toggle.text:find("Off$"))
loader.scripts.OnEvent(loader, "ADDON_LOADED", "DeckCentered")
assert(DeckCenteredDB.menuDoubleTap == false and DeckCenteredDB.unrelated == "preserved")

DeckCenteredWindow:Hide()
SlashCmdList.DECKCENTERED("")
assert(DeckCenteredWindow:IsShown(), "/dc reopens the window")
activate()
assert(DeckCenteredDB.menuDoubleTap and toggle.text:find("On$"), "/dc can restore the gesture")

DeckCenteredWindow:Hide()
SettingsPanel:Show()
failShow = true
launcher.scripts.OnClick(launcher)
assert(SettingsPanel:IsShown() and not DeckCenteredWindow:IsShown(), "show failure keeps Settings open")
assert(#messages == 2 and #checks == 0, "show failure reports once without adding controls")
launcher.scripts.OnClick(launcher)
assert(not SettingsPanel:IsShown() and DeckCenteredWindow:IsShown(), "show retry closes Settings")
assert(#checks == 0 and updates == 0, "retry does not add controls or invoke setting callback")
print("settings entry points and lifecycle: ok")

local win = DeckCenteredWindow
assert(#win.deckCenteredTabs == 1, "no empty extension tabs")
function GetGameTime() return 23, 42 end
local function loadClock()
    local clock = #frames + 1
    assert(loadfile("examples/DeckClock/DeckClock.lua"))("DeckClock", {})
    local listener = frames[#frames]
    listener.scripts.OnEvent(listener, "ADDON_LOADED", "DeckClock")
    return frames[clock], listener
end
local clock = loadClock()
assert(clock:IsShown() and #win.deckCenteredTabs == 2, "late clock creates the Display tab")
win.deckCenteredFocused = true
win.deckCenteredStepTab(1)
assert(win.deckCenteredFooter.text:find("DeckClock"), "source shown")
local display = win.deckCenteredTabs[2]
local first, second = display.buttons[1], display.buttons[2]
assert(first.highlighted and not second.highlighted)
move(1)
assert(not first.highlighted and second.highlighted and win.deckCenteredFooter.text:find("2/2"))
gesture()
assert(win:IsShown() and win.deckCenteredSelectedTab == 2 and display.cursor == 2)
activate()
assert(DeckClockDB.twelveHour and clock:IsShown(), "second row changes format only")
move(-1)
assert(first.highlighted and not second.highlighted)
activate()
assert(not clock:IsShown() and DeckClockDB.twelveHour, "first row changes visibility only")
win:Hide()
SlashCmdList.DECKCLOCK()
SlashCmdList.DECKCENTERED("")
assert(display.buttons[1].text:find("On$"), "external change reflected on reopen")
display.buttons[1].scripts.OnClick(display.buttons[1])
assert(not clock:IsShown(), "mouse changes same preference")

local broken = { id = "broken", type = "toggle", category = "display", label = "Broken",
    get = function() error("getter") end, set = function() error("setter") end }
local spec = { version = 1, id = "Other", name = "Other", settings = { broken, broken } }
assert(not DeckCentered:RegisterSettings(spec) and #display.rows == 2, "reject duplicate row atomically")
spec.settings[2] = { id = "other", type = "toggle", category = "custom", label = "Other",
    get = function() return true end, set = broken.set }
spec.version = 2
assert(not DeckCentered:RegisterSettings(spec), "reject incompatible version")
spec.version = 1
assert(DeckCentered:RegisterSettings(spec) and not DeckCentered:RegisterSettings(spec))
move(1)
move(1)
activate()
assert(display.buttons[3].text:find("Error"), "getter failure isolated")
win.deckCenteredStepTab(1)
activate()
assert(win.deckCenteredTabs[3].buttons[1].text:find("Error"), "fallback and setter isolation")
win.deckCenteredStepTab(-1)
move(-1)
move(-1)
activate()
assert(clock:IsShown(), "healthy provider still works")

-- A provider arriving while hidden must not reset selection or duplicate a tab.
win:Hide()
local extra, values = {}, {}
for i = 1, 12 do
    extra[i] = { id = "row" .. i, type = "toggle", category = "display", label = "Option " .. i,
        get = function() return values[i] == true end,
        set = function(value) if i ~= 10 then values[i] = value end end }
end
assert(DeckCentered:RegisterSettings({ version = 1, id = "Long", name = "Long", settings = extra }))
assert(not win:IsShown())
SlashCmdList.DECKCENTERED("")
assert(#win.deckCenteredTabs == 3 and win.deckCenteredSelectedTab == 2 and display.cursor == 1)
for i = 1, 16 do move(1) end
local last = display.buttons[#display.buttons]
assert(last.highlighted and last.text:find("Option 12: Off") and win.deckCenteredFooter.text:find("15/15"))
activate()
assert(values[12] and last.text:find("On$"))
display.page.scripts.OnMouseWheel(display.page, 1)
assert(last.highlighted and last.text:find("Option 11: Off"))
last.scripts.OnClick(last)
assert(values[11] and values[12], "recycled button targets the visible row")
move(-1)
activate()
assert(last.text:find("Option 10: Off"), "re-read when the provider declines the change")
move(1)
win.deckCenteredStepTab(1)
win.deckCenteredStepTab(-1)
assert(display.cursor == 14 and last.highlighted and last.text:find("Option 11: On"))
for i = 1, 16 do move(-1) end
assert(display.cursor == 1 and first.highlighted and win.deckCenteredFooter.text:find("DeckClock"))
print("late settings, scrolling and selection: ok")

-- Simulate reload with the opposite order, preserving only the clock database.
DeckCentered = nil
SlashCmdList.DECKCLOCK()
local reloaded, listener = loadClock()
assert(not reloaded:IsShown(), "saved false survives reload without host")
SlashCmdList.DECKCLOCK()
assert(reloaded:IsShown(), "standalone command")
local late = {}
assert(loadfile("SettingsRegistry.lua"))("DeckCentered", late)
C_Timer = { After = function(_, fn) fn() end }
listener.scripts.OnEvent(listener, "ADDON_LOADED", "DeckCentered")
assert(#late.categories.display == 2 and ns.ReadToggle(late.categories.display[1]))
assert(late.ReadToggle(late.categories.display[2]), "format persists across reload")
print("optional settings, isolation and both load orders: ok")
