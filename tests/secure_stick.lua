-- The stick-as-buttons setting: on only while a combat-safe wheel is open.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock = H.mock
H.Load()
local AXIS = "GamePadStickAxisButtons"
local function Value() return mock.cvars[AXIS] end

assert(DeckCentered:RegisterWheel(H.Spec("A", { { title = "One", icon = 1, activate = function() end } })))
assert(Value() == "0" and #mock.writes == 0)

for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    for _, close in ipairs({ function() mock.Tap("PAD2") end, function() H.Open("A") end }) do
        H.Open("A")
        assert(Value() == "1" and DeckCenteredDB.stickSetting == "0")
        close()
        H.Closed()
        assert(Value() == "0" and DeckCenteredDB.stickSetting == nil)
    end
end
for _, write in ipairs(mock.writes) do
    assert(write:find(AXIS, 1, true), "only the stick setting changes: " .. write)
end
mock.SetCombat(false)

-- The player's own "on" stays on and is never written.
mock.cvars[AXIS], mock.writes = "1", {}
H.Open("A")
mock.Tap("PAD2")
assert(Value() == "1" and #mock.writes == 0 and DeckCenteredDB.stickSetting == nil)
mock.cvars[AXIS] = "0"

-- A refused switch leaves nothing to restore, and the wheel still closes.
mock.refused[AXIS] = true
H.Open("A")
assert(H.ring:IsShown() and Value() == "0" and DeckCenteredDB.stickSetting == nil)
mock.Tap("PAD2")
H.Closed()
mock.refused[AXIS] = nil

-- A refused restore is retried when the fight ends.
mock.SetCombat(true)
H.Open("A")
mock.refused[AXIS] = true
mock.Tap("PAD2")
assert(Value() == "1" and DeckCenteredDB.stickSetting == "0")
mock.refused[AXIS] = nil
mock.SetCombat(false)
assert(Value() == "0" and DeckCenteredDB.stickSetting == nil)

-- A second open while the restore is outstanding keeps the original value.
H.Open("A")
mock.refused[AXIS] = true
mock.Tap("PAD2")
mock.refused[AXIS] = nil
H.Open("A")
assert(DeckCenteredDB.stickSetting == "0")
mock.Tap("PAD2")
assert(Value() == "0" and DeckCenteredDB.stickSetting == nil)

-- A reload or crash with the wheel open is repaired at the next login.
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD" }) do
    mock.cvars[AXIS], DeckCenteredDB.stickSetting = "1", "0"
    mock.Event(event)
    assert(Value() == "0" and DeckCenteredDB.stickSetting == nil, event)
end
-- Logging out with the wheel open restores it too.
H.Open("A")
mock.Event("PLAYER_LOGOUT")
assert(Value() == "0" and DeckCenteredDB.stickSetting == nil)

io.write("secure stick setting: ok\n")
