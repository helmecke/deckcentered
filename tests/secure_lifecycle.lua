-- Combat-safe wheels through combat, camera capture, Menu, other UI,
-- disconnects and replacement. Simulation only.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock, ns = H.mock, H.ns
local MENU = { "PADBACK", "PADFORWARD" }
local AXIS = "GamePadStickAxisButtons"
mock.saved[MENU[1]], mock.saved[MENU[2]] = "OPENRADIAL", "OPENRADIAL"
-- Without the item pages, the Quick wheel is just the addon windows.
DeckCenteredDB.quickWheel = { consumables = false, quest = false }
H.Load()
local ring = H.ring
local observer, camera = DeckCenteredWheelStickObserver, DeckCenteredWheelCameraCapture

-- After every step: the shield is shown exactly while the wheel is lost (the
-- ring up and nothing drawn) and the ring is armed. A closed ring never is.
local shield = DeckCenteredWheelShield
local function Checked(owner, name)
    local step = owner[name]
    owner[name] = function(...)
        step(...)
        local lost = ring:IsShown() and not H.Drawn()
        local armed = ring:GetAttribute("aimed") == true
        assert(shield:IsShown() == (lost and armed), ("shield %s, lost %s, armed %s"):format(
            tostring(shield:IsShown()), tostring(lost), tostring(armed)))
        assert(ring:IsShown() or not armed, "a closed ring stayed armed")
    end
end
for _, name in ipairs({ "Press", "Release", "Update", "Tick", "SetCombat", "Event", "Macro", "Engine" }) do
    Checked(mock, name)
end
Checked(H, "Trigger")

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
local function Update(seconds)
    for _ = 1, seconds / 0.02 do mock.Update() end
end
-- A key-up as the client would send it, whatever the setting reads by now.
local function LateRelease()
    local now = mock.cvars[AXIS]
    mock.cvars[AXIS] = "1"
    Release()
    mock.cvars[AXIS] = now
end
local function Highlighted(text)
    local wedge, white, drawn = false, false, 0
    for _, frame in ipairs(mock.frames) do
        if frame:IsVisible() then
            for _, region in ipairs(frame.regions) do
                if region.width == 169 and region.shown then wedge = true end
                if region.shown and region.text == text then
                    drawn = drawn + 1
                    local color = rawget(region, "textColor")
                    white = color and color[1] == 1 and color[2] == 1 and color[3] == 1
                end
            end
        end
    end
    -- The aimed slot's label turns white; its name shows nowhere else.
    return wedge and white and drawn == 1
end
H.Open("A")
Press()
mock.Update()
assert(Highlighted("Slot 1"))
Stick(0.7, 0.7)
mock.Update()
mock.Update()
assert(Highlighted("Slot 2"), "between key events")
Stick(0, -0.9)
mock.Update()
mock.Update()
assert(Highlighted("Slot 2"), "a spring back past center keeps the aim")
Stick(0, 0)
mock.Release("PADRSTICKUP")
assert(Cast() == "2", "the highlighted entry is the one picked")

-- Whatever the release reads, the entry highlighted at that moment is cast.
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    for _, roll in ipairs({ false, true }) do
        for _, release in ipairs({ { 0, 0 }, { 0, 0.3 }, { 0.3, 0.3 }, { 0.3, 0 }, { 0, -0.6 } }) do
            H.Open("A")
            Press()
            Stick(0.7, 0.7)
            if roll then mock.Update() end
            mock.Update()
            local shown = Highlighted("Slot 2") and "2" or Highlighted("Slot 1") and "1"
            assert(shown == "2", "the roll was followed: " .. tostring(shown))
            Stick(release[1], release[2])
            mock.Release("PADRSTICKUP")
            assert(Cast() == shown)
            H.Closed()
        end
        -- Released before the ring has looked again: still what is shown.
        Stick(0, 0)
        H.Open("A")
        Press()
        mock.Update()
        Stick(0.7, 0.7)
        assert(Highlighted("Slot 1"))
        Stick(0, 0)
        mock.Release("PADRSTICKUP")
        assert(Cast() == "1")
    end
