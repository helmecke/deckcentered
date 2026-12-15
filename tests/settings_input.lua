-- Lua 5.1 model of the native focus and override lifecycle, not client proof.
local bindings, events, combat = {}, nil, false
local frame = {}
local function noop() end
for _, method in ipairs({ "SetSize", "SetPoint", "SetClampedToScreen", "SetAllPoints",
    "SetAtlas", "SetJustifyH", "SetText", "SetAttribute", "RegisterForClicks", "RegisterEvent" }) do
    frame[method] = noop
end
function CreateFrame(_, name)
    local object = setmetatable({ scripts = {} }, { __index = frame })
    if name then _G[name] = object end
    return object
end
function frame:CreateTexture() return CreateFrame() end
local hints
function frame:CreateFontString() return CreateFrame() end
function frame:SetText(text) hints = text end
function frame:SetScript(key, fn)
    self.scripts[key] = fn
    if key == "OnEvent" then events = self end
end
frame.HookScript = frame.SetScript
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
C_CVar = { GetCVar = function() return "1" end }
GAMEPAD_DPAD_TOP, GAMEPAD_DPAD_BOTTOM = "UP", "DOWN"
GAMEPAD_SHOULDER_LEFT, GAMEPAD_SHOULDER_RIGHT = "LB", "RB"
GAMEPAD_FACE_BOTTOM, GAMEPAD_FACE_RIGHT = "OK", "BACK"
function InCombatLockdown() return combat end
RegisterAttributeDriver = noop
function SetOverrideBindingClick(_, _, key, name, click)
    assert(not combat)
    bindings[key] = "CLICK " .. name .. ":" .. click
end
function ClearOverrideBindings() assert(not combat); bindings = {} end
function GetBindingAction(key) return bindings[key] end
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
assert(loadfile("Locales.lua"))("DeckCentered", ns)
assert(loadfile("SettingsInput.lua"))("DeckCentered", ns)
local win = CreateFrame()
win.deckCenteredTabs, win.deckCenteredSelectedTab = { {} }, 1
win.deckCenteredStepTab = function(delta) win.deckCenteredSelectedTab = win.deckCenteredSelectedTab + delta end
local changes, row = 0, 1
ns.AttachSettingsInput(win, noop, function(delta) row = row + delta end, function() changes = changes + 1 end)
win:Show()
assert(not next(bindings) and not manager.isUIFocused)
win.deckCenteredTabs[1].rows = { {} }
win.deckCenteredUpdateInput()
assert(bindings.OK and bindings.BACK and not bindings.UP and not bindings.DOWN)
assert(not bindings.LB and not bindings.RB and not hints:find("Tabs"))
press("OK")
assert(changes == 1)
press("BACK")
assert(not win:IsVisible() and not next(bindings))
changes = 0
win:Show()
win.deckCenteredTabs[2] = { rows = { {}, {} } }
win.deckCenteredUpdateInput()
assert(bindings.LB and bindings.RB and hints:find("Tabs"))
assert(win.deckCenteredFocused)
press("RB")
press("DOWN")
assert(row == 2)
press("UP")
assert(row == 1)
press("OK")
assert(changes == 1 and win.deckCenteredSelectedTab == 2)
manager.isUIFocused = true
press("OK")
assert(changes == 1, "native focus blocks activation even before next update")
assert(not next(bindings) and not win.deckCenteredFocused)
manager.isUIFocused = false
events.scripts.OnUpdate(events, 0.2)
assert(bindings.OK)
combat, bindings = true, {} -- secure state driver releases the overrides
events.scripts.OnEvent(events, "PLAYER_REGEN_DISABLED")
assert(not win.deckCenteredFocused)
combat = false
events.scripts.OnEvent(events, "PLAYER_REGEN_ENABLED")
press("BACK")
assert(not next(bindings) and not win:IsVisible() and not manager.isUIFocused)
print("settings input ownership: ok")
