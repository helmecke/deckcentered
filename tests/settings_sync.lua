-- Run from the repository root with Lua 5.1.
local frames, checks, messages = {}, {}, {}
local failFooter, failShow = false, false
local errors = {}
function geterrorhandler()
    return function(err) errors[#errors + 1] = err end
end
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
function Frame:SetSize(w, h) self.width, self.height = w, h end
function Frame:SetAllPoints() end
function Frame:SetScale(scale) self.scale = scale end
function Frame:GetSize() return self.width, self.height end
function Frame:GetEffectiveScale() return 1 end
function Frame:SetPoint(...) self.point = { ... } end
function Frame:ClearAllPoints() self.point = nil end
function Frame:SetUserPlaced() end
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
local footer
function Frame:CreateFontString(_, _, template)
    if failFooter and template == "GameFontNormalSmall" then
        failFooter = false
        error("injected partial creation failure")
    end
    local text = setmetatable({ scripts = {}, children = {}, shown = true, showEvents = 0, scriptAssignments = {} }, Frame)
    if template == "GameFontNormalSmall" then footer = text end
    return text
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
    local f = newFrame(name, parent or UIParent)
    f.kind, f.template = kind, template
    if template == "LargeSideTabButtonTemplate" then
        f.Icon = { SetTexture = function() end }
    end
    if kind == "CheckButton" then checks[#checks + 1] = f end
    frames[#frames + 1] = f
    return f
end

UIParent = newFrame()
UIParent:SetSize(1280, 800)
function issecretvalue() return false end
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
local view, focused
local function move(direction) view.move(direction) end
local function activate() view.activate() end
function GetLocale() return "enUS" end
DeckCenteredDB = { unrelated = "preserved" }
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
    AttachSettingsInput = function(_, window)
        view = window
        return { Update = function() end, Focused = function() return focused end }
    end,
}
assert(loadfile("DeckCentered/Locales.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/ScreenPlacement.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/SettingsRegistry.lua"))("DeckCentered", ns)
assert(DeckCentered.ScreenPlacement == ns.ScreenPlacement, "our modules place with the core's helper")
assert(loadfile("DeckCentered/InputState.lua"))("DeckCentered", ns)
ns.GamepadModeEnabled = function() return true end
ns.NativeInputBlocked = function() return SettingsPanel:IsShown() end
ns.settingsBlockers = { "SettingsPanel" }
assert(loadfile("DeckCentered/MenuDoubleTap.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/Wheel.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/NativeWheelSettings.lua"))("DeckCentered", ns)
ns.features[2].start = function() end
assert(loadfile("DeckCentered/SettingsWindow.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/DeckCentered.lua"))("DeckCentered", ns)
local loader = frames[1]
loader.scripts.OnEvent(loader, "ADDON_LOADED", "DeckCentered")
-- The tabs of the window's visible content, in order, with their pages and rows.
local function Tabs()
    local list = {}
    for _, part in ipairs(DeckCenteredWindow.children) do
        if part:IsShown() then
            local pages = {}
            for _, child in ipairs(part.children) do
                if child.template == "LargeSideTabButtonTemplate" then
                    list[#list + 1] = { button = child, page = pages[#list + 1] }
                else
                    pages[#pages + 1] = child
                    child.buttons = child.children
                end
            end
        end
    end
    for _, entry in ipairs(list) do entry.buttons = entry.page.buttons end
    return list
end
local function Selected()
    for index, entry in ipairs(Tabs()) do
        if entry.page:IsShown() then return index end
    end
end
local function VisibleRows()
    local count = 0
    for _, button in ipairs(Tabs()[Selected()].buttons) do
        if button:IsShown() then count = count + 1 end
    end
    return count
end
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
assert(#checks == 0, "native settings has no checkboxes")
assert(DeckCenteredDB.unrelated == "preserved", "saved variables remain intact")
assert(DeckCenteredDB.menuDoubleTap == true)
assert(DeckCenteredDB.nativeWheelSettings == true)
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
    assert(DeckCenteredWindow:IsShown() and Selected() == 1)
    print("cold gesture: ok")
    return
end

-- A partial window creation failure must leave Settings open.
failFooter = true
launcher.scripts.OnClick(launcher)
assert(SettingsPanel:IsShown() and #messages == 1, "partial failure keeps Settings open")
assert(not DeckCenteredWindow:IsShown(), "partial window hidden")

SettingsPanel:Hide()
gesture()
assert(DeckCenteredWindow:IsShown(), "first successful open by gesture before /dc")
assert(#Tabs() == 1 and Selected() == 1, "retry leaves the failed attempt's parts hidden")
DeckCenteredWindow:Hide()
SettingsPanel:Show()
launcher.scripts.OnClick(launcher)
assert(not SettingsPanel:IsShown() and DeckCenteredWindow:IsShown(), "successful launcher closes Settings")
local toggle = Tabs()[1].buttons[1]
assert(toggle.text == "Double-tap Menu to open settings: On")
toggle.scripts.OnClick(toggle)
assert(DeckCenteredDB.menuDoubleTap == false and toggle.text:find("Off$"))
local wheelToggle = Tabs()[1].buttons[2]
assert(wheelToggle.text:find("On$"))
wheelToggle.scripts.OnClick(wheelToggle)
assert(DeckCenteredDB.nativeWheelSettings == false and wheelToggle.text:find("Off$"))
loader.scripts.OnEvent(loader, "ADDON_LOADED", "DeckCentered")
assert(DeckCenteredDB.menuDoubleTap == false and DeckCenteredDB.unrelated == "preserved")
assert(DeckCenteredDB.nativeWheelSettings == false)

DeckCenteredWindow:SetPoint("TOPLEFT")
SlashCmdList.DECKCENTERED("")
assert(DeckCenteredWindow.point[1] == "TOPLEFT", "opening an already open window keeps the drag")
DeckCenteredWindow:Hide()
SlashCmdList.DECKCENTERED("")
assert(DeckCenteredWindow:IsShown() and DeckCenteredWindow.point[1] == "CENTER", "/dc reopens centered")
move(-1)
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
assert(#checks == 0, "retry does not add checkboxes")
print("settings entry points and lifecycle: ok")

local win = DeckCenteredWindow
assert(#Tabs() == 1, "no empty extension tabs")
function GetGameTime() return 23, 42 end
local function loadClock()
    local clock = #frames + 1
    local clockNS = {}
    assert(loadfile("examples/DeckClock/ScreenPlacement.lua"))("DeckClock", clockNS)
    assert(loadfile("examples/DeckClock/DeckClock.lua"))("DeckClock", clockNS)
    local listener = frames[#frames]
    listener.scripts.OnEvent(listener, "ADDON_LOADED", "DeckClock")
    return frames[clock], listener
end
local clock = loadClock()
assert(clock:IsShown() and #Tabs() == 2, "late clock creates the Display tab")
assert(clock.width == 110 and clock.height == 24 and clock.point[1] == "TOP" and clock.point[5] == -8)
focused = true
view.step(1)
assert(footer.text:find("DeckClock"), "source shown")
local display = Tabs()[2]
local first, second = display.buttons[1], display.buttons[2]
assert(first.highlighted and not second.highlighted)
move(1)
assert(not first.highlighted and second.highlighted and footer.text:find("2/6"))
gesture()
assert(win:IsShown() and Selected() == 2 and display.buttons[2].highlighted)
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

move(1)
move(1)
activate()
assert(clock.point[1] == "TOPRIGHT" and clock.point[4] == 0 and clock.point[5] == -8)
move(1)
activate()
assert(clock.point[4] == -8 and DeckClockDB.placement.x == 8)
move(1)
activate()
assert(clock.point[5] == -16)
move(1)
activate()
assert(DeckClockDB.placement == nil and clock.point[1] == "TOP", "reset clears the saved override")
for i = 1, 5 do move(-1) end

local broken = { id = "broken", type = "toggle", category = "display", label = "Broken",
    get = function() error("getter") end, set = function() error("setter") end }
local spec = { version = 1, id = "Other", name = "Other", settings = { broken, broken } }
assert(not DeckCentered:RegisterSettings(spec) and #ns.categories.display == 6, "reject duplicate row atomically")
spec.settings[2] = { id = "other", type = "toggle", category = "custom", label = "Other",
    get = function() return true end, set = broken.set }
spec.version = 2
assert(not DeckCentered:RegisterSettings(spec), "reject incompatible version")
spec.version = 1
assert(DeckCentered:RegisterSettings(spec) and not DeckCentered:RegisterSettings(spec))
for i = 1, 6 do move(1) end
activate()
assert(display.buttons[5].text:find("Error"), "getter failure isolated")
assert(#errors == 1 and errors[1]:find("getter", 1, true), "refreshes report a broken getter once")
view.step(1)
activate()
assert(Tabs()[3].buttons[1].text:find("Error"), "fallback and setter isolation")
assert(#errors == 2 and errors[2]:find("setter", 1, true))
view.step(-1)
for i = 1, 6 do move(-1) end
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
assert(#Tabs() == 3 and Selected() == 2 and footer.text:find("(1/", 1, true))
for i = 1, 20 do move(1) end
local last = display.buttons[#display.buttons]
assert(last.highlighted and last.text:find("Option 12: Off") and footer.text:find("19/19"))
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
view.step(1)
view.step(-1)
assert(footer.text:find("(18/19)", 1, true) and last.highlighted and last.text:find("Option 11: On"))
for i = 1, 20 do move(-1) end
assert(footer.text:find("(1/19)", 1, true) and first.highlighted and footer.text:find("DeckClock"))
print("late settings, scrolling and selection: ok")

win:Hide()
UIParent:SetSize(500, 205)
SlashCmdList.DECKCENTERED("")
assert(VisibleRows() == 2 and display.buttons[1].width == win.width - 48)
assert(not display.buttons[3]:IsShown() and display.buttons[3].index == nil)
assert(display.buttons[2].width <= win.width - 48 and 62 + 30 + 36 + 32 <= win.height - 42,
    "fitted rows stay inside the page above the footer")
for i = 1, 25 do move(1) end
assert(display.buttons[2].text:find("Option 12: On"))
activate()
assert(not values[12], "last row remains reachable with controller")
for i = 1, 25 do display.page.scripts.OnMouseWheel(display.page, 1) end
for i = 1, 25 do display.buttons[2].scripts.OnMouseWheel(display.buttons[2], -1) end
display.buttons[2].scripts.OnClick(display.buttons[2])
assert(values[12], "last row remains reachable with mouse wheel and click")
local function ClickExtensions()
    local tabs = Tabs()
    local bottom = 0
    for i, entry in ipairs(tabs) do
        local tab = entry.button
        local scale = tab.scale
        assert(tab.point[2] == (i == 1 and win or tabs[i - 1].button))
        bottom = bottom - tab.point[5] * scale + tab.height * scale
        assert(bottom <= win.height, "tab hit target must fit inside the viewport")
    end
    local button = tabs[3].button
    local click = button.scripts.OnMouseDown or button.scripts.OnClick
    click(button)
    assert(Selected() == 3, "Extensions tab remains mouse-accessible")
end
ClickExtensions()
for _, height in ipairs({ 160, 120 }) do
    win:Hide()
    UIParent:SetSize(500, height)
    SlashCmdList.DECKCENTERED("")
    ClickExtensions()
    view.step(-1)
    assert(Selected() == 2, "controller can change category at compact height")
    local before = values[12]
    activate()
    if height == 120 then
        assert(VisibleRows() == 0 and not display.buttons[1]:IsShown())
        display.buttons[1].scripts.OnClick(display.buttons[1])
        assert(values[12] == before, "controller cannot activate a hidden setting")
    else
        assert(VisibleRows() == 1 and display.buttons[1]:IsShown())
        assert(values[12] ~= before, "controller can activate the only visible row")
        display.buttons[1].scripts.OnClick(display.buttons[1])
        assert(values[12] == before, "mouse can activate the only visible row")
    end
end
win:Hide()
UIParent:SetSize(1280, 800)
SlashCmdList.DECKCENTERED("")
assert(VisibleRows() == 5, "opening on a larger screen restores the viewport")
print("narrow and short settings viewport: ok")

-- Simulate reload with the opposite order, preserving only the clock database.
DeckCentered = nil
SlashCmdList.DECKCLOCK()
DeckClockDB.placement = { anchor = "BOTTOMLEFT", x = 24, y = 48 }
local reloaded, listener = loadClock()
assert(not reloaded:IsShown(), "saved false survives reload without host")
assert(reloaded.point[1] == "BOTTOMLEFT" and reloaded.point[4] == 24 and reloaded.point[5] == 48,
    "placement persists and applies without host")
for _, event in ipairs({ "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED" }) do
    listener.scripts.OnEvent(listener, event)
    assert(timer and reloaded.point[4] == 24, "defer geometry until after the event")
    UIParent:SetSize(120, 800)
    timer()
    timer = nil
    assert(reloaded.point[4] == 10 and DeckClockDB.placement.x == 24)
    UIParent:SetSize(1280, 800)
    listener.scripts.OnEvent(listener, event)
    timer()
    timer = nil
    assert(reloaded.point[4] == 24, "reread geometry without changing the saved inset")
end
SlashCmdList.DECKCLOCK()
assert(reloaded:IsShown(), "standalone command")
local late = { labels = ns.labels, ScreenPlacement = ns.ScreenPlacement }
assert(loadfile("DeckCentered/SettingsRegistry.lua"))("DeckCentered", late)
C_Timer = { After = function(_, fn) fn() end }
listener.scripts.OnEvent(listener, "ADDON_LOADED", "DeckCentered")
assert(#late.categories.display == 6 and ns.ReadToggle(late.categories.display[1]))
assert(late.ReadToggle(late.categories.display[2]), "format persists across reload")
print("optional settings, isolation and both load orders: ok")

-- A toggle-only v1 host like c69a217 rejects the whole list on any new type.
local oldRows
local oldRegistry = function(_, spec)
    if spec.version ~= 1 then return false end
    for _, setting in ipairs(spec.settings) do
        if setting.type ~= "toggle" then return false end
    end
    oldRows = spec.settings
    return true
end
DeckCentered = { RegisterSettings = oldRegistry }
if arg[1] then
    local oldNS = {}
    assert(loadfile(arg[1]))("DeckCentered", oldNS)
    oldRows = oldNS.categories.display
end
local oldHostClock = loadClock()
assert(oldRows and #oldRows == 2)
oldRows[1].set(false)
oldRows[2].set(false)
assert(not oldHostClock:IsShown() and not oldRows[1].get() and not oldRows[2].get())
assert(oldHostClock.point[1] == "BOTTOMLEFT" and DeckClockDB.placement.x == 24)
print("new clock registers both working toggles with a legacy v1 host: ok")