end
-- A direction key that moves the pick redraws it at once: what is shown when
-- the release arrives is what is cast, with no update in between.
mock.SetCombat(true)
H.Open("A")
Press()
mock.Update()
assert(Highlighted("Slot 1"))
Stick(1, 0)
mock.Press("PADRSTICKRIGHT")
assert(Highlighted("Slot 3") and not Highlighted("Slot 1"))
Stick(0, 0)
mock.Release("PADRSTICKRIGHT")
mock.Release("PADRSTICKUP")
assert(Cast() == "3")
H.Closed()
mock.SetCombat(false)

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
            -- The direction held at the loss lets go of the buttons once the
            -- stick rests, as no key-up arrives with the setting off.
            Stick(0, 0)
            mock.held = {}
            for _ = 1, 30 do mock.Update() end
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

-- If the game keeps the stick setting on, a press on a lost wheel arms the ring
-- and shows the shield in that same event.
local function Flick(length, key)
    Stick(0, length or 1)
    mock.Press("PADRSTICK" .. (key or "UP"))
    Stick(0, 0)
    mock.Release("PADRSTICK" .. (key or "UP"))
end
for _, own in ipairs({ "0", "1" }) do
    mock.cvars[AXIS] = own
    mock.SetCombat(true)
    H.Open("A")
    mock.refused[AXIS] = true
    H.Trigger("MenuProxy.OnShow")
    assert(not H.Drawn() and mock.cvars[AXIS] == "1" and not shield:IsShown())
    -- A whole flick between two frames, a slow push, and two directions.
    Flick()
    assert(shield:IsShown() and Cast() == "")
    Flick(0.15)
    Stick(1, 1)
    mock.Press("PADRSTICKRIGHT")
    mock.Press("PADRSTICKUP")
    for _ = 1, 8 do mock.Update() end
    mock.Release("PADRSTICKRIGHT")
    Stick(0, 0)
    mock.Release("PADRSTICKUP")
    assert(shield:IsShown() and Cast() == "", "a release frees nothing")
    for _ = 1, 8 do mock.Update() end
    assert(not shield:IsShown(), "disarmed at rest")
    mock.refused[AXIS] = nil
    mock.SetCombat(false)
    H.Closed()
    assert(mock.cvars[AXIS] == own)
end

-- With no direction down, the first press of a cancel key gets through, after
-- a refused write mid-fight and at a rejected launch.
for _, key in ipairs({ "PAD2", MENU[1], MENU[2] }) do
    for _, how in ipairs({ "rejected", "lost" }) do
        mock.cvars[AXIS] = how == "rejected" and "1" or "0"
        mock.SetCombat(true)
        if how == "rejected" then
            mock.refused[AXIS] = true
            mock.Engine(H.blocker.Show, H.blocker)
            H.Open("A")
        else
            H.Open("A")
            mock.refused[AXIS] = true
            H.Trigger("MenuProxy.OnShow")
        end
        mock.Tap(key)
        H.Closed()
        assert(not shield:IsShown() and Cast() == "", key .. " " .. how)
        mock.Engine(H.blocker.Hide, H.blocker)
        mock.refused[AXIS] = nil
        mock.SetCombat(false)
    end
end
-- The end of the fight removes the capture with the wheel.
mock.cvars[AXIS] = "0"
mock.SetCombat(true)
H.Open("A")
Press()
mock.refused[AXIS] = true
H.Trigger("MenuProxy.OnShow")
assert(shield:IsShown())
mock.SetCombat(false)
assert(not shield:IsShown())
mock.held = {}
mock.refused[AXIS] = nil
Stick(0, 0)
mock.Event("PLAYER_ENTERING_WORLD")
H.Closed()
assert(mock.cvars[AXIS] == "0")

