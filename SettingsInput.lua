local _, ns = ...

ns.settingsBlockers = { "SettingsPanel", "EditModeManagerFrame", "GameMenuFrame",
    "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4" }

function ns.GamepadModeEnabled()
    return Enum.InputDeviceInterfaceType
        and C_CVar.GetCVar("InputDeviceInterfaceStyle") == tostring(Enum.InputDeviceInterfaceType.Gamepad)
end

function ns.NativeInputBlocked()
    if InCombatLockdown() then return true end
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

-- Uses the same UI keys as Blizzard_GamepadSmartNavigation, not gameplay binds.
-- Never join Blizzard's focus stack from addon code (ADR 0004).
function ns.AttachSettingsInput(window, refresh, move, activate)
    if window.deckCenteredInputAttached then return end
    window.deckCenteredInputAttached = true
    window.deckCenteredFocused = false

    local footer = CreateFrame("Frame", nil, window)
    footer:SetSize(400, 40)
    footer:SetPoint("TOP", window, "BOTTOM", 0, 7)
    footer:SetClampedToScreen(true)
    local background = footer:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetAtlas("gamepad-footer-slot-bg", false)
    local border = footer:CreateTexture(nil, "BORDER")
    border:SetAllPoints()
    border:SetAtlas("gamepad-footer-slot-frameneutral", false)
    local text = footer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("LEFT", 10, 0)
    text:SetPoint("RIGHT", -10, 0)
    text:SetJustifyH("CENTER")
    footer:Hide()
    local owner, active, failed, changingBindings
    local targets = {}
    local menus = {}
    local callbacks = {}
    local update

    local function Blocked()
        return next(menus) or (GamepadRadial and GamepadRadial:IsShown()) or ns.NativeInputBlocked()
    end

    local function Focused(value)
        value = not not value
        if window.deckCenteredFocused ~= value then
            window.deckCenteredFocused = value
            refresh()
        end
    end

    local function Icon(key)
        local utility = InputIconTextureSetUtility
        if utility and utility.GetNormalActiveInputIconButtonTexture then
            local ok, atlas = pcall(utility.GetNormalActiveInputIconButtonTexture, key)
            if ok and type(atlas) == "string" and atlas ~= "" then
                return "|A:" .. atlas .. ":22:22|a"
            end
        end
        return key
    end

    local function Handle(action)
        if not active or not window:IsVisible() or Blocked() or not ns.GamepadModeEnabled() then
            update()
            return
        end
        if action == "up" then move(-1)
        elseif action == "down" then move(1)
        elseif action == "previous" then window.deckCenteredStepTab(-1)
        elseif action == "next" then window.deckCenteredStepTab(1)
        elseif action == "activate" then activate()
        elseif action == "close" then window:Hide() end
        update()
    end

    local function CreateBindings()
        if owner then return true end
        if not GAMEPAD_DPAD_TOP or not GAMEPAD_DPAD_BOTTOM
            or not GAMEPAD_FACE_BOTTOM or not GAMEPAD_FACE_RIGHT
            or not GAMEPAD_SHOULDER_LEFT or not GAMEPAD_SHOULDER_RIGHT then return false end
        owner = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
        owner:SetAttribute("_onstate-combat", [[
            if newstate == "combat" then self:ClearBindings() end
        ]])
        RegisterAttributeDriver(owner, "state-combat", "[combat] combat; normal")
        for index, entry in ipairs({
            { GAMEPAD_DPAD_TOP, "up" }, { GAMEPAD_DPAD_BOTTOM, "down" },
            { GAMEPAD_FACE_BOTTOM, "activate" }, { GAMEPAD_FACE_RIGHT, "close" },
            { GAMEPAD_SHOULDER_LEFT, "previous" }, { GAMEPAD_SHOULDER_RIGHT, "next" },
        }) do
            local action = entry[2]
            local name = "DeckCenteredSettingsInput" .. index
            local button = CreateFrame("Button", name, UIParent)
            button:RegisterForClicks("AnyDown")
            button:SetScript("OnClick", function() Handle(action) end)
            targets[#targets + 1] = { key = entry[1], name = name, action = action }
        end
        return true
    end

    local function Release()
        if not active then return end
        active = false
        changingBindings = true
        if not InCombatLockdown() then ClearOverrideBindings(owner) end
        changingBindings = false
    end

    update = function()
        if changingBindings then return end
        local entry = window.deckCenteredTabs[window.deckCenteredSelectedTab]
        local rows = entry and entry.rows and #entry.rows or 0
        local tabs = #window.deckCenteredTabs > 1
        local actions = { up = rows > 1, down = rows > 1, previous = tabs, next = tabs,
            activate = rows > 0, close = true }
        local focused = rows > 0 and window:IsVisible()
            and ns.GamepadModeEnabled() and not Blocked() and not failed and CreateBindings()
        if active and (active.up ~= actions.up or active.next ~= tabs) then Release() end
        if focused and not active then
            changingBindings = true
            for _, target in ipairs(targets) do
                if actions[target.action] then
                    SetOverrideBindingClick(owner, true, target.key, target.name, "LeftButton")
                end
            end
            changingBindings = false
            active = actions
        end
        if focused then
            for _, target in ipairs(targets) do
                if actions[target.action] and GetBindingAction(target.key, true) ~= "CLICK " .. target.name .. ":LeftButton" then
                    Release()
                    failed = true
                    focused = false
                    break
                end
            end
        elseif not focused and active then
            Release()
        end
        Focused(focused)
        if focused then
            local L = ns.labels
            local hints = Icon(GAMEPAD_FACE_BOTTOM) .. L.select .. "   " .. Icon(GAMEPAD_FACE_RIGHT) .. L.close
            if tabs then
                hints = hints .. "   " .. Icon(GAMEPAD_SHOULDER_LEFT) .. Icon(GAMEPAD_SHOULDER_RIGHT) .. " Tabs"
            end
            if rows > 1 then
                hints = Icon(GAMEPAD_DPAD_TOP) .. Icon(GAMEPAD_DPAD_BOTTOM) .. L.move .. "   " .. hints
            end
            text:SetText(hints)
            footer:Show()
        else
            footer:Hide()
        end
    end

    window.deckCenteredUpdateInput = update
    window:HookScript("OnShow", function() failed = false; update() end)
    window:HookScript("OnHide", update)

    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback("MenuProxy.OnShow", function(_, frame)
            menus[frame] = true
            update()
        end, callbacks)
        EventRegistry:RegisterCallback("MenuProxy.OnHide", function(_, frame)
            menus[frame] = nil
            update()
        end, callbacks)
    end
    for _, name in ipairs(ns.settingsBlockers) do
        local frame = _G[name]
        if frame then
            frame:HookScript("OnShow", function() update() end)
            frame:HookScript("OnHide", function() update() end)
        end
    end

    local events = CreateFrame("Frame")
    for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "CVAR_UPDATE",
        "GAME_PAD_ACTIVE_CHANGED", "GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED",
        "GAME_PAD_CONFIGS_CHANGED", "UPDATE_BINDINGS" }) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function() update() end)
    local elapsed = 0
    events:SetScript("OnUpdate", function(_, delta)
        if not window:IsShown() then return end
        elapsed = elapsed + delta
        if elapsed >= 0.1 then elapsed = 0; update() end
    end)
end
