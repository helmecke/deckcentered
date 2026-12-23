local frames, named, strings, textures = {}, {}, {}, {}
local bindings, held = {}, {}
local combat, pad, native, settings, device = false, true, false, false, 1
local activeDevice, mapped, connected, cameraName = device, true, true, "Camera"
local x, y = 0, 0
local firstKey, secondKey
local errors, taps, printed = {}, 0, {}
local ns = {}

local function noOp() end
local function Region()
    return setmetatable({
        shown = true, text = "",
        SetShown = function(self, shown) self.shown = shown end,
        Show = function(self) self.shown = true end,
        Hide = function(self) self.shown = false end,
        SetText = function(self, text) self.text = text end,
        SetSize = function(self, width, height) self.width, self.height = width, height end,
        SetTexture = function(self, icon) self.icon = icon end,
        SetAtlas = function(self, atlas) self.atlas = atlas end,
        SetDesaturated = function(self, grey) self.desaturated = grey end,
        SetTextColor = function(self, red) self.red = red end,
    }, { __index = function() return noOp end })
end

function CreateFrame(_, name, parent, template)
    local frame = {
        name = name, parent = parent or false, template = template, shown = true,
        scripts = {}, events = {}, TitleText = Region(),
    }
    function frame:SetSize(width, height) self.width, self.height = width, height end
    function frame:GetWidth() return self.width end
    function frame:GetHeight() return self.height end
    function frame:SetPoint(...) self.point = { ... } end
    function frame:SetScale(scale) self.scale = scale end
    function frame:IsShown() return self.shown end
    function frame:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function frame:GetName() return self.name end
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:UnregisterEvent(event) self.events[event] = nil end
    function frame:SetScript(script, handler) self.scripts[script] = handler end
    function frame:SetAttribute(_, script) self.stateDriver = script end
    function frame:Show() self.shown = true end
    function frame:Hide()
        if not self.shown then return end
        self.shown = false
        if self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function frame:CreateFontString()
        local text = Region()
        strings[#strings + 1] = { frame = self, region = text }
        return text
    end
    function frame:CreateTexture()
        local texture = Region()
        textures[#textures + 1] = { frame = self, region = texture }
        return texture
    end
    frame.CreateMaskTexture = Region
    setmetatable(frame, { __index = function() return noOp end })
    frames[#frames + 1] = frame
    if name then named[name] = frame end
    return frame
end

UIParent = CreateFrame("Frame")
UIParent:SetSize(1280, 800)
local stickXML = assert(io.open("WheelInput.xml", "r")):read("*a")
for attributes in stickXML:gmatch("<Frame%s+([^>]+)/>") do
    local name = assert(attributes:match('name="([^"]+)"'))
    local frame = CreateFrame("Frame", name, UIParent)
    assert(attributes:find('hidden="true"', 1, true))
    frame:Hide()
    function frame:IsGamePadStickEnabled() return self.scripts.OnGamePadStick ~= nil end
    function frame:GetPropagateKeyboardInput()
        return attributes:find('propagateKeyboardInput="true"', 1, true) ~= nil
    end
    _G[name] = frame
end
local stickObserver = assert(DeckCenteredWheelStickObserver)
local cameraCapture = assert(DeckCenteredWheelCameraCapture)
C_Texture = { GetAtlasInfo = function() return {} end }
C_GamePad = {
    IsEnabled = function() return pad end,
    GetAllDeviceIDs = function() return pad and { connected and device or device + 1 } or {} end,
    GetActiveDeviceID = function() return activeDevice end,
    StickIndexToConfigName = function(index) return index == 0 and cameraName or "Movement" end,
    GetDeviceMappedState = function(id)
        assert(id == device)
        -- Put Camera first and hold the other stick out throughout.
        return pad and mapped and { stickCount = 2, sticks = { { x = x, y = y }, { x = -1, y = 0 } } }
    end,
}
local hooks = {}
EventRegistry = {
    RegisterCallback = function(_, event, handler)
        hooks[event] = handler
    end,
}
GAMEPAD_SHOULDER_LEFT, GAMEPAD_SHOULDER_RIGHT, GAMEPAD_FACE_RIGHT = "PADLSHOULDER", "PADRSHOULDER", "PAD2"
function GetLocale() return "enUS" end
function InCombatLockdown() return combat end
function RegisterAttributeDriver(owner, state, rule)
    assert(owner.template == "SecureHandlerStateTemplate" and owner.stateDriver:find("self:ClearBindings()", 1, true))
    assert(state == "state-combat" and rule == "[combat] combat; normal")
end
function IsKeyDown(key) return held[key] end
function GetBindingKey(action)
    assert(action == "DECKCENTERED_CUSTOM_WHEEL")
    return firstKey, secondKey
end
function GetBindingAction(key) return bindings[key] end
function SetOverrideBindingClick(_, priority, key, button, mouse)
    assert(not combat and priority and named[button])
    bindings[key] = "CLICK " .. button .. ":" .. mouse
end
function ClearOverrideBindings()
    assert(not combat, "insecure override cleanup during combat")
    bindings = {}
end
function geterrorhandler()
    return function(err) errors[#errors + 1] = err end
end
function print(message) printed[#printed + 1] = message end
UISpecialFrames = {}
SlashCmdList = {}
local timers = {}
C_Timer = { After = function(delay, callback)
    assert(delay == 0)
    timers[#timers + 1] = callback
end }
local chatBox = {}
local chat = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) chat[#chat + 1] = message end }

local function Load(path, name)
    assert(loadfile(path))(name or "DeckCentered", ns)
end
local function Event(event, ...)
    for _, frame in ipairs(frames) do
        if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
end
local function LoadHost()
    Load("Locales.lua")
    Load("SettingsRegistry.lua")
    Load("InputState.lua")
    ns.RealNativeInputBlocked = ns.NativeInputBlocked
    ns.NativeInputBlocked = function() return combat or native end
    ns.AddSurface("window", function() return settings end)
    ns.AddSurface("gesture", nil, function() taps = taps + 1 end)
    Load("WheelRing.lua")
    Load("BindingOwner.lua")
    Load("Wheel.lua")
    Load("CustomWheel.lua")
end
local function Ring()
    for _, frame in ipairs(frames) do
        if frame.scripts.OnHide == ns.CancelWheel and frame ~= stickObserver then return frame end
    end
    error("Expected wheel frame")
end
local function Aim(nextX, nextY)
    x, y = nextX, nextY
    if ns.WheelIsOpen() then stickObserver.scripts.OnUpdate(stickObserver, 0.02) end
end
local function Recenter()
    Aim(0, 0)
    Aim(0, 0)
end
local function Text(text)
    for _, item in ipairs(strings) do
        if item.frame == Ring() and item.region.shown and item.region.text == text then return true end
    end
    return false
end
local function CheckSlotArt(expectedIcons, expectedHighlight)
    local icons, background, highlight = 0, false, false
    for _, item in ipairs(textures) do
        if item.frame == Ring() then
            local texture = item.region
            assert(texture.atlas ~= "gamepad-radial-menu-disabled")
            if texture.shown then
                if texture.width == 38 and texture.height == 38 then icons = icons + 1 end
                if texture.atlas == "gamepad-radial-menu-wheelbg" then background = true end
                if texture.atlas == "gamepad-radial-menu-selected" then highlight = true end
            end
        end
    end
    assert(background and icons == expectedIcons and highlight == expectedHighlight)
end
local function Click(key)
    local name = assert(bindings[key]):match("^CLICK (.-):")
    named[name].scripts.OnClick(named[name], "LeftButton", true)
end
local xml = assert(io.open("Bindings.xml", "r")):read("*a")
local handler = assert(xml:match("<Binding%s+[^>]*>(.-)</Binding>"))
local Launcher = assert(loadstring("local keystate = ...;\n" .. handler))

local function PressLauncher()
    Launcher("down")
    Launcher("up")
end
local function Released()
    assert(not ns.WheelIsOpen() and not Ring():IsShown() and next(bindings) == nil)
    assert(not stickObserver:IsShown() and not cameraCapture:IsShown())
end

Load("examples/DeckWheelExample/DeckWheelExample.lua", "DeckWheelExample")
SlashCmdList.DECKWHEELEXAMPLE("", chatBox)
assert(printed[#printed]:find("11"))
SlashCmdList.DECKWHEELEXAMPLE("2", chatBox)
assert(printed[#printed] == "Deck Wheel Example: Choice 2")
assert(#timers == 0, "standalone commands run immediately")
Load("examples/DeckStatus/DeckStatus.lua", "DeckStatus")
Event("ADDON_LOADED", "DeckStatus")
SlashCmdList.DECKSTATUS()
assert(named.DeckStatusExampleWindow:IsShown())
SlashCmdList.DECKSTATUS()
assert(not named.DeckStatusExampleWindow:IsShown())

LoadHost()
assert(next(bindings) == nil)
assert(xml:find('name="DECKCENTERED_CUSTOM_WHEEL"', 1, true))
assert(xml:find('runOnUp="true"', 1, true) and not xml:find('default', 1, true))
assert(not xml:find("SetBinding", 1, true))
assert(not DeckCentered:RegisterWindow({ version = 1, id = "bad id", title = "Invalid", icon = 1, open = noOp }))
assert(not DeckCentered:RegisterWindow({ version = 1, id = "bad", title = "Invalid", open = noOp }))

local originalPropagation = stickObserver.GetPropagateKeyboardInput
stickObserver.GetPropagateKeyboardInput = function() return false end
assert(not DeckCentered:OpenWheel({ version = 1, title = "No capture",
    groups = { { title = "Empty", entries = {} } } }))
Released()
stickObserver.GetPropagateKeyboardInput = originalPropagation

Launcher("down")
assert(ns.WheelIsOpen() and Text("No addon windows are registered"))
assert(not bindings[GAMEPAD_SHOULDER_LEFT] and not bindings[GAMEPAD_SHOULDER_RIGHT])
Launcher("down")
Launcher("up")
Aim(0, 1)
Aim(0, 0)
assert(ns.WheelIsOpen())
Launcher("down")
Released()
Launcher("down")
Launcher("up")
Released()

-- A native action-bar press runs the macro once. /click sends a synthetic
-- up click even though the action executes on physical down.
local crossbar = assert(named.DeckCenteredCustomWheelLauncher)
assert(rawget(crossbar, "template") == nil)
local function CrossbarSlot(down)
    if down then crossbar.scripts.OnClick(crossbar, "Macro", false) end
end
crossbar.scripts.OnClick(crossbar, "LeftButton", false)
Released()
CrossbarSlot(true)
assert(ns.WheelIsOpen() and Text("No addon windows are registered"))
CrossbarSlot(false)
crossbar.scripts.OnClick(crossbar, "Macro", true)
assert(ns.WheelIsOpen())
CrossbarSlot(true)
CrossbarSlot(false)
Released()

-- Either opener can cancel the other without latching its next press.
firstKey, held.F8 = "F8", true
PressLauncher()
assert(ns.WheelIsOpen())
CrossbarSlot(true)
Released()
CrossbarSlot(true)
assert(ns.WheelIsOpen())
PressLauncher()
Released()
firstKey, held.F8 = nil, nil

combat = true
CrossbarSlot(true)
combat = false
CrossbarSlot(false)
Released()
native = true
CrossbarSlot(true)
native = false
CrossbarSlot(false)
Released()
assert(#chat == 0, "combat and another UI's input stay quiet")
pad = false
CrossbarSlot(true)
CrossbarSlot(false)
Released()
assert(#chat == 1 and chat[1] == ns.labels.wheelNoController, "one message without a controller")
combat = true
PressLauncher()
combat, native = false, true
PressLauncher()
native = false
assert(#chat == 1, "quiet refusals take precedence over a missing controller")
local opened, reason, extra = DeckCentered:OpenWheel({ version = 1, title = "Test",
    groups = { { title = "Empty", entries = {} } } })
assert(opened == false and reason == "No controller available" and extra == nil and #chat == 1,
    "other addons' wheels keep their return values and print nothing")
pad = true
cameraName = "Other"
PressLauncher()
cameraName = "Camera"
Released()
assert(#chat == 2 and chat[2] == ns.labels.wheelNoController, "a pad without a right stick is reported")

-- Custom opens through the public method, which keeps one success result.
local openWheel, results = DeckCentered.OpenWheel, {}
local function Record(...)
    results[#results + 1] = { n = select("#", ...) }
    return ...
end
DeckCentered.OpenWheel = function(...) return Record(openWheel(...)) end
PressLauncher()
assert(#results == 1 and results[1].n == 1 and ns.WheelIsOpen() and #chat == 2,
    "Custom uses the public method; success returns only true")
PressLauncher()
Released()
pad = false
PressLauncher()
pad = true
assert(#results == 2 and results[2].n == 2 and #chat == 3, "refusal returns false and a reason")
DeckCentered.OpenWheel = function() return false, "Replaced" end
PressLauncher()
assert(#chat == 3, "an earlier missing controller does not leak into a later refusal")
DeckCentered.OpenWheel = openWheel

native = true
SlashCmdList.DECKWHEELEXAMPLE("2", chatBox)
assert(printed[#printed] == "Deck Wheel Example: Choice 2" and #timers == 0)
SlashCmdList.DECKWHEELEXAMPLE("", chatBox)
assert(#timers == 1 and not ns.WheelIsOpen())
table.remove(timers, 1)()
assert(not ns.WheelIsOpen() and #timers == 0 and printed[#printed - 1]:find("another UI"))

SlashCmdList.DECKWHEELEXAMPLE("", chatBox)
assert(#timers == 1 and not ns.WheelIsOpen())
native = false
table.remove(timers, 1)()
assert(#timers == 0)
assert(ns.WheelIsOpen() and Text("Numbered choices  1/2") and Text("Choice 8") and not Text("Choice 9"))
CheckSlotArt(8, false)
local ring = Ring()
local anchor = ring.parent
local function Placed(x, y, scale)
    assert(ring.point[1] == "CENTER" and ring.point[2] == anchor and ring.point[3] == "CENTER")
    assert(anchor.parent == UIParent and anchor.point[1] == "CENTER"
        and anchor.point[2] == UIParent and anchor.point[3] == "CENTER" and rawget(anchor, "scale") == nil)
    assert(math.abs(anchor.point[4] - x) < 0.001 and math.abs(anchor.point[5] - y) < 0.001)
    assert(math.abs(ring.scale - scale) < 0.001)
end
Placed(312, 10, 1)
UIParent:SetSize(1228.8, 768)
Event("UI_SCALE_CHANGED")
Placed(312, 10, 1)
UIParent:SetSize(1280, 600)
Event("DISPLAY_SIZE_CHANGED")
Placed(312, 14.286, 600 / 735)
UIParent:SetSize(900, 600)
Event("DISPLAY_SIZE_CHANGED")
Placed(209.184, 14.286, 600 / 735)
UIParent:SetSize(450, 720)
Event("DISPLAY_SIZE_CHANGED")
Placed(0, 10, 450 / 590)
UIParent:SetSize(1280, 800)
Event("DISPLAY_SIZE_CHANGED")
Placed(312, 10, 1)
assert(not Ring().scripts.OnMouseDown and not Ring().scripts.OnKeyDown)
Click(GAMEPAD_SHOULDER_RIGHT)
assert(Text("Numbered choices  2/2") and Text("Choice 9") and Text("Choice 10") and not Text("Choice 8"))
CheckSlotArt(2, false)
Click(GAMEPAD_SHOULDER_RIGHT)
assert(Text("Greeting") and Text("Hello!") and not Text("Choice 9") and not Text("Choice 10"))
CheckSlotArt(1, false)
Aim(0, 1)
Recenter()
Released()
assert(printed[#printed] == "Deck Wheel Example: Hello!")
PressLauncher()
assert(Text("No addon windows are registered"))
CheckSlotArt(0, false)
Placed(312, 10, 1)
Click(GAMEPAD_FACE_RIGHT)

local function StickEvent(stick, x, y)
    local receiver = cameraCapture:IsShown() and cameraCapture or stickObserver
    return receiver.scripts.OnGamePadStick(receiver, stick, x or 1, y or 0)
end

-- Only Camera paired with a right-stick sample is caught. Walking and
-- unmatched camera events continue through the observer.
PressLauncher()
assert(stickObserver:IsShown() and not Ring().scripts.OnGamePadStick)
assert(StickEvent("Left") and StickEvent("Movement"))
assert(StickEvent("Right") and cameraCapture:IsShown())
assert(not StickEvent("Camera") and not cameraCapture:IsShown())
assert(StickEvent("Left") and StickEvent("Right") and not cameraCapture:IsShown())
assert(StickEvent("Movement") and cameraCapture:IsShown())
assert(not StickEvent("Camera") and not cameraCapture:IsShown())
assert(StickEvent("Left") and StickEvent("Right") and StickEvent("Camera"))
assert(StickEvent("Movement") and not cameraCapture:IsShown())
assert(StickEvent("Right", 0, 0) and StickEvent("Camera"))
assert(StickEvent("Right") and cameraCapture:IsShown())
stickObserver.scripts.OnUpdate(stickObserver, 0.02)
assert(not cameraCapture:IsShown() and StickEvent("Camera"))
assert(ns.WheelIsOpen())
assert(StickEvent("Right") and cameraCapture:IsShown())
assert(StickEvent("Movement")) -- Unexpected event: release both frames.
Released()

-- Register in reverse order, one before the host and one after it.
Event("ADDON_LOADED", "DeckCentered")
Load("examples/DeckNotes/DeckNotes.lua", "DeckNotes")
Event("ADDON_LOADED", "DeckNotes")
assert(not DeckCentered:RegisterWindow({
    version = 1, id = "DeckNotes", title = "Replaced", icon = 1, open = error,
}))
PressLauncher()
assert(Text("Deck Notes") and Text("Deck Status") and not Text("Replaced"))
Aim(0, 1)
Recenter()
Released()
assert(named.DeckNotesExampleWindow:IsShown() and not named.DeckStatusExampleWindow:IsShown())
SlashCmdList.DECKNOTES()
CrossbarSlot(true)
Aim(0.7, 0.7)
CrossbarSlot(false)
assert(ns.WheelIsOpen() and not named.DeckStatusExampleWindow:IsShown())
Recenter()
Released()
assert(not named.DeckNotesExampleWindow:IsShown() and named.DeckStatusExampleWindow:IsShown())
SlashCmdList.DECKSTATUS()

local hits = 0
local entry = { title = "First", icon = "atlas", activate = function() Released(); hits = hits + 1 end }
local entries = { entry }
local data = {
    version = 1, title = "Test",
    groups = { { title = "First group", entries = entries }, { title = "Empty", entries = {} } },
}
-- A disconnect can publish neutral while the opening device still looks valid.
assert(DeckCentered:OpenWheel(data))
Aim(0, 1)
Aim(0, 0)
assert(hits == 0 and ns.WheelIsOpen(), "first neutral sample must remain pending")
Event("GAME_PAD_DISCONNECTED")
Released()
Aim(0, 0)
assert(hits == 0)

-- A late event may not have arrived even by the confirming sample. A stale
-- mapped read and a second connected controller must not authorize the callback.
assert(DeckCentered:OpenWheel(data))
Aim(0, 1)
Aim(0, 0)
connected = false
Aim(0, 0)
Released()
Event("GAME_PAD_DISCONNECTED")
connected = true
assert(hits == 0)

assert(DeckCentered:OpenWheel(data))
Aim(0, 1)
Aim(0, 0)
cameraName = "Other"
Aim(0, 0)
Released()
cameraName = "Camera"
assert(hits == 0)

assert(DeckCentered:OpenWheel(data))
entry.title = "Caller changed the original"
entry.activate = error
assert(not DeckCentered:OpenWheel({ version = 1, title = "Bad", groups = {
    { title = "Group", entries = { { title = "Bad", icon = 4 } } },
} }))
assert(not DeckCentered:OpenWheel({ version = 1, title = "Sparse", groups = { [2] = data.groups[1] } }))
assert(Text("First") and not Text("Caller changed the original"))
Aim(1, 0)
Aim(0, 0)
assert(hits == 0 and ns.WheelIsOpen(), "aim into an empty slot")
CheckSlotArt(1, false)
Aim(0, 1)
CheckSlotArt(1, true)
Click(GAMEPAD_SHOULDER_RIGHT)
assert(Text("Empty") and Text("No entries") and not Text("First"))
CheckSlotArt(0, false)
Click(GAMEPAD_SHOULDER_LEFT)
assert(Text("First") and not Text("No entries"))
CheckSlotArt(1, false)
Aim(0, 1)
Aim(0, 0)
assert(hits == 0 and ns.WheelIsOpen(), "paging while deflected must require a fresh aim")
Aim(0, 1)
Aim(0, 0)
assert(hits == 0 and ns.WheelIsOpen())
Aim(0, 0)
assert(hits == 1)
Aim(0, 0)
assert(hits == 1)

Aim(0, 1)
assert(DeckCentered:OpenWheel(data))
Aim(0, 1)
Aim(0, 0)
assert(hits == 1 and ns.WheelIsOpen(), "opening deflected must require a fresh aim")
ns.CancelWheel()

entry.activate = function() error("Example callback failure") end
assert(DeckCentered:OpenWheel(data))
Aim(0, 1)
Recenter()
Released()
assert(#errors == 1 and errors[1]:find("Example callback failure"))
assert(DeckCentered:OpenWheel(data))
ns.CancelWheel()

-- The binding retains launcher priority even when assigned to a wheel button.
firstKey = GAMEPAD_SHOULDER_RIGHT
assert(DeckCentered:OpenWheel(data))
assert(not bindings[firstKey] and bindings[GAMEPAD_SHOULDER_LEFT])
Launcher("down")
Launcher("up")
assert(ns.WheelIsOpen() and Text("Deck Notes"), "another wheel is replaced by Custom")
Launcher("down")
Launcher("up")
Released()
firstKey = nil
held[GAMEPAD_SHOULDER_RIGHT] = true
assert(DeckCentered:OpenWheel(data))
assert(not bindings[GAMEPAD_SHOULDER_RIGHT])
held[GAMEPAD_SHOULDER_RIGHT] = nil
Aim(0, 0)
assert(bindings[GAMEPAD_SHOULDER_RIGHT])
ns.CancelWheel()

-- A controller disconnect can eat the binding's key-up event.
firstKey, held.PAD4 = "PAD4", true
Launcher("down")
assert(ns.WheelIsOpen())
pad, held.PAD4 = false, nil
Event("GAME_PAD_DISCONNECTED")
Released()
for _, frame in ipairs(frames) do
    if frame:IsVisible() and frame.scripts.OnUpdate then frame.scripts.OnUpdate(frame, 0.06) end
end
pad, held.PAD4 = true, true
Launcher("down")
assert(ns.WheelIsOpen())
Launcher("up")
firstKey, held.PAD4 = nil, nil
ns.CancelWheel()

-- Combat state-driver behavior is simulated; the client still has to prove it.
entry.activate = function() error("Interrupted action replayed") end
assert(DeckCentered:OpenWheel(data))
Aim(0, 1)
assert(StickEvent("Right") and cameraCapture:IsShown())
combat, bindings = true, {}
Event("PLAYER_REGEN_DISABLED")
Released()
assert(not DeckCentered:OpenWheel(data))
PressLauncher()
combat = false
Event("PLAYER_REGEN_ENABLED")
Aim(0, 0)
Released()

local function Interrupt(interrupt)
    assert(DeckCentered:OpenWheel(data))
    Aim(0, 1)
    assert(StickEvent("Right") and cameraCapture:IsShown())
    interrupt()
    Released()
    Aim(0, 0)
    assert(#errors == 1)
end

-- Mouse activity and interface-style changes do not disconnect the opening pad.
local interruptedAction = entry.activate
local mixedInputHits = 0
entry.activate = function() mixedInputHits = mixedInputHits + 1 end
assert(DeckCentered:OpenWheel(data))
activeDevice = 0
Event("GAME_PAD_ACTIVE_CHANGED", false)
Event("CVAR_UPDATE", "InputDeviceInterfaceStyle", "0")
Aim(0, 0)
assert(ns.WheelIsOpen() and mixedInputHits == 0)
Aim(0, 1)
assert(ns.WheelIsOpen())
Recenter()
Released()
assert(mixedInputHits == 1)
activeDevice = device
entry.activate = interruptedAction

Interrupt(function()
    native = true
    hooks["Gamepad.RefreshFrameFocus"]()
    assert(not DeckCentered:OpenWheel(data))
    native = false
end)
Interrupt(function()
    native = true
    assert(StickEvent("Camera"))
    native = false
end)
Interrupt(function()
    settings = true
    Aim(0, 0)
    assert(not DeckCentered:OpenWheel(data))
    settings = false
end)
Interrupt(function()
    pad = false
    Event("GAME_PAD_DISCONNECTED")
    assert(not DeckCentered:OpenWheel(data))
    pad = true
end)
Interrupt(function()
    mapped = false
    Aim(0, 0)
    mapped = true
end)
Interrupt(function() Event("PLAYER_LOGOUT") end)
Interrupt(function() Ring():Hide() end)
Interrupt(function() Click(GAMEPAD_FACE_RIGHT) end)
assert(DeckCentered:OpenWheel(data))
Aim(0, 1)
PressLauncher()
assert(ns.WheelIsOpen() and Text("Deck Notes"))
Recenter()
assert(ns.WheelIsOpen() and #errors == 1, "no pick from the replaced wheel")
PressLauncher()
Released()

-- Cancel during the confirmation window, including interruptions without
-- another stick event and a replacement session using the same controller.
entry.activate = function() hits = hits + 1 end
for _, interrupt in ipairs({
    function() Event("PLAYER_LOGOUT") end,
    function() Click(GAMEPAD_FACE_RIGHT) end,
    function()
        combat, bindings = true, {}
        Event("PLAYER_REGEN_DISABLED")
        combat = false
    end,
    function()
        native = true
        Aim(0, 0)
        native = false
    end,
}) do
    assert(DeckCentered:OpenWheel(data))
    Aim(0, 1)
    Aim(0, 0)
    interrupt()
    Released()
    assert(DeckCentered:OpenWheel(data))
    Recenter()
    assert(ns.WheelIsOpen() and hits == 1)
    ns.CancelWheel()
end

assert(DeckCentered:OpenWheel(data))
Aim(0, 1)
Aim(0, 0)
Click(GAMEPAD_SHOULDER_RIGHT)
Click(GAMEPAD_SHOULDER_LEFT)
Recenter()
assert(ns.WheelIsOpen() and hits == 1)
ns.CancelWheel()
assert(taps > 0 and hits == 1)

-- A disabled entry keeps its slot, greyed out, and can never be picked.
local function GreySlots()
    local icons, labels = 0, 0
    for _, item in ipairs(textures) do
        if item.frame == Ring() and item.region.shown and rawget(item.region, "desaturated") then icons = icons + 1 end
    end
    for _, item in ipairs(strings) do
        if item.frame == Ring() and item.region.shown and rawget(item.region, "red") == 0.5 then labels = labels + 1 end
    end
    return icons, labels
end
local used = 0
local function Use() used = used + 1 end
assert(not DeckCentered:OpenWheel({ version = 1, title = "Bad", groups = { { title = "Group",
    entries = { { title = "Bad", icon = 1, activate = Use, disabled = "yes" } } } } }))
assert(DeckCentered:OpenWheel({ version = 1, title = "Disabled", groups = {
    { title = "First page", entries = {
        { title = "Off", icon = 1, activate = Use, disabled = true },
        { title = "On", icon = 1, activate = Use },
    } },
    { title = "Second page", entries = { { title = "Reused", icon = 1, activate = Use } } },
} }))
CheckSlotArt(2, false)
assert(GreySlots() == 1 and select(2, GreySlots()) == 1)
Aim(0, 1)
CheckSlotArt(2, false)
assert(select(2, GreySlots()) == 1)
Recenter()
Recenter()
assert(ns.WheelIsOpen() and used == 0, "a disabled entry neither activates nor closes the wheel")
Click(GAMEPAD_SHOULDER_RIGHT)
assert(Text("Reused") and GreySlots() == 0 and select(2, GreySlots()) == 0, "a reused slot is enabled again")
Click(GAMEPAD_SHOULDER_LEFT)
assert(Text("Off") and GreySlots() == 1)
Aim(0, 1)
Aim(0.7, 0.7)
Aim(0, 1)
Recenter()
assert(ns.WheelIsOpen() and used == 0, "moving back onto a disabled entry drops the pick")
ns.CancelWheel()

assert(not DeckCentered:RegisterWindow({ version = 1, id = "Off", title = "A off", icon = 1,
    open = Use, disabled = 1 }))
assert(DeckCentered:RegisterWindow({ version = 1, id = "Off", title = "A off", icon = 1,
    open = Use, disabled = true }))
PressLauncher()
assert(Text("A off") and Text("Deck Notes") and GreySlots() == 1)
Aim(0, 1)
Recenter()
assert(ns.WheelIsOpen() and used == 0)
PressLauncher()
Released()

-- Ordinary wheels refuse combat through the real input check, not only the stub.
local stubbed = ns.NativeInputBlocked
ns.NativeInputBlocked, combat = ns.RealNativeInputBlocked, true
assert(not DeckCentered:OpenWheel(data))
assert(ns.WheelBlocked() and not ns.WheelInputTaken(), "combat alone leaves input with gameplay")
ns.NativeInputBlocked, combat = stubbed, false
Released()

-- Only registered wheels take secure actions.
for _, action in ipairs({ { spell = 1 }, { item = 1 }, { macro = "/sit" }, { unit = "player" },
    { activate = noOp, spell = 1 } }) do
    action.title, action.icon = "Secure", 1
    assert(not DeckCentered:OpenWheel({ version = 1, title = "Test",
        groups = { { title = "Group", entries = { action } } } }))
end
Released()

DeckCentered = nil
SlashCmdList.DECKNOTES()
SlashCmdList.DECKSTATUS()
assert(named.DeckNotesExampleWindow:IsShown() and named.DeckStatusExampleWindow:IsShown())
io.write("controller wheel: passed\n")
