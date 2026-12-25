local ns = {}
function GetLocale() return "enUS" end
assert(loadfile("DeckCentered/Locales.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/SettingsRegistry.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/MenuDoubleTap.lua"))("DeckCentered", ns)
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

assert(loadfile("DeckCentered/InputState.lua"))("DeckCentered", ns)
local callbacks, timers, observer = {}, {}
local now, down, shown, combat, visible, opened = 0, false, false, false, false, 0
local native = { isUIFocused = false }
GamepadMode = { FrameControlsManager = native }
GamepadRadial = { IsShown = function() return shown end }
DeckCenteredDB = { menuDoubleTap = true }
Enum = { BindingContext = { GamepadModeInGameCore = 9 }, InputDeviceInterfaceType = { Gamepad = 1 } }
C_CVar = { GetCVar = function() return "1" end }
C_KeyBindings = { IsBindingContextActive = function(context) return context == 9 end }
local menuKey = "PADBACK"
function GetBindingKey(action, _, context)
    assert(action == "OPENRADIAL" and context == 9)
    return "F8", menuKey
end
function IsKeyDown(key) assert(key == menuKey); return down end
function GetTime() return now end
function InCombatLockdown() return combat end
function CreateFrame()
    observer = { registered = {}, RegisterEvent = function(self, event) self.registered[event] = true end,
        SetScript = function(self, key, fn) self[key] = fn end }
    return observer
end
local function fire(event, ...)
    assert(observer.registered[event], "unregistered event: " .. event)
    observer:OnEvent(event, ...)
end
EventRegistry = { RegisterCallback = function(_, name, fn) callbacks[name] = fn end }
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
for _, name in ipairs(ns.settingsBlockers) do
    _G[name] = { HookScript = function(self, key, fn) self[key] = fn end,
        IsVisible = function(self) return self.visible end }
end
ns.AddSurface("window", function() return visible end)
ns.StartMenuObserver(function() opened = opened + 1 end)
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
    function() fire("PLAYER_REGEN_DISABLED") end,
    function() StaticPopup1:OnShow() end,
    function() EditModeManagerFrame:OnShow() end,
    function() callbacks["MenuProxy.OnShow"]() end,
    function() native.isUIFocused = true; callbacks["Gamepad.RefreshFrameFocus"](); native.isUIFocused = false end,
    function() DeckCenteredDB.menuDoubleTap = false; tick(); DeckCenteredDB.menuDoubleTap = true end,
    function() fire("GAME_PAD_DISCONNECTED") end,
    function() fire("GAME_PAD_CONNECTED") end,
    function() fire("GAME_PAD_ACTIVE_CHANGED") end,
    function() fire("GAME_PAD_CONFIGS_CHANGED") end,
    function() fire("UPDATE_BINDINGS") end,
    function() fire("PLAYER_ENTERING_WORLD") end,
    function() fire("CVAR_UPDATE", "InputDeviceInterfaceStyle") end,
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

first()
menuKey = "PADFORWARD"
second()
assert(#timers == 0, "different keys cannot complete one pair")
menuKey = nil
first()
second()
assert(#timers == 0, "keyboard-only mapping is not a controller gesture")
menuKey = "PADFORWARD" -- remaining cases exercise the new binding
fire("UPDATE_BINDINGS")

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
ns.CancelSurface("gesture")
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
visible = false
combat = true
first()
second()
flush()
assert(opened == 1 and #timers == 0, "combat blocks the gesture")
assert(ns.NativeInputBlocked() and not ns.OtherUIOwnsInput(), "combat is not another UI")
combat = false
print("native Menu handoff: ok")
