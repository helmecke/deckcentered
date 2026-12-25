-- Lua 5.1 model of the native focus and override lifecycle, not client proof.
local bindings, events, combat = {}, nil, false
local style, device, callbacks = "1", "pad1", {}
local frame = {}
local function noop() end
for _, method in ipairs({ "SetSize", "SetPoint", "SetClampedToScreen", "SetAllPoints",
    "SetAtlas", "SetJustifyH", "SetAttribute", "RegisterForClicks" }) do
    frame[method] = noop
end
function CreateFrame(_, name)
    local object = setmetatable({ scripts = {} }, { __index = frame })
    if name then _G[name] = object end
    return object
end
function frame:CreateTexture() return CreateFrame() end
local hints
local footer
local footers = {}
function frame:CreateFontString() footer = self; footers[#footers + 1] = self; return CreateFrame() end
function frame:RegisterEvent(event)
    self.registered = self.registered or {}
    self.registered[event] = true
end
local function fire(event, ...)
    assert(events.registered[event], event)
    events.scripts.OnEvent(events, event, ...)
end
function frame:SetText(text) hints = text end
function frame:SetScript(key, fn)
    self.scripts[key] = fn
    if key == "OnEvent" then events = self end
end
function frame:HookScript(key, fn)
    local previous = self.scripts[key]
    self.scripts[key] = previous and function(...) previous(...); fn(...) end or fn
end
function frame:Show()
    self.visible = true
    if self.scripts.OnShow then self.scripts.OnShow() end
end
function frame:Hide()
    self.visible = false
    if self.scripts.OnHide then self.scripts.OnHide() end
end
function frame:IsVisible() return self.visible end
frame.IsShown = frame.IsVisible
Enum = { InputDeviceInterfaceType = { Gamepad = 1 } }
C_CVar = { GetCVar = function() return style end }
EventRegistry = { RegisterCallback = function(_, event, fn, owner)
    callbacks[event] = function(...) fn(owner, ...) end
end }
InputIconTextureSetUtility = { GetNormalActiveInputIconButtonTexture = function(key)
    return device .. "-" .. key
end }
StaticPopup1, GamepadRadial = CreateFrame(), CreateFrame()
GAMEPAD_DPAD_TOP, GAMEPAD_DPAD_BOTTOM = "UP", "DOWN"
GAMEPAD_SHOULDER_LEFT, GAMEPAD_SHOULDER_RIGHT = "LB", "RB"
GAMEPAD_FACE_BOTTOM, GAMEPAD_FACE_RIGHT = "OK", "BACK"
function InCombatLockdown() return combat end
local owner
function RegisterAttributeDriver(frame) owner = frame end
function SetOverrideBindingClick(frame, _, key, name, click)
    assert(not combat and owner and frame == owner)
    bindings[key] = "CLICK " .. name .. ":" .. click
end
function ClearOverrideBindings(frame) assert(not combat and frame == owner); bindings = {} end
local other = {}
function GetBindingAction(key) return other[key] or bindings[key] end
local manager = { isUIFocused = false }
GamepadMode = { FrameControlsManager = manager }
function manager:FrameShown() error("must not join Blizzard's focus stack") end
function manager:FrameHidden() error("must not mutate Blizzard's focus stack") end
local function press(key)
    local name = assert(bindings[key]):match("CLICK (.+):LeftButton")
    _G[name].scripts.OnClick()
end
local ns = {}
function GetLocale() return "enUS" end
assert(loadfile("DeckCentered/Locales.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/InputState.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/BindingOwner.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/SettingsInput.lua"))("DeckCentered", ns)
local win = CreateFrame()
local tabs, selected = { {} }, 1
local changes, row = 0, 1
local input = ns.AttachSettingsInput(win, {
    rows = function() return tabs[selected].rows and #tabs[selected].rows or 0 end,
    tabs = function() return #tabs end,
    refresh = noop,
    step = function(delta) selected = selected + delta end,
    move = function(delta) row = row + delta end,
    activate = function() changes = changes + 1 end,
})
win:Show()
assert(not next(bindings) and not manager.isUIFocused)
tabs[1].rows = { {} }
input.Update()
assert(bindings.OK and bindings.BACK and not bindings.UP and not bindings.DOWN)
assert(not bindings.LB and not bindings.RB and not hints:find("Tabs"))
press("OK")
assert(changes == 1)
press("BACK")
assert(not win:IsVisible() and not next(bindings))
changes = 0
win:Show()
tabs[2] = { rows = { {}, {} } }
input.Update()
assert(bindings.LB and bindings.RB and hints:find("Tabs"))
assert(input.Focused())
press("RB")
press("DOWN")
assert(row == 2)
press("UP")
assert(row == 1)
press("OK")
assert(changes == 1 and selected == 2)
manager.isUIFocused = true
press("OK")
assert(changes == 1, "native focus blocks activation even before next update")
assert(not next(bindings) and not input.Focused())
manager.isUIFocused = false
events.scripts.OnUpdate(events, 0.2)
assert(bindings.OK)
local function released()
    assert(not next(bindings) and not input.Focused() and not footer:IsVisible())
end
style = "0"
fire("CVAR_UPDATE", "InputDeviceInterfaceStyle")
released()
style = "1"
fire("CVAR_UPDATE", "InputDeviceInterfaceStyle")
assert(bindings.OK and input.Focused() and footer:IsVisible())
-- Disconnect is the only notification here. The model assumes the style has
-- already changed; disconnect with gamepad style retained needs a client check.
style = "0"
fire("GAME_PAD_DISCONNECTED")
released()
style, device = "1", "pad2"
fire("GAME_PAD_CONNECTED")
assert(bindings.OK and footer:IsVisible() and hints:find("pad2-OK", 1, true))
device = "pad3"
fire("GAME_PAD_ACTIVE_CHANGED")
assert(hints:find("pad3-BACK", 1, true) and not hints:find("pad2", 1, true))

StaticPopup1:Show()
released()
local a, b = {}, {}
callbacks["MenuProxy.OnShow"](a)
callbacks["MenuProxy.OnShow"](b)
StaticPopup1:Hide()
callbacks["MenuProxy.OnHide"](a)
released()
callbacks["MenuProxy.OnHide"](b)
assert(bindings.OK and selected == 2)
GamepadRadial:Show()
press("OK")
assert(changes == 1, "radial blocks pending activation")
released()
GamepadRadial:Hide()
events.scripts.OnUpdate(events, 0.2)
assert(bindings.OK)

-- A competing override must stop capture, not start a fight over bindings.
other.OK = "OTHER"
fire("UPDATE_BINDINGS")
released()
assert(GetBindingAction("OK") == "OTHER")
other.OK = nil
events.scripts.OnUpdate(events, 0.2)
released()
win:Hide()
win:Show()
assert(bindings.OK and selected == 2)
combat, bindings = true, {} -- secure state driver releases the overrides
fire("PLAYER_REGEN_DISABLED")
released()
combat = false
fire("PLAYER_REGEN_ENABLED")
assert(bindings.OK and input.Focused() and footer:IsVisible())
combat, bindings = true, {}
fire("PLAYER_REGEN_DISABLED")
win:Hide()
combat = false
fire("PLAYER_REGEN_ENABLED")
released()
win:Show()
press("BACK")
assert(not next(bindings) and not win:IsVisible() and not manager.isUIFocused)

-- A retry after a failed attach, early or after the window hooks, leaves one
-- controller owner and one footer.
local drivers, registerDriver = 0, RegisterAttributeDriver
function RegisterAttributeDriver(...) drivers = drivers + 1; registerDriver(...) end
for _, script in ipairs({ "OnEvent", "OnUpdate" }) do
    local window, first, before = CreateFrame(), #footers + 1, drivers
    local view = { rows = function() return 1 end, tabs = function() return 1 end,
        refresh = noop, step = noop, move = noop, activate = noop }
    local setScript = frame.SetScript
    function frame:SetScript(key, fn)
        if key == script then
            frame.SetScript = setScript
            error("injected attach failure")
        end
        setScript(self, key, fn)
    end
    assert(not pcall(ns.AttachSettingsInput, window, view), script)
    local retried = ns.AttachSettingsInput(window, view)
    window:Show()
    local visible = 0
    for i = first, #footers do
        if footers[i]:IsVisible() then visible = visible + 1 end
    end
    assert(retried.Focused() and drivers == before + 1 and visible == 1,
        script .. ": " .. (drivers - before) .. " owners, " .. visible .. " footers")
    press("BACK")
    assert(not window:IsVisible() and not next(bindings) and not retried.Focused())
    for i = first, #footers do assert(not footers[i]:IsVisible()) end
end
print("settings input ownership: ok")
