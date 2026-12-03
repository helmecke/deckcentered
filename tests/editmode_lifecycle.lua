-- Run from the repository root with Lua 5.1.
local callbacks, frames, overrides = {}, {}, {}
-- An independent owner's native bindings are only a model, not the client.
local nativeOverrides = { PADDUP = "native-up", PAD1 = "native-face" }
local combat, style, menuOpen = false, "1", false
local errors = 0
local Frame = {}
Frame.__index = Frame
function Frame:SetAttribute() end
function Frame:SetSize() end
function Frame:SetPoint() end
function Frame:SetFrameStrata() end
function Frame:RegisterForClicks() end
function Frame:RegisterEvent() end
function Frame:SetText() end
function Frame:SetJustifyH() end
function Frame:SetAllPoints() end
function Frame:SetColorTexture() end
function Frame:CreateTexture() return setmetatable({}, Frame) end
function Frame:CreateFontString() return setmetatable({}, Frame) end
function Frame:SetScript(name, fn) self.scripts[name] = fn end
function Frame:HookScript(name, fn)
    local old = self.scripts[name]
    self.scripts[name] = function(...)
        if old then old(...) end
        fn(...)
    end
end
function Frame:Show()
    if not self.shown then self.shown = true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
end
function Frame:Hide()
    if self.shown then self.shown = false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
