local _, ns = ...

-- Uses the same UI keys as Blizzard_GamepadSmartNavigation, not gameplay binds.
-- Never join Blizzard's focus stack from addon code.
-- view: rows() and tabs() give the selected tab's row count and the tab count;
-- refresh, move(direction), activate and step(direction) drive the window.
-- Returns Update() and Focused() for the window.
function ns.AttachSettingsInput(window, view)
    local focusedNow = false

    local footer = CreateFrame("Frame", nil, window)
    footer:Hide()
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
    local binder, failed
    -- Hooks cannot be removed, so they stay inert unless attaching finishes.
    -- A retry after a failed attempt then has the window to itself.
    local attached = false
    local order = {}
    local update
    local Blocked = ns.WatchSettingsBlockers(function() update() end)

    local function Focused(value)
        value = not not value
        if focusedNow ~= value then
            focusedNow = value
            view.refresh()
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
        if not binder.Active() or not window:IsVisible() or Blocked() or not ns.GamepadModeEnabled() then
            update()
            return
        end
        if action == "up" then view.move(-1)
        elseif action == "down" then view.move(1)
        elseif action == "previous" then view.step(-1)
        elseif action == "next" then view.step(1)
        elseif action == "activate" then view.activate()
        elseif action == "close" then window:Hide() end
        update()
    end

    local function CreateBindings()
        if binder then return true end
        if not GAMEPAD_DPAD_TOP or not GAMEPAD_DPAD_BOTTOM
            or not GAMEPAD_FACE_BOTTOM or not GAMEPAD_FACE_RIGHT
            or not GAMEPAD_SHOULDER_LEFT or not GAMEPAD_SHOULDER_RIGHT then return false end
        local controls = {}
        for index, entry in ipairs({
            { GAMEPAD_DPAD_TOP, "up" }, { GAMEPAD_DPAD_BOTTOM, "down" },
            { GAMEPAD_FACE_BOTTOM, "activate" }, { GAMEPAD_FACE_RIGHT, "close" },
            { GAMEPAD_SHOULDER_LEFT, "previous" }, { GAMEPAD_SHOULDER_RIGHT, "next" },
        }) do
            local action = entry[2]
            order[index] = action
            controls[index] = { key = entry[1], click = function() Handle(action) end }
        end
        binder = ns.NewBindingOwner("DeckCenteredSettingsInput", controls)
        return true
    end

    update = function()
        if not attached or (binder and binder.Busy()) then return end
        local rows = view.rows()
        local tabs = view.tabs() > 1
        local actions = { up = rows > 1, down = rows > 1, previous = tabs, next = tabs,
            activate = rows > 0, close = true }
        local focused = rows > 0 and window:IsVisible()
            and ns.GamepadModeEnabled() and not Blocked() and not failed and CreateBindings()
        if focused then
            local wanted = {}
            for index, action in ipairs(order) do wanted[index] = actions[action] end
            -- A competing override keeps input released until the window reopens.
            if not binder.Bind(wanted) then
                failed = true
                focused = false
            end
        elseif binder then
            binder.Release()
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

    window:HookScript("OnShow", function() failed = false; update() end)
    window:HookScript("OnHide", update)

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
    attached = true
    return { Update = update, Focused = function() return focusedNow end }
end
