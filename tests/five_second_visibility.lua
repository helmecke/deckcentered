-- DeckCentered_FiveSecondRule: the marker shows only on the player's own mana,
-- and the five seconds run on unseen. Simulation only: see
-- tests/lib/five_second_mock.lua.
local function World()
    local M = assert(loadfile("tests/lib/five_second_mock.lua"))()
    return M.Load()
end
local function Near(a, b) return a and math.abs(a - b) < 1e-9 end

-- The shift costs mana itself, in either order of the two events.
for _, costFirst in ipairs({ false, true }) do
    local M = World()
    if costFirst then M.Cast(M.Mana()) end
    M.Power(M.ENERGY)
    if not costFirst then M.Cast(M.Mana()) end
    assert(not M.Marker(), "not in cat form")
    M.Advance(1)
    M.Cast({ { type = M.ENERGY, cost = 40 } })
    assert(not M.Marker())
    M.Advance(2)
    M.Power(M.MANA)
    assert(Near(M.Marker(), 0.4), "two fifths left")
    M.Advance(2)
    assert(not M.Marker())
end

-- Left after the pause, and bear form.
local M = World()
M.Cast(M.Mana())
M.Power(M.RAGE)
M.Advance(6)
M.Power(M.MANA)
assert(not M.Marker())

-- Another unit's power type is none of ours.
M = World()
M.Cast(M.Mana())
M.power = M.ENERGY
M.Fire("UNIT_DISPLAYPOWER", "target")
assert(M.Marker())

-- A vehicle in the player frame, and back within the five seconds. A vehicle
-- has mana of its own, so the power type alone would not tell.
M = World()
M.Cast(M.Mana())
M.Advance(1)
M.Vehicle(true)
assert(not M.Marker())
M.Cast(M.Mana())
assert(not M.Marker(), "not while the frame shows the vehicle")
M.Advance(2)
M.Vehicle(false)
assert(Near(M.Marker(), 0.6))
M.Vehicle(true)
M.Advance(4)
M.Vehicle(false)
assert(not M.Marker())

-- A loading screen keeps the time.
M = World()
M.Cast(M.Mana())
M.Advance(2)
M.Fire("PLAYER_ENTERING_WORLD", false, false)
assert(Near(M.Marker(), 0.6))

-- A warrior or rogue sees nothing.
for _, power in ipairs({ 1, 3 }) do
    M = World()
    M.Power(power)
    M.Cast({ { type = power, cost = 20 } })
    M.Cast({})
    assert(not M.Marker() and #M.timers == 0)
end

io.write("five second visibility: ok\n")
