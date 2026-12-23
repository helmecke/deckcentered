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

io.write("secure lifecycle: ok\n")
