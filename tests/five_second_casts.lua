-- DeckCentered_FiveSecondRule: which casts start the marker. Simulation only:
-- see tests/lib/five_second_mock.lua.
local function World()
    local M = assert(loadfile("tests/lib/five_second_mock.lua"))()
    return M.Load()
end
local function Near(a, b) return a and math.abs(a - b) < 1e-9 end

-- A mana cost starts it, and again from the right with the full five seconds:
-- the first five seconds' end does not end the second.
local M = World()
M.Cast(M.Mana())
M.Advance(3)
M.Cast(M.Mana())
assert(M.Marker() == 1)
M.Advance(2.5)
assert(Near(M.Marker(), 0.5), "past the first one's end")
M.Advance(2.4)
assert(M.Marker())
M.Advance(0.1)
assert(not M.Marker())

-- What leaves a moving marker alone, and starts none by itself.
local others = {
    function(W) W.Cast(W.Mana(0)) end,
    function(W) W.Cast({}) end,
    function(W) W.Cast(nil) end,
    function(W) W.Cast({ { type = W.RAGE, cost = 15 } }) end,
    function(W) W.Cast({ { type = W.ENERGY, cost = 40 } }) end,
    function(W) W.Cast(W.Mana(), "party1") end,
    function(W) W.Cast(W.Mana(), "pet") end,
    -- An interrupted cast reports no success.
    function(W)
        W.spells[1] = W.Mana()
        for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED",
            "UNIT_SPELLCAST_STOP" }) do
            W.Fire(event, "player", "Cast-1", 1)
        end
    end,
}
for index, act in ipairs(others) do
    M = World()
    act(M)
    assert(not M.Marker(), "starts none, case " .. index)
    M.Cast(M.Mana())
    M.Advance(2)
    act(M)
    assert(Near(M.Marker(), 0.6), "unchanged, case " .. index)
    M.Advance(3)
    assert(not M.Marker(), "ends in time, case " .. index)
end

-- One entry of several is enough.
M = World()
M.Cast({ { type = M.ENERGY, cost = 40 }, { type = M.MANA, cost = 55 } })
assert(M.Marker() == 1)

-- A secret cost of mana counts, as in combat.
M = World()
M.Cast(M.Mana(M.Secret()))
assert(M.Marker() == 1)

-- A secret spell, cost type or cost list starts nothing and raises nothing.
M = World()
M.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", M.Secret(), M.Secret())
M.Cast({ { type = M.Secret(), cost = 100 } })
M.Cast({ { type = M.Secret(), cost = M.Secret() } })
M.Cast(M.Secret())
assert(not M.Marker() and #M.timers == 0)

io.write("five second casts: ok\n")
