-- Controller input for a DeckCentered module's window. Its keys are temporary
-- override bindings, as a wheel's and the list's are; it never joins the game's
-- focus handling. A session follows its window: it has the keys while the
-- window is visible and nothing else has the input.
local _, ns = ...

-- A held D-pad direction repeats, as fast as a long list can still be followed.
local REPEAT_DELAY, REPEAT_EVERY = 0.4, 0.1
-- How far the right stick has to point up or down to scroll.
local DEAD_ZONE = 0.2
-- The game's right stick icon for a scrollbar, and its art.
local SCROLL_TEMPLATE, SCROLL_ATLAS = "GamepadScrollBarHintTemplate", "gamepad-xbox1-stick-updown-flat-normal"

-- The one session whose keys are bound, and that of the window shown last,
-- which goes first while it can have the controller.
local holder, front
local sessions = 0

local function Blocked()
    return ns.ControllerBlocked() or ns.WheelIsOpen() or (ns.SecureWheelShown and ns.SecureWheelShown())
        or ns.ListIsOpen()
end

local function RightStick()
    local state = C_GamePad.GetDeviceMappedState(C_GamePad.GetActiveDeviceID())
    if not state then return end
    for index = 1, state.stickCount do
        if C_GamePad.StickIndexToConfigName(index - 1) == "Camera" then return state.sticks[index] end
    end
end

-- A wheel or the list takes the input: give the keys back at once.
ns.AddSurface("window", function()
    if holder then holder.Drop() end
end)

-- Returns a function that centres the icon on a scrollbar's handle, or hides it
-- without one. The frame is ours: the game's shared hint would have to be moved
-- into the window's. Anchored to the handle, it follows it; a child of the
-- screen, it keeps the game's size at any window scale.
local function NewScrollHint()
    local hint, marked ---@type table|false|nil, table?
    return function(bar)
        local thumb = bar and bar.Track and bar.Track.Thumb
        local visible = bar and thumb and bar:IsVisible() and thumb:IsVisible()
        if visible and hint == nil then
            -- Without the art or the template there is no icon.
            hint = false
            if C_Texture.GetAtlasInfo(SCROLL_ATLAS) then
                local made, frame = pcall(CreateFrame, "Frame", nil, UIParent, SCROLL_TEMPLATE)
                if made then
                    frame:SetFrameStrata("FULLSCREEN_DIALOG")
                    -- Above the window's own frames, as the footer is.
                    frame:SetFrameLevel(600)
                    hint = frame
                end
            end
        end
        if not hint then return end
        if not visible then return hint:Hide() end
        if marked ~= thumb then
            marked = thumb
            hint:ClearAllPoints()
            hint:SetPoint("CENTER", thumb, "CENTER")
        end
        hint:Show()
    end
end

