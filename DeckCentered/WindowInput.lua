-- Controller input for a DeckCentered module's window. Its keys are temporary
-- override bindings, as a wheel's and the list's are; it never joins the game's
-- focus handling. A session follows its window: it has the keys while the
-- window is visible and nothing else has the input.
local _, ns = ...

-- The one session whose keys are bound, and that of the window shown last,
-- which goes first while it is visible.
local holder, front
local sessions = 0

local function Blocked()
    return ns.ControllerBlocked() or ns.WheelIsOpen() or (ns.SecureWheelShown and ns.SecureWheelShown())
        or ns.ListIsOpen()
end

-- A wheel or the list takes the input: give the keys back at once.
ns.AddSurface("window", function()
    if holder then holder.Drop() end
end)

-- spec:
--   frame    the window
--   press    { [gamepad key] = function() end }; these keys are taken
--   changed  function(active), when the session gets or loses the controller
--   yieldTo  a pattern of binding actions of another addon. While one of the
--            keys has such an action, no key is taken. A binding set later
--            wins over theirs, so it would not show as a conflict; the game's
--            own keys are priority overrides too and cannot be told apart.
function DeckCentered:NewWindowInput(spec)
    local frame = spec.frame
    sessions = sessions + 1
    local session, keys, controls, wanted, prompts = { frame = frame }, {}, {}, {}, {}
    local binder, footer, after
    -- failed: a handler raised an error; the window is left to the mouse until
    -- it is shown again.
    local active, failed = false, false
    local watcher = CreateFrame("Frame")
    watcher:Hide()

    local function SetActive(value)
        if active == value then return end
        active = value
        if value and not footer then
            footer = ns.NewFooter(UIParent, frame)
            footer:SetFrameStrata("FULLSCREEN_DIALOG")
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

    local function Leaving()
        return failed or after ~= nil or not frame:IsVisible()
    end

    -- Calls what the module gave. An error releases the keys.
    local function Run(fn)
        if not xpcall(fn, geterrorhandler()) then
            failed = true
            SetActive(false)
        end
    end

    local function Press(key)
        if not active or Leaving() then return end
        if Blocked() then return session.Drop() end
        Run(spec.press[key])
    end

    local function HeldElsewhere()
        if not spec.yieldTo then return false end
        for _, key in ipairs(keys) do
            if GetBindingAction(key, true):find(spec.yieldTo) then return true end
        end
        return false
    end

    local function Update()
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
        if (holder and holder ~= session) or (front ~= session and front.frame:IsVisible()) then return end
        -- A held key is bound once it is let go.
        if HeldElsewhere() or not binder.Bind(wanted, true) then return Release() end
        holder = session
        SetActive(true)
    end

    local function Shown()
        failed = false
        watcher:Show()
        front = session
        if holder and holder ~= session then holder.Drop() end
        if not ns.ControllerBlocked() then ns.ClaimInput("window") end
    end

    -- The footer's hints, as in ns.SetPrompts.
    function session:SetPrompts(list)
        prompts = list
        if footer then ns.SetPrompts(footer, prompts) end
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
        elapsed = 0
        Update()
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