-- A launch in combat while another UI has the input is lost from the start:
-- nothing is drawn or picked, the stick setting is off while the ring holds its
-- buttons, and B, the same launcher, Menu or the end of the fight gives back
-- the buttons and the player's value.
local CLOSE = "CLICK DeckCenteredWheelClose:LeftButton"
local releases = {
    B = function() mock.Tap("PAD2") end,
    launcher = function() H.Open("A") end,
    view = function() mock.Tap(MENU[1]) end,
    menu = function() mock.Tap(MENU[2]) end,
    ["fight end"] = function() mock.SetCombat(false) end,
}
for _, own in ipairs({ "0", "1" }) do
    for name, release in pairs(releases) do
        mock.cvars[AXIS], mock.writes = own, {}
        Stick(0, 0)
        mock.SetCombat(true)
        mock.Engine(H.blocker.Show, H.blocker)
        H.Open("A")
        local function Unusable()
            assert(not H.Drawn() and not observer:IsShown(), name .. " drew a rejected wheel")
            for _, direction in ipairs({ { "UP", 0, 1 }, { "RIGHT", 1, 0 } }) do
                for _, length in ipairs({ 1, 0.15 }) do
                    Stick(direction[2] * length, direction[3] * length)
                    mock.Update()
                    mock.Press("PADRSTICK" .. direction[1])
                    mock.Update()
                    Stick(0, 0)
                    mock.Release("PADRSTICK" .. direction[1])
                    for _ = 1, 8 do mock.Update() end
                end
            end
            -- The whole flick between two frames.
            Flick()
            assert(Cast() == "", name .. " picked from a rejected wheel")
            assert(mock.cvars[AXIS] == "0", name)
            for _, write in ipairs(mock.writes) do
                assert(write == AXIS .. "=0" or write == AXIS .. "=1", write)
            end
            assert(DeckCenteredDB.stickSetting == (own == "1" and "1" or nil), name)
            assert(not DeckCenteredWheelShield:IsShown(), "no capture while the setting is off")
        end
        Unusable()
        -- What it holds in the meantime.
        assert(mock.Override("PAD2") == CLOSE and mock.Override(MENU[1]) == CLOSE
            and mock.Override(MENU[2]) == CLOSE and mock.Override("PADRSHOULDER"))
        -- A further blocker changes nothing, and closing them revives nothing.
        H.Trigger("MenuProxy.OnShow")
        ns.ClaimInput("window")
        mock.Engine(H.blocker.Hide, H.blocker)
        H.Trigger("Gamepad.RefreshFrameFocus")
        for _ = 1, 8 do mock.Update() end
        Unusable()

        release()
        H.Closed()
        assert(Menu(MENU[1]) and Menu(MENU[2]) and mock.cvars[AXIS] == own, name)
        assert(DeckCenteredDB.stickSetting == nil and not DeckCenteredWheelShield:IsShown())

        -- The next launch is an ordinary one.
        Stick(0, 0)
        H.Open("A")
        assert(H.Drawn() and mock.cvars[AXIS] == "1")
        assert(mock.Override("PAD2") == CLOSE and mock.Override("PADRSHOULDER"), "taken at once")
        Press()
        Release()
        assert(Cast() == "1", name)
        H.Closed()
        assert(mock.cvars[AXIS] == own)
        mock.SetCombat(false)
    end

    -- Outside combat a rejected launch keeps nothing, also into a fight.
    mock.cvars[AXIS], mock.writes = own, {}
    mock.Engine(H.blocker.Show, H.blocker)
    H.Open("A")
    H.Closed()
    assert(Menu(MENU[1]) and Menu(MENU[2]) and #mock.writes == 0 and mock.cvars[AXIS] == own)
    mock.SetCombat(true)
    for _ = 1, 8 do mock.Update() end
    H.Closed()
    mock.Engine(H.blocker.Hide, H.blocker)
    mock.SetCombat(false)
    H.Closed()
    assert(#mock.writes == 0)
end
mock.cvars[AXIS] = "0"

-- A player who keeps the setting on: the first B press works at once, nothing
-- can be picked, and the setting is on again afterwards.
for _, how in ipairs({ "rejected", "lost" }) do
    mock.cvars[AXIS], mock.writes = "1", {}
    Stick(0, 0)
    mock.SetCombat(true)
    if how == "rejected" then
        mock.Engine(H.blocker.Show, H.blocker)
        H.Open("A")
    else
        H.Open("A")
        Press()
        H.Trigger("MenuProxy.OnShow")
        LateRelease()
        Stick(0, 0)
        for _ = 1, 3 do mock.Update() end
    end
    Flick()
    assert(Cast() == "" and mock.cvars[AXIS] == "0" and not shield:IsShown(), how)
    mock.Tap("PAD2")
    H.Closed()
    assert(mock.cvars[AXIS] == "1" and DeckCenteredDB.stickSetting == nil, how)
    mock.Engine(H.blocker.Hide, H.blocker)
    mock.SetCombat(false)

    -- A logout or reload with the lost ring still up gives it back too.
    mock.SetCombat(true)
    mock.Engine(H.blocker.Show, H.blocker)
    H.Open("A")
    mock.Event("PLAYER_LOGOUT")
    assert(mock.cvars[AXIS] == "1" and DeckCenteredDB.stickSetting == nil, how)
    mock.Tap("PAD2")
    mock.cvars[AXIS], DeckCenteredDB.stickSetting = "0", "1"
    mock.Event("PLAYER_LOGIN")
    assert(mock.cvars[AXIS] == "1" and DeckCenteredDB.stickSetting == nil, how)
    mock.Engine(H.blocker.Hide, H.blocker)
    mock.SetCombat(false)
end
-- An exit in combat with a visible wheel writes the player's value last.
mock.cvars[AXIS] = "1"
mock.SetCombat(true)
H.Open("A")
mock.Event("PLAYER_LOGOUT")
assert(mock.cvars[AXIS] == "1" and DeckCenteredDB.stickSetting == nil)
mock.Tap("PAD2")
mock.SetCombat(false)
H.Closed()

-- The accepted limit: a button held at open or at combat start is taken by the
-- ring's tick, so a press faster than that still reaches gameplay. For Menu,
-- Blizzard's wheel opens and ours turns invisible and cannot pick.
for _, own in ipairs({ "0", "1" }) do
    mock.cvars[AXIS] = own
    Stick(0, 0)
    mock.SetCombat(true)
    mock.held.PADRSHOULDER = true
    H.Open("A")
    mock.Release("PADRSHOULDER")
    mock.Tap("PADRSHOULDER")
    assert(ring:GetAttribute("page") == 1, "gameplay had the fast press")
    mock.Tick()
    mock.Tap("PADRSHOULDER")
    assert(ring:GetAttribute("page") == 2)
    mock.Tap("PAD2")
    mock.SetCombat(false)

    H.Open("A")
    mock.held[MENU[1]] = true
    mock.SetCombat(true)
    mock.held[MENU[1]] = nil
    assert(GetBindingAction(MENU[1]) == "OPENRADIAL", "not taken before the tick")
    H.Trigger("Gamepad.ShowMainMenu")
    assert(not H.Drawn() and mock.cvars[AXIS] == "0")
    mock.Tick()
    Flick()
    assert(Cast() == "")
    mock.Tap("PAD2")
    H.Closed()
    assert(mock.cvars[AXIS] == own)
    mock.SetCombat(false)
end
mock.cvars[AXIS] = "0"

-- A direction held as the wheel is lost: its key-up may arrive late, from
-- inside the setting change, a frame later or never. A protected spell is
-- never cast, whether the game takes the write or not.
local set = C_CVar.SetCVar
for _, own in ipairs({ "0", "1" }) do
    for _, write in ipairs({ "accepted", "refused" }) do
        for _, keyUp in ipairs({ "inside the change", "next frame", "after a long frame", "late",
            "much later", "never" }) do
            local case = ("%s, %s, own %s"):format(write, keyUp, own)
            mock.cvars[AXIS] = own
            Stick(0, 0)
            mock.SetCombat(true)
            H.Open("A")
            Press()
            local sent
            if keyUp == "inside the change" then
                -- The game releases the key while the addon is still writing.
                C_CVar.SetCVar = function(name, value)
                    local result = set(name, value)
                    if not sent then
                        sent = true
                        LateRelease()
                        assert(Cast() == "", "cast from inside the change: " .. case)
                    end
                    return result
                end
            end
            mock.refused[AXIS] = write == "refused" or nil
            H.Trigger("MenuProxy.OnShow")
            C_CVar.SetCVar = set
            assert(write == "refused" or mock.cvars[AXIS] == "0", case)
            if keyUp == "inside the change" then
                assert(sent, case)
            else
                assert(shield:IsShown(), "not captured: " .. case)
                if keyUp == "late" or keyUp == "much later" then
                    Stick(0, 0)
                    Update(keyUp == "late" and 0.3 or 1.2)
                elseif keyUp == "next frame" then
                    mock.Update()
                elseif keyUp == "after a long frame" then
                    -- One long frame, in which only one secure tick runs.
                    Stick(0, 0)
                    mock.Update(0.55)
                end
                if keyUp ~= "never" then
                    LateRelease()
                end
            end
            assert(Cast() == "", "an invisible wheel cast: " .. case)
            Stick(0, 0)
            mock.held = {}
            Update(0.6)
            assert(not shield:IsShown(), "the buttons stay taken: " .. case)
            mock.Tap("PAD2")
            H.Closed()
            mock.refused[AXIS] = nil
            mock.SetCombat(false)
            assert(mock.cvars[AXIS] == own, case)
        end
    end
end

-- However long the ticks take, the armed ring stays shielded; a pad that goes
-- away disarms it at the next one.
mock.cvars[AXIS] = "0"
for _, ending in ipairs({ "release", "disconnect" }) do
    mock.SetCombat(true)
    H.Open("A")
    Press()
    H.Trigger("MenuProxy.OnShow")
    local tick = mock.Tick
    mock.Tick = function() end
    Stick(0, 0)
    for _ = 1, 5 do mock.Update(1) end
    assert(shield:IsShown())
    if ending == "release" then
        LateRelease()
        assert(shield:IsShown() and Cast() == "")
        Stick(0, 0)
        mock.Tick = tick
        mock.Update()
        mock.Update()
    else
        mock.pad = false
        mock.Event("GAME_PAD_DISCONNECTED")
        assert(shield:IsShown())
        mock.Tick = tick
        mock.Update()
        assert(not shield:IsShown(), "no pad to read disarms at once")
        mock.pad = true
        LateRelease()
        assert(Cast() == "")
    end
    assert(not shield:IsShown(), ending)
    mock.held = {}
    mock.Tap("PAD2")
    H.Closed()
    mock.SetCombat(false)
end

-- The ring disarms after two ticks with the stick centered, not after one.
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    local tick = mock.Tick
    mock.Tick = function() end
    H.Open("A")
    Press()
    Stick(0, 0.15)
    tick()
    Stick(0, 0.9)
    tick()
    Stick(0, 0.15)
    tick()
    assert(ring:GetAttribute("aimed"), "one centered tick at a time")
    tick()
    for _, name in ipairs({ "aimed", "sticky", "held1" }) do
        assert(not ring:GetAttribute(name), name)
    end
    mock.Update()
    assert(not Highlighted("Slot 1"))
    mock.Release("PADRSTICKUP")
    assert(Cast() == "" and ring:IsShown())
    mock.Tick = tick
    -- A quick pick and a slow one each fire once.
    Press()
    Release()
    assert(Cast() == "1")
    H.Open("A")
    Press()
    Update(2)
    Release()
    assert(Cast() == "1")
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
-- A flick faster than the capture can show reaches the button all the same.
mock.held = {}
Stick(0, 0)
Update(0.6)
assert(not shield:IsShown())
Press()
Release()
mock.Update()
assert(calls == 0, "a lost wheel ran its callback")
mock.refused[AXIS] = nil
mock.SetCombat(false)
assert(mock.cvars[AXIS] == "0")
H.Closed()

-- 4.5: opening another wheel replaces the open one, with no pick from it.
Reset()
local picked = 0
local function OpenOrdinary()
    assert(DeckCentered:OpenWheel({ version = 1, title = "Ordinary", groups = { { title = "Group",
        entries = { { title = "Plain", icon = 1, activate = function() picked = picked + 1 end } } } } }))
end
local windows = 0
assert(DeckCentered:RegisterWindow({ version = 1, id = "Window", title = "Window", icon = 1,
    open = function() windows = windows + 1 end }))
local function OpenQuick() mock.Macro("DeckCenteredQuickWheel") end
local function Drawing()
    local which = {}
    if H.Shown("Plain") then which[#which + 1] = "ordinary" end
    if H.Shown("Slot 1") then which[#which + 1] = "A" end
    if H.Shown("Only B") then which[#which + 1] = "B" end
    if H.Shown("Window") then which[#which + 1] = "quick" end
    return table.concat(which, " ")
end
local open = { ordinary = OpenOrdinary, A = function() H.Open("A") end,
    B = function() H.Open("B") end, quick = OpenQuick }
-- Aim at the top entry the way each kind of wheel reads it.
local function Aimed(first)
    if first ~= "ordinary" then
        Press()
    else
        Stick(0, 0)
        mock.Update()
        Stick(0, 1)
        mock.Update()
    end
end
local function LetGo()
    Stick(0, 0.3)
    mock.Release("PADRSTICKUP")
    Stick(0, 0)
    mock.Update()
    mock.Update()
    mock.Update()
end
for first, openFirst in pairs(open) do
    for second, openSecond in pairs(open) do
        -- A launcher cancels its own wheel; that is not a replacement.
        if first ~= second or first == "ordinary" then
            openFirst()
            assert(Drawing() == first, first)
            Aimed(first)
            openSecond()
            assert(Drawing() == second, first .. " then " .. second .. " shows " .. Drawing())
            LetGo()
            assert(Cast() == "" and picked == 0 and windows == 0 and Drawing() == second,
                "a pick from the cancelled wheel: " .. first .. " then " .. second)
            mock.Tap("PAD2")
            H.Closed()
            assert(mock.cvars[AXIS] == "0")
        end
    end
end

-- A replacement opens on its own first page; a request that is not eligible
-- leaves the open wheel alone.
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    H.Open("A")
    mock.Tap("PADRSHOULDER")
    H.Open("B")
    H.Open("A")
    assert(Drawing() == "A" and ring:GetAttribute("page") == 1)
    assert(not DeckCentered:OpenWheel({ version = 1 }))
    if combat then
        assert(not DeckCentered:OpenWheel({ version = 1, title = "No", groups = {
            { title = "Group", entries = {} } } }))
    end
    mock.pad = false
    H.Open("B")
    OpenQuick()
    mock.pad = true
    assert(Drawing() == "A", Drawing())
    Press()
    Release()
    assert(Cast() == "1")
    H.Closed()
end
mock.SetCombat(false)
for _, first in ipairs({ "ordinary", "quick" }) do
    open[first]()
    mock.pad = false
    H.Open("A")
    mock.pad = true
    assert(Drawing() == first, first)
    mock.Tap("PAD2")
    H.Closed()
end

io.write("secure lifecycle: ok\n")
