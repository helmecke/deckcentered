-- DeckCentered_FiveSecondRule: how the marker looks and moves, and a client
-- that lacks something it needs. Simulation only: see
-- tests/lib/five_second_mock.lua.
local function World(options)
    local M = assert(loadfile("tests/lib/five_second_mock.lua"))()
    return M.Load(options)
end
local function Near(a, b) return a and math.abs(a - b) < 1e-9 end

local M = World()
local before = M.BarState()
local overlay, marker = M.Overlay()
assert(overlay.parent == M.bar and overlay.all == M.bar, "covers the mana bar")
assert(not M.Marker(), "nothing before a spell")

-- Start, middle and end, from the right.
M.Cast(M.Mana())
assert(M.Marker() == 1)
M.Advance(2.5)
assert(Near(M.Marker(), 0.5))
M.Advance(2.4)
assert(Near(M.Marker(), 0.02))
M.Advance(0.1)
assert(not M.Marker() and not overlay:IsShown(), "gone after five seconds")

-- The marker rides the right edge of a fill that empties, so it goes right to left.
local fill = overlay:GetStatusBarTexture()
assert(marker.points.TOP.to == fill and marker.points.TOP.point == "TOPRIGHT")
assert(marker.points.BOTTOM.to == fill and marker.points.BOTTOM.point == "BOTTOMRIGHT")
assert(overlay.color[4] == 0, "the fill itself is unseen")

-- The cast bar's picture, in the bar's height and the picture's proportions.
assert(marker.atlas == "ui-castingbar-pip" and marker.height == 0)
assert(Near(marker.width / M.bar.height, 8 / 20))

-- No mouse input, no script of its own on any frame, nothing else drawn.
assert(overlay.mouse == false and next(overlay.scripts) == nil)
for _, frame in ipairs(M.frames) do assert(not frame.scripts.OnUpdate) end
assert(#overlay.children == 2, "the fill and the marker")
assert(M.BarState() == before, "the mana bar is as it was")

-- Each missing part: no marker, no error, the player frame as before.
local missing = {
    { remove = function() PlayerFrame = nil end },
    { remove = function() PlayerFrame_GetManaBar = nil end },
    { remove = function() PlayerFrame_GetManaBar = function() end end },
    { remove = function() PlayerFrame_ToVehicleArt = nil end },
    { remove = function() PlayerFrame_ToPlayerArt = nil end },
    { remove = function() C_DurationUtil = nil end },
    { remove = function() C_DurationUtil.CreateDuration = nil end },
    { noSetTime = true },
    { noTimerDuration = true },
    { remove = function() C_Spell = nil end },
    { remove = function() C_Spell.GetSpellPowerCost = nil end },
    { remove = function() C_Timer = nil end },
    { remove = function() C_Timer.NewTimer = nil end },
    { remove = function() C_Texture = nil end },
    { remove = function() C_Texture.GetAtlasInfo = nil end },
    { noAtlas = true },
    { remove = function() UnitPowerType = nil end },
    { remove = function() Enum.StatusBarInterpolation = nil end },
    { remove = function() Enum.StatusBarTimerDirection = nil end },
}
for index, options in ipairs(missing) do
    local W = World(options)
    assert(#W.bar.children == 2, "nothing created, case " .. index)
    W.Cast(W.Mana())
    W.Advance(1)
    W.Power(W.ENERGY)
    W.Power(W.MANA)
    assert(not W.Marker() and #W.timers == 0, "case " .. index)
    -- The switch is still there and raises nothing.
    local switch = W.core.providers[1] and W.core.providers[1].controls[1]
    if switch then
        switch.set(false)
        switch.set(true)
    end
end

io.write("five second marker: ok\n")