end
function Frame:IsVisible() return self.shown end
function CreateFrame(_, name)
    local f = setmetatable({ scripts = {}, shown = true }, Frame)
    if name then _G[name] = f end
    frames[#frames + 1] = f
    return f
end
function hooksecurefunc(object, key, hook)
    local old = object[key]
    object[key] = function(...)
        local result = old(...)
        hook(...)
        return result
    end
end
function InCombatLockdown() return combat end
local bindingOwner
function ClearOverrideBindings(owner)
    bindingOwner = bindingOwner or owner
    assert(owner == bindingOwner, "must clear only DeckCentered's owner")
    overrides = {}
end
function SetOverrideBindingClick(owner, _, key, target)
    bindingOwner = bindingOwner or owner
    assert(owner == bindingOwner, "bindings must share one owner")
    overrides[key] = target
end
function RegisterAttributeDriver() end
function issecretvalue() return false end
function geterrorhandler() return function() errors = errors + 1 end end
UIParent = {}
-- Simulate an upgrade/reload with the old opt-out saved.
DeckCenteredDB = { enableEditModeControls = false, unrelated = "preserved" }
C_CVar = { GetCVar = function() return style end }
Enum = { InputDeviceInterfaceType = { Gamepad = 1 }, EditModeSystem = { Minimap = 2 },
    EditModeMinimapSetting = { Size = 3 }, EditModeSettingDisplayType = { Slider = 1 } }
Menu = { GetManager = function() return { IsAnyMenuOpen = function() return menuOpen end } end }
EventRegistry = {
    RegisterCallback = function(_, event, fn, owner) callbacks[event] = function(...) fn(owner, ...) end end,
}

local dialog = CreateFrame("Frame")
EditModeSystemSettingsDialog = dialog
local manager = CreateFrame("Frame")
EditModeManagerFrame = manager
manager.registeredSystemFrames = {}
function manager:IsEditModeLocked() return self.locked end
function manager:SetEditModeLockState() self.locked = true end
function manager:ClearEditModeLockState() self.locked = false end
function manager:SelectSystem(system)
    for _, frame in ipairs(self.registeredSystemFrames) do frame.selected = frame == system end
    dialog.attachedToSystem = system
end
function manager:ClearSelectedSystem()
    for _, frame in ipairs(self.registeredSystemFrames) do frame.selected = false end
    dialog.attachedToSystem = nil
end
function manager:OnSystemSettingChange(system, setting, value)
    assert(setting == 3)
    system.value = value
end
local function system()
    local s = { Selection = CreateFrame("Frame"), EditModeResizeButton = CreateFrame("Button") }
    function s:HasValidSelectionRect() return true end
    function s:IsInitialized() return true end
    function s:CanBeMoved() return self.selected end
    function s:ProcessMovementKey(key) self.lastMovement = key end
    return s
end
local a, b = system(), system()
a.system = Enum.EditModeSystem.Minimap
a.value = 95
a.settingDisplayInfoMap = {
    [3] = { setting = 3, type = 1, minValue = 50, maxValue = 100, stepSize = 10, name = "Size" },
}
function a:ShouldShowSetting() return true end
function a:UpdateDisplayInfoOptions(info) return info end
function a:GetSettingValue() return self.value end
manager.registeredSystemFrames = { a, b }
local ns = {}
assert(loadfile("EditMode.lua"))("DeckCentered", ns)
ns.InitializeEditModeControls()
assert(not next(overrides), "saved opt-out reload must not bind outside Edit Mode")
local function click(key)
    local target = overrides[key]
    assert(target and _G[target], "no override target for " .. key)
    _G[target].scripts.OnClick(_G[target], "LeftButton")
end
callbacks["EditMode.Enter"]()
assert(overrides.PADLSHOULDER and not overrides.PADDUP)
click("PADRSHOULDER")
assert(dialog.attachedToSystem == a, "shoulder selects first frame")
assert(overrides.PADDUP and overrides.PADLSHOULDER)
click("PADDRIGHT")
assert(a.lastMovement == "RIGHT", "D-pad invokes native movement")
click("PADRTRIGGER")
assert(a.value == 100, "resize clamps to maximum")
click("PADLTRIGGER")
assert(a.value == 90, "resize decrements by native step")
a.value = 55
click("PADLTRIGGER")
assert(a.value == 50, "resize clamps to minimum")
click("PADRSHOULDER")
assert(dialog.attachedToSystem == b, "shoulder cycles to next frame")
PlayerCastingBarFrame = b
ns.UpdateEditModeControls()
assert(not overrides.PADDUP, "player cast bar movement must not bind")
assert(overrides.PADLSHOULDER, "cast bar remains selectable")
click("PADLSHOULDER")
assert(dialog.attachedToSystem == a, "shoulder cycles backwards")
local menu = {}
callbacks["MenuProxy.OnShow"](menu)
assert(not next(overrides), "menu show must synchronously clear")
local submenu = {}
callbacks["MenuProxy.OnShow"](submenu)
callbacks["MenuProxy.OnHide"](menu)
assert(not next(overrides), "closing one of multiple menus must not restore")
callbacks["MenuProxy.OnHide"](submenu)
assert(overrides.PADDUP, "menu hide must restore")
manager:ClearSelectedSystem()
assert(not overrides.PADDUP and overrides.PADLSHOULDER, "mouse deselection")
manager:SelectSystem(a)
a.isDragging = true
a.Selection.scripts.OnDragStart(a.Selection)
assert(not next(overrides), "drag start")
a.isDragging = false
a.Selection.scripts.OnDragStop(a.Selection)
assert(overrides.PADDUP, "drag stop")
a.EditModeResizeButton.scripts.OnMouseDown(a.EditModeResizeButton)
assert(not next(overrides), "chat resize start")
a.EditModeResizeButton.scripts.OnMouseUp(a.EditModeResizeButton)
assert(overrides.PADDUP, "chat resize stop")
b.Selection:Hide()
assert(not overrides.PADLSHOULDER and overrides.PADDUP, "no adjacent frame")
manager:SetEditModeLockState()
assert(not next(overrides), "lock")
manager:ClearEditModeLockState()
assert(overrides.PADDUP, "unlock")
style = "0"
ns.UpdateEditModeControls()
assert(not next(overrides), "input mode")
style = "1"
ns.UpdateEditModeControls()
assert(overrides.PADDUP)
assert(DeckCenteredDB.unrelated == "preserved", "unrelated saved variables remain intact")
-- The game's secure state driver clears bindings during lockdown. Model that
-- separately from the Lua event, which cannot clear protected bindings then.
combat = true
overrides = {}
local events
for _, frame in ipairs(frames) do
    if frame.scripts.OnEvent and frame.scripts.OnUpdate then events = frame end
end
assert(events)
events.scripts.OnEvent(events, "PLAYER_REGEN_DISABLED")
assert(not next(overrides), "combat entry")
combat = false
events.scripts.OnEvent(events, "PLAYER_REGEN_ENABLED")
assert(overrides.PADDUP, "combat exit")
a.CanBeMoved = function() error("refresh failure") end
ns.UpdateEditModeControls()
assert(not next(overrides) and errors == 1, "refresh error clears bindings")
ns.UpdateEditModeControls()
assert(not next(overrides) and errors == 1, "refresh error stays disabled")
callbacks["EditMode.Exit"]()
assert(not next(overrides), "native exit clears")
a.CanBeMoved = function(self) return self.selected end
callbacks["EditMode.Enter"]()
assert(overrides.PADDUP, "new edit session recovers after failure")
manager:Hide()
assert(not next(overrides), "manager hide clears")
manager:Show()
assert(overrides.PADDUP, "manager show restores")
callbacks["EditMode.Exit"]()
assert(not next(overrides), "second exit clears")
assert(nativeOverrides.PADDUP == "native-up" and nativeOverrides.PAD1 == "native-face",
    "native owner's modeled bindings survive")
callbacks["EditMode.Enter"]()
assert(overrides.PADDUP, "normal re-entry restores")
print("editmode lifecycle: ok")
