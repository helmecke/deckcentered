local _, ns = ...

-- Who may take input, and which DeckCentered surface has it.

ns.settingsBlockers = { "SettingsPanel", "EditModeManagerFrame", "GameMenuFrame",
    "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4" }

function ns.GamepadModeEnabled()
    return Enum.InputDeviceInterfaceType
        and C_CVar.GetCVar("InputDeviceInterfaceStyle") == tostring(Enum.InputDeviceInterfaceType.Gamepad)
end

-- Native focus, menus and blocking windows, in or out of combat. The native
-- radial is not included: the Menu gesture and its shortcut have to observe
-- while it shows.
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

function ns.RadialShown()
    return GamepadRadial and GamepadRadial:IsShown()
end

function ns.HookBlockers(script, handler)
    for _, name in ipairs(ns.settingsBlockers) do
        local frame = _G[name]
        if frame then frame:HookScript(script, handler) end
    end
end

-- The surfaces are "window", "wheel", "securewheel" and the Menu "gesture". Each owner says how
-- to ask whether it is open and how to cancel it; either may be omitted.
local surfaces = {}

function ns.AddSurface(name, open, cancel)
    surfaces[name] = { open = open, cancel = cancel }
end

local function SurfaceOpen(name)
    local surface = surfaces[name]
    return surface and surface.open and surface.open()
end

-- A visible window or wheel; the pending gesture is not a surface to protect.
function ns.AnySurfaceOpen()
    return SurfaceOpen("window") or SurfaceOpen("wheel") or SurfaceOpen("securewheel")
end

function ns.CancelSurface(name)
    local surface = surfaces[name]
    if surface and surface.cancel then surface.cancel() end
end

-- Cancels every other surface that can be cancelled.
function ns.ClaimInput(name)
    for other in pairs(surfaces) do
        if other ~= name then ns.CancelSurface(other) end
    end
end

local function WheelCovered()
    return not UIParent:IsVisible() or ns.RadialShown() or SurfaceOpen("window")
end

-- For ordinary wheels, which refuse combat.
function ns.WheelBlocked()
    return ns.NativeInputBlocked() or WheelCovered()
end

-- For combat-safe wheels: another UI has the input, combat aside.
function ns.WheelInputTaken()
    return ns.OtherUIOwnsInput() or WheelCovered()
end

-- The settings window also yields to menus it has seen open. Calls changed when
-- a menu or blocking window opens or closes; returns its blocked predicate.
function ns.WatchSettingsBlockers(changed)
    local menus = {}
    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback("MenuProxy.OnShow", function(_, frame)
            menus[frame] = true
            changed()
        end, menus)
        EventRegistry:RegisterCallback("MenuProxy.OnHide", function(_, frame)
            menus[frame] = nil
            changed()
        end, menus)
    end
    ns.HookBlockers("OnShow", function() changed() end)
    ns.HookBlockers("OnHide", function() changed() end)
    return function()
        return next(menus) or ns.RadialShown() or ns.NativeInputBlocked()
    end
end
