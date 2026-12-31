local _, ns = ...

-- Who may take input, and which DeckCentered surface has it.

ns.settingsBlockers = { "SettingsPanel", "EditModeManagerFrame", "GameMenuFrame",
    "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4" }

-- Native focus, menus and blocking windows, in or out of combat. The native
-- radial is not included: WheelCovered asks for it.
function ns.OtherUIOwnsInput()
    local native = GamepadMode and GamepadMode.FrameControlsManager
    if native and native.isUIFocused then return true end
    local manager = Menu and Menu.GetManager and Menu.GetManager()
    if manager and manager:IsAnyMenuOpen() then return true end
    for _, name in ipairs(ns.settingsBlockers) do
        local frame = _G[name]
        if frame and frame:IsVisible() then return true end
    end
    return false
end

function ns.NativeInputBlocked()
    return InCombatLockdown() or ns.OtherUIOwnsInput()
end

function ns.HookBlockers(script, handler)
    for _, name in ipairs(ns.settingsBlockers) do
        local frame = _G[name]
        if frame then frame:HookScript(script, handler) end
    end
end

-- The surfaces are "wheel", "securewheel", "list" and "window"; each says how to
-- cancel itself.
local surfaces = {}

function ns.AddSurface(name, cancel)
    surfaces[name] = cancel
end

-- Cancels every other surface.
function ns.ClaimInput(name)
    for other, cancel in pairs(surfaces) do
        if other ~= name then cancel() end
    end
end

local function WheelCovered()
    return not UIParent:IsVisible() or (GamepadRadial and GamepadRadial:IsShown())
end

-- For ordinary wheels, which refuse combat.
function ns.WheelBlocked()
    return ns.NativeInputBlocked() or WheelCovered()
end

-- For what is used with the D-pad and buttons: also without the controller
-- interface or a controller.
function ns.ControllerBlocked()
    return ns.WheelBlocked() or not InputUtil.IsGamepadUIEnabled() or not C_GamePad.IsEnabled()
        or #C_GamePad.GetAllDeviceIDs() == 0
end

-- For combat-safe wheels: another UI has the input, combat aside.
function ns.WheelInputTaken()
    return ns.OtherUIOwnsInput() or WheelCovered()
end
