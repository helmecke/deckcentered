-- Combat-safe wheels through combat, camera capture, Menu, other UI,
-- disconnects and replacement. Simulation only.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock, ns = H.mock, H.ns
local MENU = { "PADBACK", "PADFORWARD" }
local AXIS = "GamePadStickAxisButtons"
mock.saved[MENU[1]], mock.saved[MENU[2]] = "OPENRADIAL", "OPENRADIAL"
H.Load()
local ring = H.ring
local observer, camera = DeckCenteredWheelStickObserver, DeckCenteredWheelCameraCapture

local entries = {}
for slot = 1, 10 do entries[slot] = { title = "Slot " .. slot, icon = slot, spell = slot } end
assert(DeckCentered:RegisterWheel(H.Spec("A", entries)))
assert(DeckCentered:RegisterWheel(H.Spec("B", { { title = "Only B", icon = 1, spell = 200 } })))

local function Stick(x, y) mock.stick = { x = x, y = y } end
local function Press() Stick(0, 1) mock.Press("PADRSTICKUP") end
local function Release() Stick(0, 0.3) mock.Release("PADRSTICKUP") end
local function Cast()
    local values = {}
    for _, action in ipairs(mock.actions) do values[#values + 1] = action.value end
    mock.actions = {}
    return table.concat(values, " ")
end
local function Reset()
    mock.held = {}
    ns.ClaimInput("test")
    if ring:IsShown() then mock.Tap("PAD2") end
    Cast()
    Stick(0, 0)
end
local function Ordinary()
    local ran = 0
    assert(DeckCentered:OpenWheel({ version = 1, title = "Ordinary", groups = { { title = "Group",
        entries = { { title = "Plain", icon = 1, activate = function() ran = ran + 1 end } } } } }))
    return function() return ran end
end

-- 4.1: a fight starting keeps the page and the aim; ordinary wheels close.
H.Open("A")
mock.Tap("PADRSHOULDER")
Press()
mock.SetCombat(true)
assert(ring:IsShown() and ring:GetAttribute("page") == 2 and H.Shown("Slot 9") and mock.cvars[AXIS] == "1")
Release()
assert(Cast() == "9")
H.Closed()
Release()
assert(Cast() == "")
mock.SetCombat(false)

local ran = Ordinary()
Stick(0, 1)
mock.Update()
mock.SetCombat(true)
assert(not H.Shown("Plain") and not observer:IsShown())
Stick(0, 0)
mock.Update()
mock.Update()
mock.SetCombat(false)
mock.Update()
assert(ran() == 0)

-- 4.2: the camera stick is captured while the wheel is open. Mouse, walking
-- and camera events behave as on ordinary wheels.
local function StickEvent(stick, x, y)
    local receiver = camera:IsShown() and camera or observer
    return receiver.scripts.OnGamePadStick(receiver, stick, x or 1, y or 0)
end
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    mock.writes = {}
    H.Open("A")
    assert(observer:IsShown() and not camera:IsShown())
    assert(StickEvent("Left") and StickEvent("Movement"))
    assert(StickEvent("Right") and camera:IsShown())
    assert(not StickEvent("Camera") and not camera:IsShown())
    assert(StickEvent("Left") and StickEvent("Right") and not camera:IsShown())
    assert(StickEvent("Movement") and camera:IsShown())
    assert(not StickEvent("Camera") and not camera:IsShown())
    assert(StickEvent("Left") and StickEvent("Right") and StickEvent("Camera"))
    assert(StickEvent("Movement") and not camera:IsShown())
    assert(StickEvent("Right", 0, 0) and StickEvent("Camera"))
    assert(StickEvent("Right") and camera:IsShown())
    mock.Update()
    assert(not camera:IsShown() and StickEvent("Camera") and ring:IsShown())
    -- Mouse use changes the active device; the wheel's pad is still there.
    mock.device = 0
    mock.Event("GAME_PAD_ACTIVE_CHANGED", false)
    mock.Event("CVAR_UPDATE", "InputDeviceInterfaceStyle", "0")
    mock.Update()
    mock.device = 1
    assert(ring:IsShown() and H.Drawn())
    Reset()
    H.Closed()
    for _, write in ipairs(mock.writes) do
        assert(write:find(AXIS, 1, true), "only the stick setting changes: " .. write)
    end
end
mock.SetCombat(false)

-- 4.3: in combat the first Menu press only closes the wheel and gives every
-- control back; the second reaches Blizzard's wheel.
local function Menu(key)
    return GetBindingAction(key) == "OPENRADIAL", mock.Override(key)
end
for _, how in ipairs({ "opened in combat", "fight started" }) do
    for _, key in ipairs(MENU) do
        if how == "opened in combat" then
            mock.SetCombat(true)
            H.Open("A")
        else
            H.Open("A")
            for _, other in ipairs(MENU) do
                assert(Menu(other), "Menu is untouched outside combat")
            end
            mock.SetCombat(true)
        end
        assert(mock.Override(MENU[1]) == "CLICK DeckCenteredWheelClose:LeftButton", how)
        assert(mock.Override(MENU[2]) == "CLICK DeckCenteredWheelClose:LeftButton", how)
        Press()
        mock.Tap(key)
        H.Closed()
        assert(mock.cvars[AXIS] == "0" and Menu(key))
        mock.held.PADRSTICKUP = nil
        Release()
        assert(Cast() == "")
        mock.SetCombat(false)
    end
end
-- The fight ending with the wheel open returns Menu and keeps the wheel.
mock.SetCombat(true)
H.Open("A")
mock.SetCombat(false)
assert(ring:IsShown() and Menu(MENU[1]) and Menu(MENU[2]) and mock.Override("PAD2"))
Reset()
H.Closed()
-- A Menu key held as the fight starts is taken only once released.
H.Open("A")
mock.held[MENU[1]] = true
mock.SetCombat(true)
assert(Menu(MENU[1]) and mock.Override(MENU[2]))
mock.held[MENU[1]] = nil
mock.Tap("PADRSHOULDER")
assert(mock.Override(MENU[1]))
Reset()
mock.SetCombat(false)
-- A rebound Menu key is followed.
mock.saved.PAD6 = "OPENRADIAL"
mock.saved[MENU[1]], mock.saved[MENU[2]] = nil, nil
mock.Event("UPDATE_BINDINGS")
mock.SetCombat(true)
H.Open("A")
assert(mock.Override("PAD6") and not mock.Override(MENU[1]))
Reset()
mock.SetCombat(false)
mock.saved.PAD6 = nil
mock.saved[MENU[1]], mock.saved[MENU[2]] = "OPENRADIAL", "OPENRADIAL"
mock.Event("UPDATE_BINDINGS")

-- The drawn aim follows the stick, and skips what cannot be picked.
local function Highlighted(text)
    for _, frame in ipairs(mock.frames) do
        if frame:IsVisible() then
            for _, region in ipairs(frame.regions) do
                if region.width == 169 and region.shown then return H.Shown(text) end
            end
        end
    end
    return false
end
H.Open("A")
Press()
mock.Update()
assert(Highlighted("Slot 1"))
Stick(0.7, 0.7)
mock.Update()
assert(Highlighted("Slot 2"), "between key events")
Stick(0, -0.5)
mock.Update()
assert(Highlighted("Slot 1"), "a spring back past center keeps the aim")
Stick(0, 0)
mock.Release("PADRSTICKUP")
Cast()

-- 4.4: outside combat, losing the input hides the wheel.
local losses = {
    menu = { function() H.Trigger("MenuProxy.OnShow") end },
    radial = { function() H.Trigger("Gamepad.ShowMainMenu") end },
    dialog = { function() mock.Engine(H.blocker.Show, H.blocker) end,
        function() mock.Engine(H.blocker.Hide, H.blocker) end },
    focus = { function()
        GamepadMode = { FrameControlsManager = { isUIFocused = true } }
        H.Trigger("Gamepad.RefreshFrameFocus")
    end, function() GamepadMode = nil end },
    unseen = { function()
        GamepadMode = { FrameControlsManager = { isUIFocused = true } }
        mock.Update()
    end, function() GamepadMode = nil end },
    disconnect = { function() mock.Event("GAME_PAD_DISCONNECTED") end },
    ["no pad"] = { function() mock.pad = false mock.Update() end, function() mock.pad = true end },
    loading = { function() mock.Event("PLAYER_ENTERING_WORLD") end },
    surface = { function() ns.ClaimInput("window") end },
}
for name, loss in pairs(losses) do
    for _, setting in ipairs({ "0", "1" }) do
        mock.cvars[AXIS] = setting
        -- Outside combat.
        H.Open("A")
        Press()
        loss[1]()
        H.Closed()
        assert(mock.cvars[AXIS] == setting, name)
        if loss[2] then loss[2]() end
        mock.Update()
        H.Closed()
        Release()
        assert(Cast() == "", name)

        -- In combat: invisible, unable to pick, and it does not come back.
        -- B still closes it.
        for _, clear in ipairs({ "B", "launcher", "fight ends" }) do
            mock.SetCombat(true)
            H.Open("A")
            Press()
            loss[1]()
            assert(ring:IsShown() and not H.Drawn() and not observer:IsShown(), name)
            assert(mock.cvars[AXIS] == "0", name)
            Release()
            Press()
            Release()
            assert(Cast() == "", name)
            if loss[2] then loss[2]() end
            mock.Update()
            assert(not H.Drawn() and mock.cvars[AXIS] == "0", name .. " reappeared")
            if clear == "B" then
                mock.Tap("PAD2")
                H.Closed()
                assert(mock.cvars[AXIS] == setting)
                mock.SetCombat(false)
            elseif clear == "launcher" then
                H.Open("A")
                H.Closed()
                assert(mock.cvars[AXIS] == setting)
                mock.SetCombat(false)
            else
                mock.SetCombat(false)
            end
            H.Closed()
            assert(mock.cvars[AXIS] == setting, name)
        end
    end
end
mock.cvars[AXIS] = "0"

-- A launcher pressed while another UI has the input opens nothing usable.
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    mock.Engine(H.blocker.Show, H.blocker)
    H.Open("A")
    assert(not H.Drawn() and mock.cvars[AXIS] == "0" and ring:IsShown() == combat)
    Press()
    Release()
    assert(Cast() == "")
    mock.Engine(H.blocker.Hide, H.blocker)
    mock.Update()
    assert(not H.Drawn())
    if combat then mock.Tap("PAD2") end
    H.Closed()
end
mock.SetCombat(false)

-- A lost wheel drops a callback even if the setting cannot be taken back.
local calls = 0
assert(DeckCentered:RegisterWheel(H.Spec("C", { { title = "Call", icon = 1,
    activate = function() calls = calls + 1 end } })))
mock.SetCombat(true)
H.Open("C")
Press()
mock.refused[AXIS] = true
H.Trigger("MenuProxy.OnShow")
Release()
mock.Update()
assert(calls == 0)
mock.refused[AXIS] = nil
mock.SetCombat(false)
assert(mock.cvars[AXIS] == "0")
H.Closed()

io.write("secure lifecycle: ok\n")