-- spec:
--   frame    the window
--   press    { [gamepad key] = function() end }; these keys are taken
--            A D-pad direction repeats while it is held.
--   scroll   function(y, seconds), each frame the right stick points up or down
--            (y above 0 is up). The camera stays still while the session has
--            the controller.
--   scrollBar function(), the scrollbar that scroll would move now, or nil; it
--            shows the right stick's icon while the session has the controller.
--   enabled  function(); while it returns false the session leaves the window
--            to the mouse, as after its closing
--   changed  function(active), when the session gets or loses the controller
--   yieldTo  a pattern of binding actions of another addon. While one of the
--            keys has such an action, no key is taken. A binding set later
--            wins over theirs, so it would not show as a conflict; the game's
--            own keys are priority overrides too and cannot be told apart.
-- A binding set over one of the session's keys afterwards needs no name: it is
-- left alone for as long as it lasts.
function DeckCentered:NewWindowInput(spec)
    local frame = spec.frame
    sessions = sessions + 1
    local session, keys, controls, wanted, prompts = { frame = frame }, {}, {}, {}, {}
    local binder, footer, after
    -- What the glow marks while the session has the controller.
    local glow, marked = ns.NewGlow(), frame
    local scrollHint = NewScrollHint()
    -- failed: a handler raised an error; the window is left to the mouse until
    -- it is shown again.
    local active, failed = false, false
    -- The held D-pad direction and the time until it repeats.
    local repeating, wait
    local capture
    -- By key: what it did before the session bound it, what it does with our
    -- binding, and another's action that was set over ours.
    local before, ours, rival = {}, {}, {}
    local watcher = CreateFrame("Frame")
    watcher:Hide()

    local function SetActive(value)
        if active == value then return end
        active = value
        repeating = nil
        if not value then
            glow()
            scrollHint()
        end
        -- The camera is held still for as long as the session has the keys.
        if spec.scroll then
            if value then ns.StartStickCapture(capture) else ns.StopStickCapture(capture) end
        end
        if value and not footer then
            footer = ns.NewFooter(UIParent, frame)
            footer:SetFrameStrata("FULLSCREEN_DIALOG")
            -- Above the own frames of a window in the same strata, such as My Journey.
            footer:SetFrameLevel(600)
        end
        if value then ns.SetPrompts(footer, prompts) end
        footer:SetShown(value)
        if spec.changed then
            xpcall(function() spec.changed(value) end, geterrorhandler())
        end
    end

    local function Release()
        SetActive(false)
        binder.Release()
        if holder == session then holder = nil end
    end

    -- Another has the input: what a press still wanted to do is dropped.
    function session.Drop()
        after = nil
        Release()
    end

    function session.Off()
        return failed or (spec.enabled ~= nil and not spec.enabled())
    end

    -- A window shown later can have the controller.
    local function Behind()
        return front ~= session and front.frame:IsVisible() and not front.Off()
    end

    local function Leaving()
        return after ~= nil or session.Off() or not frame:IsVisible() or Behind()
    end

    -- Calls what the module gave. An error releases the keys.
    local function Run(fn, argument, seconds)
        if not xpcall(function() fn(argument, seconds) end, geterrorhandler()) then
            failed = true
            SetActive(false)
        end
    end

    local function Press(key)
        if not active or Leaving() then return end
        if Blocked() then return session.Drop() end
        repeating, wait = key:find("^PADD") and key or nil, REPEAT_DELAY
        Run(spec.press[key])
    end

    local function Repeat(seconds)
        if not repeating then return end
        if not IsKeyDown(repeating, true) then
            repeating = nil
            return
        end
        wait = wait - seconds
        if wait <= 0 then
            wait = REPEAT_EVERY
            Run(spec.press[repeating])
        end
    end

    local function HintScrollBar()
        local bar
        -- scroll is never called while the stick cannot be captured.
        if ns.StickCaptureAvailable() then Run(function() bar = spec.scrollBar() end) end
        -- An error has taken the controller from the session.
        scrollHint(active and bar or nil)
    end

    local function HeldElsewhere()
        local held = false
        for index, key in ipairs(keys) do
            local action = GetBindingAction(key, true)
            if not binder.IsBound(index) then
                if action ~= rival[index] then rival[index], before[index] = nil, action end
            -- The game sets its own binding again when it drops one of its
            -- binding groups; that is what was there before, and is taken back.
            elseif action ~= ours[index] and action ~= before[index] then
                rival[index] = action
            end
            if rival[index] or (spec.yieldTo and action:find(spec.yieldTo)) then held = true end
        end
        return held
    end

    local function Update(seconds)
        if Blocked() then
            session.Drop()
            if not frame:IsVisible() then watcher:Hide() end
            return
        end
        if Leaving() then
            -- The keys stay bound until they are let go, so that no release
            -- reaches the game.
            SetActive(false)
            for index, key in ipairs(keys) do
                if binder.IsBound(index) and IsKeyDown(key, true) then return end
            end
            local run = after
            after = nil
            Release()
            if run then xpcall(run, geterrorhandler()) end
            if failed or not frame:IsVisible() then watcher:Hide() end
            return
        end
        if holder and holder ~= session then return end
        -- A held key is bound once it is let go.
        if HeldElsewhere() or not binder.Bind(wanted, true) then return Release() end
        for index, key in ipairs(keys) do
            if binder.IsBound(index) then ours[index] = GetBindingAction(key, true) end
        end
        holder = session
        SetActive(true)
        glow(marked)
        Repeat(seconds)
        if spec.scrollBar and active then HintScrollBar() end
    end

    -- The wheel's stick capture, which swallows only the camera's movement.
    capture = {
        readable = function() return C_GamePad.IsEnabled() and not ns.WheelBlocked() end,
        cancel = function() session.Drop() end,
        update = function(seconds)
            local stick = active and RightStick()
            if stick and math.abs(stick.y) > DEAD_ZONE then Run(spec.scroll, stick.y, seconds) end
        end,
    }

    local function Shown()
        -- A fresh attempt. The window shown before this one hands its keys over
        -- once they are let go.
        failed, rival = false, {}
        watcher:Show()
        front = session
        if not session.Off() and not ns.ControllerBlocked() then ns.ClaimInput("window") end
    end

    -- The footer's hints, as in ns.SetPrompts.
    function session:SetPrompts(list)
        prompts = list
        if footer then ns.SetPrompts(footer, prompts) end
    end

    -- The part of the window that has the controller, such as a dialog of its
    -- own; at first the window.
    function session:Mark(part)
        marked = part
    end

    -- For a press that hands the input on: gives the keys back once they are
    -- let go, then calls "run". The session takes them again if it still can.
    function session:After(run)
        after = run
        SetActive(false)
        watcher:Show()
    end

    for key in pairs(spec.press) do keys[#keys + 1] = key end
    table.sort(keys)
    for index, key in ipairs(keys) do
        wanted[index] = true
        controls[index] = { key = key, click = function() Press(key) end }
    end
    binder = ns.NewBindingOwner("DeckCenteredWindow" .. sessions .. "Control", controls)

    local elapsed = 0
    watcher:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed < 0.016 then return end
        local seconds = elapsed
        elapsed = 0
        Update(seconds)
    end)
    -- Combat locks the bindings before the next frame could see it; the rest
    -- must not wait either.
    for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT",
        "GAME_PAD_DISCONNECTED", "GAME_PAD_CONFIGS_CHANGED" }) do
        watcher:RegisterEvent(event)
    end
    watcher:SetScript("OnEvent", session.Drop)
    EventRegistry:RegisterCallback("Gamepad.ShowMainMenu", session.Drop, watcher)
    EventRegistry:RegisterCallback("MenuProxy.OnShow", session.Drop, watcher)
    EventRegistry:RegisterCallback("Gamepad.RefreshFrameFocus", function()
        if Blocked() then session.Drop() end
    end, watcher)
    ns.HookBlockers("OnShow", session.Drop)

    frame:HookScript("OnShow", Shown)
    frame:HookScript("OnHide", function() SetActive(false) end)
    if frame:IsVisible() then Shown() end
    return session
end
