-- Run from the repository root with Lua 5.1.
local callbacks, frames, overrides = {}, {}, {}
-- An independent owner's native bindings are only a model, not the client.
local nativeOverrides = { PADDUP = "native-up", PAD1 = "native-face" }
local combat, style, menuOpen = false, "1", false
local errors = 0
local Frame = {}
Frame.__index = Frame
function Frame:SetAttribute() end
function Frame:SetSize(w, h) self.width, self.height = w, h end
function Frame:SetWidth(w) self.width = w end
function Frame:GetWidth() return self.width or 800 end
function Frame:GetHeight() return self.height or 600 end
function Frame:GetEffectiveScale() return self.scale or 1 end
function Frame:SetScale(scale) self.scale = scale end
function Frame:GetLeft() return self.left end
function Frame:GetBottom() return self.bottom end
function Frame:GetRight() return self.right end
function Frame:GetTop() return self.top end
function Frame:SetPoint(...) self.point = { ... } end
function Frame:ClearAllPoints() self.point = nil end
function Frame:SetClampedToScreen() end
function Frame:SetWordWrap() end
function Frame:GetUnboundedStringWidth()
    local text = (self.text or ""):gsub("|A:[^|]+|a", ".....")
    return #text * 5
end
function Frame:GetStringHeight() return math.ceil(self:GetUnboundedStringWidth() / self.width) * 24 end
function Frame:SetFrameStrata() end
function Frame:RegisterForClicks() end
function Frame:RegisterEvent() end
function Frame:SetText(text) self.text = text end
function Frame:SetJustifyH() end
function Frame:SetAllPoints() end
function Frame:SetColorTexture() end
function Frame:SetAtlas(atlas) self.atlas = atlas end
function Frame:CreateTexture() return setmetatable({}, Frame) end
function Frame:CreateFontString() self.font = setmetatable({}, Frame); return self.font end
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
UIParent = setmetatable({ width = 800, height = 600 }, Frame)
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
manager.left, manager.bottom, manager.right, manager.top = 200, 200, 600, 500
dialog.left, dialog.bottom, dialog.right, dialog.top = 700, 100, 900, 300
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
local helper
for _, frame in ipairs(frames) do
    if frame.font then helper = frame end
end
assert(helper, "legend created")
assert(not next(overrides), "saved opt-out reload must not bind outside Edit Mode")
local function click(key)
    local target = overrides[key]
    assert(target and _G[target], "no override target for " .. key)
    _G[target].scripts.OnClick(_G[target], "LeftButton")
end
callbacks["EditMode.Enter"]()
assert(overrides.PADLSHOULDER and not overrides.PADDUP)
assert(helper.shown and helper.font.text:find("Left shoulder", 1, true), "fallback reflects physical keys")
assert(helper.point[1] == "TOPLEFT" and helper.point[2] == manager
    and helper.point[3] == "BOTTOMLEFT" and helper.point[4] == 0 and helper.point[5] == 7,
    "below footer overlaps manager frame by seven local units")
assert(helper.height == 44 and helper.font.point[2] == 10 and helper.font.point[3] == -10,
    "native 24-unit row plus 10-unit padding")
assert(helper.width == helper.font:GetUnboundedStringWidth() + 20, "content width plus native padding")
manager.scale = 0.8
ns.UpdateEditModeControls()
assert(helper.scale == 0.8 and helper.point[2] == manager and helper.point[5] == 7,
    "legend follows manager scale and keeps local art overlap")
manager.scale = 1
ns.UpdateEditModeControls()
assert(not helper.font.text:find("Move", 1, true), "unavailable action omitted")
click("PADRSHOULDER")
assert(dialog.attachedToSystem == a, "shoulder selects first frame")
assert(overrides.PADDUP and overrides.PADLSHOULDER)
assert(helper.font.text:find("Move", 1, true) and helper.font.text:find("Size", 1, true),
    "available movement and resize shown")
local function position()
    local p, scale = helper.point, helper.scale
    if p[2] == UIParent then return p[4] * scale, p[5] * scale end
    local x = manager.left * manager:GetEffectiveScale() + p[4] * scale
    local y = (p[1] == "TOPLEFT" and manager.bottom * manager:GetEffectiveScale() - helper.height * scale
        or manager.top * manager:GetEffectiveScale()) + p[5] * scale
    return x, y
