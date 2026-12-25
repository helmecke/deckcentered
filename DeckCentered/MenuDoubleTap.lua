local _, ns = ...

function ns.NewMenuPair()
    local held, deadline = true, nil
    return function(down, now)
        if deadline and now > deadline then deadline = nil end
        if held == down then return false end
        held = down
        if not down then return false end
        if deadline then
            deadline = nil
            return true
        end
        deadline = now + 0.350
        return false
    end
end

local function MenuKey()
    local context = Enum.BindingContext.GamepadModeInGameCore
    if not C_KeyBindings.IsBindingContextActive(context) then return end
    -- The linter stub lacks the context argument that Blizzard_Keybindings.lua passes.
    ---@diagnostic disable-next-line: redundant-parameter
    local first, second = GetBindingKey("OPENRADIAL", nil, context)
    if first and first:match("^PAD") and IsKeyDown(first) then return first end
    if second and second:match("^PAD") and IsKeyDown(second) then return second end
end

function ns.StartMenuObserver(open)
    local observer = CreateFrame("Frame")
    local pair, firstKey, pending
    local function Cancel()
        pair, firstKey, pending = nil, nil, nil
    end
    ns.AddSurface("gesture", nil, Cancel)

    local function Eligible()
        return DeckCenteredDB.menuDoubleTap and not ns.AnySurfaceOpen() and ns.GamepadModeEnabled()
            and GamepadRadial and GamepadMode and GamepadMode.FrameControlsManager
            and not ns.NativeInputBlocked()
    end

    -- Only a clear, released gameplay sample can arm the first native show.
    observer:SetScript("OnUpdate", function()
        if not Eligible() then return Cancel() end
        if ns.RadialShown() then
            if not firstKey then return Cancel() end
        elseif firstKey then
            return Cancel()
        end
        if not pending and not MenuKey() then
            pair = pair or ns.NewMenuPair()
            pair(false, GetTime())
        end
    end)

    EventRegistry:RegisterCallback("Gamepad.ShowMainMenu", function()
        if not pair or firstKey or pending or not Eligible() then return Cancel() end
        firstKey = MenuKey()
        if not firstKey then return Cancel() end
        pair(true, GetTime())
    end, observer)
    EventRegistry:RegisterCallback("Gamepad.HideMainMenu", function()
        if not pair or not firstKey or not Eligible() or MenuKey() ~= firstKey
            or not pair(true, GetTime()) then return Cancel() end
        -- Native OnHide can restore focus after this notification.
        local token = pair
        pending, firstKey = token, nil
        C_Timer.After(0, function()
            if pending ~= token then return end
            Cancel()
            if Eligible() and not ns.RadialShown() then open() end
        end)
    end, observer)

    EventRegistry:RegisterCallback("Gamepad.RefreshFrameFocus", function()
        if not Eligible() then Cancel() end
    end, observer)
    EventRegistry:RegisterCallback("MenuProxy.OnShow", Cancel, observer)
    ns.HookBlockers("OnShow", Cancel)
    for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_ENTERING_WORLD", "CVAR_UPDATE",
        "GAME_PAD_ACTIVE_CHANGED", "GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED",
        "GAME_PAD_CONFIGS_CHANGED", "UPDATE_BINDINGS" }) do
        observer:RegisterEvent(event)
    end
    observer:SetScript("OnEvent", function(_, event, name)
        if event ~= "CVAR_UPDATE" or name == "InputDeviceInterfaceStyle" then Cancel() end
    end)
end

ns.AddFeature({
    key = "menuDoubleTap", default = true, label = ns.labels.menuDoubleTap,
    start = ns.StartMenuObserver,
    changed = function() ns.CancelSurface("gesture") end,
})
