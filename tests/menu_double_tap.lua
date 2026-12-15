local ns = {}
assert(loadfile("MenuDoubleTap.lua"))("DeckCentered", ns)
local press = ns.NewMenuPair()
assert(not press(false, 0))
assert(not press(true, 1))
assert(not press(true, 1.1), "held repeat")
assert(not press(false, 1.2))
assert(press(true, 1.350), "inclusive deadline")
assert(not press(true, 1.36))
assert(not press(false, 1.37))
assert(not press(true, 1.38), "consumed second press cannot start a pair")
assert(not press(false, 1.4))
assert(not press(true, 1.731), "late second press")
print("Menu press timing: ok")

assert(loadfile("SettingsInput.lua"))("DeckCentered", ns)
local callbacks, timers, observer = {}, {}
local now, down, shown, combat, visible, opened = 0, false, false, false, false, 0
local native = { isUIFocused = false }
GamepadMode = { FrameControlsManager = native }
GamepadRadial = { IsShown = function() return shown end }
DeckCenteredDB = { menuDoubleTap = true }
Enum = { BindingContext = { GamepadModeInGameCore = 9 }, InputDeviceInterfaceType = { Gamepad = 1 } }
C_CVar = { GetCVar = function() return "1" end }
C_KeyBindings = { IsBindingContextActive = function(context) return context == 9 end }
function GetBindingKey(action, _, context)
    assert(action == "OPENRADIAL" and context == 9)
    return "F8", "PADBACK"
end
function IsKeyDown(key) assert(key == "PADBACK"); return down end
function GetTime() return now end
function InCombatLockdown() return combat end
function CreateFrame()
    observer = { RegisterEvent = function() end,
        SetScript = function(self, key, fn) self[key] = fn end }
    return observer
end
EventRegistry = { RegisterCallback = function(_, name, fn) callbacks[name] = fn end }
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
for _, name in ipairs(ns.settingsBlockers) do
    _G[name] = { HookScript = function(self, key, fn) self[key] = fn end,
        IsVisible = function(self) return self.visible end }
end
ns.StartMenuObserver(function() opened = opened + 1 end, function() return visible end)
local function tick()
    now = now + 0.05
    observer.OnUpdate()
end
local function first()
    down, shown = false, false
    tick()
    down, shown = true, true
    callbacks["Gamepad.ShowMainMenu"]()
    down = false
    tick()
end
local function second()
    down, shown = true, false
    callbacks["Gamepad.HideMainMenu"]()
end
local function flush()
    for _, fn in ipairs(timers) do fn() end
    timers = {}
end
for _, interrupt in ipairs({
    function() observer.OnEvent(nil, "PLAYER_REGEN_DISABLED") end,
    function() StaticPopup1:OnShow() end,
    function() EditModeManagerFrame:OnShow() end,
    function() callbacks["MenuProxy.OnShow"]() end,
    function() native.isUIFocused = true; callbacks["Gamepad.RefreshFrameFocus"](); native.isUIFocused = false end,
    function() DeckCenteredDB.menuDoubleTap = false; tick(); DeckCenteredDB.menuDoubleTap = true end,
    function() observer.OnEvent(nil, "GAME_PAD_DISCONNECTED") end,
    function() observer.OnEvent(nil, "CVAR_UPDATE", "InputDeviceInterfaceStyle") end,
    function() visible = true; tick(); visible = false end,
}) do
    first()
    interrupt()
    second()
    assert(#timers == 0)
    first()
    second()
    assert(#timers == 1)
    interrupt()
    flush()
    assert(opened == 0)
end
print("Menu interruptions: ok")

local function forbidden() error("must leave native controls alone") end
native.FrameShown, native.FrameHidden, native.SetUIFocusState = forbidden, forbidden, forbidden
GamepadRadial.Hide, GamepadRadial.SetShown = forbidden, forbidden
SetBinding, SetOverrideBindingClick, ClearOverrideBindings = forbidden, forbidden, forbidden

shown, down = true, false
tick()
second()
flush()
assert(opened == 0, "pre-existing radial")

first()
second()
native.isUIFocused = true
flush()
native.isUIFocused = false
tick()
assert(opened == 0, "focus restored after native hide")

first()
second()
shown = true
flush()
assert(opened == 0, "radial still visible")

first()
second()
local stale = table.remove(timers)
ns.CancelMenuGesture()
first()
second()
stale()
assert(opened == 0, "stale timer cannot consume a new handoff")
flush()
assert(opened == 1, "one successful handoff")
visible = true
first()
second()
flush()
assert(opened == 1, "never reopen visible settings")
print("native Menu handoff: ok")