end
local x, y = position()
assert(helper.point[1] ~= "TOPLEFT" or y + helper.height * helper.scale == manager.bottom + 7,
    "below collision bounds include the painted-edge overlap")
assert(x + helper.width <= dialog.left or x >= dialog.right or y + helper.height <= dialog.bottom or y >= dialog.top,
    "legend avoids overlapping selected-system dialog when space is available")
InputIconTextureSetUtility = { GetNormalActiveInputIconButtonTexture = function(key) return "test-" .. key end }
UIParent.width, UIParent.height = 320, 240
manager.left, manager.bottom, manager.right, manager.top = 20, 50, 300, 160
dialog.left, dialog.bottom, dialog.right, dialog.top = 160, 10, 310, 110
ns.UpdateEditModeControls()
assert(helper.font.text:find("|A:test-PADLSHOULDER:24:24|a", 1, true), "native-size active device glyph")
x, y = position()
assert(x >= 0 and y >= 0 and x + helper.width <= 320 and y + helper.height <= 240, "narrow screen clamping")
assert(helper.point[2] == manager and helper.point[5] == -7, "narrow layout remains attached")
assert(helper.point[1] == "BOTTOMLEFT" and helper.point[3] == "TOPLEFT",
    "screen edge flips the attached footer above the manager")
assert(y == manager.top - 7, "above collision bounds include the painted-edge overlap")
InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture = function() error("unavailable icon set") end
ns.UpdateEditModeControls()
assert(helper.font.text:find("Left shoulder", 1, true) and overrides.PADDUP,
    "icon failure falls back without changing bindings")
InputIconTextureSetUtility = nil
-- The native chat frame uses a different effective scale. The right-aligned
-- attached candidate avoids it without moving the footer away from the window.
UIParent.width, UIParent.height = 800, 600
manager.left, manager.bottom, manager.right, manager.top = 200, 300, 600, 500
dialog:Hide()
local chat = CreateFrame("Frame")
chat.left, chat.bottom, chat.right, chat.top, chat.scale = 400, 0, 600, 600, 0.5
Constants = { ChatFrameConstants = { MaxChatWindows = 2 } }
function FCF_GetChatFrameByID(i) if i == 2 then return chat end end
ns.UpdateEditModeControls()
x, y = position()
assert(x + helper.width <= 200 or x >= 300 or y + helper.height <= 0 or y >= 300,
    "legend avoids scaled visible floating chat")
dialog.left, dialog.bottom, dialog.right, dialog.top = 700, 0, 800, 100
dialog:Show()
ns.UpdateEditModeControls()
assert(helper.width > 400, "three-action fallback exercises a wider legend")
assert(helper.point[2] == manager and helper.point[1] == "BOTTOMLEFT"
    and helper.point[3] == "TOPLEFT" and helper.point[5] == -7,
    "above attachment avoids chat when both below positions overlap")
-- Selection extends beyond its underlying frame in Edit Mode.
Enum.EditModeSystem.ChatFrame = 8
local chatSystem = CreateFrame("Frame")
chatSystem.system = 8
function chatSystem:HasValidSelectionRect() return false end
chatSystem.left, chatSystem.bottom, chatSystem.right, chatSystem.top = 0, 0, 1, 1
chatSystem.Selection = CreateFrame("Frame")
chatSystem.Selection.left, chatSystem.Selection.bottom = 0, 0
chatSystem.Selection.right, chatSystem.Selection.top = 800, 600
manager.registeredSystemFrames[#manager.registeredSystemFrames + 1] = chatSystem
ns.UpdateEditModeControls()
assert(helper.point[2] == manager and math.abs(helper.point[5]) == 7,
    "unavoidable overlap retains attachment")
manager.registeredSystemFrames[#manager.registeredSystemFrames] = nil
chat:Hide()
dialog:Show()
ns.UpdateEditModeControls()
assert(helper.point[1] == "TOPLEFT" and helper.point[2] == manager and helper.point[5] == 7,
    "below attachment wins when both sides are clear")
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
assert(not helper.shown, "legend hidden with suspended bindings")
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
