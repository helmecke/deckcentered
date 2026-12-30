-- DeckCentered_Minimap: the ring's drawing, when it shows and how it moves.
-- Simulation only: see tests/lib/minimap_mock.lua.
local function World(options, saved, setup)
    local M = assert(loadfile("tests/lib/minimap_mock.lua"))()
    if setup then setup(M) end
    M.Load(options, saved)
    return M
end
local function Near(a, b) return math.abs(a - b) < 1e-9 end
local function Shown(M)
    local ring = M.Ring()
    return ring ~= nil and ring.frame:IsVisible()
end
local function Run(M, seconds)
    for _ = 1, math.ceil(seconds / 0.05) do M.Tick(0.05) end
end
local function Gain(M, amount)
    M.xp = M.xp + amount
    M.Fire("PLAYER_XP_UPDATE", "player")
end

-- A quarter of a level: the fill runs a quarter clockwise from the top, over a
-- dark track, around a child of the minimap that lies below the frame art.
local M = World()
local ring = M.Ring()
assert(Shown(M) and ring.frame.parent == Minimap and ring.frame.strata == "BACKGROUND")
assert(ring.fill.value == 0.25 and ring.rested.value == 0 and not ring.sweep.shown)
for _, bar in ipairs(ring.bars) do
    assert(bar.renderMode == Enum.StatusBarRenderMode.Radial and bar.fill.radialStart == 0.5, "from the top")
    assert(bar.min == 0 and bar.max == 1)
end
assert(ring.track.texture:find("xp%-ring") and ring.track.color[1] < 0.2 and ring.fill.color[1] > 0.9)
assert(ring.rested.level < ring.fill.level and ring.fill.level < ring.sweep.level)
-- Its tip glows steadily on the right-hand side, in the middle of the band.
local glow = ring.glow
assert(glow.shown and glow.alpha < 1)
assert(Near(glow.point[4], 110.5) and Near(glow.point[5], 0), "tip at three o'clock")
assert(not M.Updating(), "still")

-- No part takes input, and the minimap keeps its own.
for _, frame in ipairs(M.frames) do
    local parent = frame
    while parent and parent ~= ring.frame do parent = parent.parent end
    if parent then assert(not frame.click and not frame.motion, frame.kind .. " takes the mouse") end
end
assert(Minimap.click and Minimap.motion)

-- It follows the minimap's size, and hides and returns with it.
assert(ring.frame.width == 230 and ring.frame.height == 230)
Minimap:SetSize(99, 99)
Minimap.scripts.OnSizeChanged(Minimap)
assert(ring.frame.width == 115 and Near(glow.point[4], 55.25) and glow.width == 7)
M.holder:Hide()
assert(not Shown(M))
M.holder:Show()
assert(Shown(M))

-- Rested experience ends where it reaches, at most at the top.
M = World(nil, nil, function(m) m.xp, m.rested = 400, 150 end)
ring = M.Ring()
assert(ring.fill.value == 0.4 and Near(ring.rested.value, 0.55))
assert(ring.rested.color[4] < 1 and ring.rested.color[3] > ring.fill.color[3], "paler")
M.rested = 5000
M.Fire("UPDATE_EXHAUSTION")
assert(ring.rested.value == 1)
M.rested = nil
M.Fire("UPDATE_EXHAUSTION")
assert(ring.rested.value == 0 and ring.fill.value == 0.4)

-- No ring without experience to earn, and it returns at once.
local function Absent(change, undo, event)
    local W = World()
    change(W)
    W.Fire(event)
    assert(not Shown(W) and not W.Updating(), event)
    undo(W)
    W.Fire(event)
    assert(Shown(W) and W.Ring().fill.value == W.xp / W.max and not W.Updating(), "back after " .. event)
    local late = World(nil, nil, change)
    assert(not Shown(late))
end
Absent(function(m) m.level = 60 end, function(m) m.level = 10 end, "PLAYER_MAX_LEVEL_UPDATE")
Absent(function(m) m.xpDisabled = true end, function(m) m.xpDisabled = false end, "DISABLE_XP_GAIN")
Absent(function(m) m.max = 0 end, function(m) m.max = 1000 end, "PLAYER_ENTERING_WORLD")
Absent(function(m) m.banked, m.limit = true, 10 end, function(m) m.banked = false end, "PLAYER_ENTERING_WORLD")
for _, field in ipairs({ "xp", "max", "rested" }) do
    local kept
    Absent(function(m) kept, m[field] = m[field], m.Secret(5) end, function(m) m[field] = kept end,
        "PLAYER_ENTERING_WORLD")
end
-- Banked experience only counts at the limit.
M = World(nil, nil, function(m) m.banked, m.limit = true, 20 end)
assert(Shown(M))

-- Login and reload show the current value at once; events before the world do
-- not draw.
M = World({ loading = true })
assert(M.Ring() and not Shown(M))
Gain(M, 0)
assert(not Shown(M))
M.Fire("PLAYER_ENTERING_WORLD", false, true)
assert(Shown(M) and M.Ring().fill.value == 0.25 and not M.Updating())

-- A gain slides the fill and lights the tip; both end within a second.
M = World()
ring = M.Ring()
glow = ring.glow
local steady, size = glow.alpha, glow.width
Gain(M, 250)
assert(ring.fill.value == 0.25 and M.Updating() and glow.alpha == 1 and glow.width > size, "starts where it was")
M.Tick(0.3)
assert(ring.fill.value > 0.25 and ring.fill.value < 0.5 and glow.alpha == 1)
-- Events that only follow the gain do not cut the slide short.
M.Fire("UPDATE_EXHAUSTION")
M.Fire("UNIT_LEVEL", "player")
M.Fire("PLAYER_XP_UPDATE", "player")
M.Fire("PLAYER_ENTERING_WORLD", false, false)
assert(M.Updating() and ring.fill.value < 0.5)
Run(M, 0.7)
assert(not M.Updating() and ring.fill.value == 0.5 and glow.alpha == steady and glow.width == size)
assert(Near(glow.point[4], 0) and Near(glow.point[5], -110.5), "tip at six o'clock")
-- The rested event that may come first leaves the slide to the XP event.
M.xp, M.rested = 750, 100
M.Fire("UPDATE_EXHAUSTION")
assert(ring.fill.value == 0.5 and Near(ring.rested.value, 0.85))
M.Fire("PLAYER_XP_UPDATE", "player")
assert(M.Updating())
Run(M, 1.05)
assert(ring.fill.value == 0.75 and not M.Updating())

-- Hidden in mid slide, it comes back still and complete.
Gain(M, 100)
M.holder:Hide()
assert(not M.Updating())
Gain(M, 50)
M.holder:Show()
assert(ring.fill.value == 0.9 and not M.Updating() and glow.alpha == steady)

-- A level up, in either event order: one sweep, and the fill starts again from
-- the top.
local function LevelUp(first)
    local W = World(nil, nil, function(m) m.xp = 900 end)
    local r = W.Ring()
    local function Level() W.level = 11 W.Fire("PLAYER_LEVEL_UP", 11) end
    local function Experience() W.xp, W.max = 100, 2000 W.Fire("PLAYER_XP_UPDATE", "player") end
    local starts, sweeping = 0, false
    local function Watch()
        if r.sweep.shown and (not sweeping or r.sweep.value == 0) then starts = starts + 1 end
        sweeping = r.sweep.shown
    end
    if first == "level" then Level() Watch() W.Tick(0.05) Watch() Experience()
    else Experience() Level() end
    Watch()
    assert(r.fill.value == 0, "from the top")
    assert(r.sweep.shown and r.sweep.blend == nil and r.sweep.fill.blend == "ADD")
    W.Tick(0.4)
    Watch()
    assert(r.sweep.value > 0.4 and r.sweep.value < 0.6 and r.sweep.alpha == 1)
    assert(r.fill.value > 0 and r.fill.value <= 0.05)
    for _ = 1, 20 do
        W.Tick(0.05)
        Watch()
    end
    assert(starts == 1, "sweeps: " .. starts)
    assert(not r.sweep.shown and not W.Updating() and r.fill.value == 0.05)
end
LevelUp("level")
LevelUp("experience")

-- A level up that reaches the maximum brings no sweep, even while UnitLevel is
-- still behind, and the ring goes.
M = World(nil, nil, function(m) m.level = 59 end)
M.Fire("PLAYER_LEVEL_UP", 60)
assert(not M.Ring().sweep.shown)
M.level = 60
M.Fire("UNIT_LEVEL", "player")
assert(not Shown(M) and not M.Updating())

-- Each thing the ring needs: without it there is no ring and no error.
for name, remove in pairs({
    minimap = function() Minimap = nil end,
    renderEnum = function() Enum.StatusBarRenderMode = nil end,
    radialMode = function() Enum.StatusBarRenderMode.Radial = nil end,
    gameRules = function() GameRulesUtil = nil end,
    canShow = function() GameRulesUtil.CanShowExperienceBar = nil end,
    maxLevel = function() GameRulesUtil.GetEffectiveMaxLevelForPlayer = nil end,
    unitXP = function() UnitXP = nil end,
    unitXPMax = function() UnitXPMax = nil end,
    exhaustion = function() GetXPExhaustion = nil end,
    renderMode = "noRenderMode",
    radialOffset = "noRadialOffset",
    pictures = "noArt",
}) do
    local options = type(remove) == "string" and { [remove] = true } or { remove = remove }
    local ok, W = pcall(World, options)
    assert(ok, name .. ": " .. tostring(W))
    for _, child in ipairs(W.minimap.children) do assert(child.strata ~= "BACKGROUND", name .. ": a ring") end
    W.Fire("PLAYER_XP_UPDATE", "player")
    assert(W.BarSeen(W.EXPERIENCE), name .. ": the game's bar stays")
end

io.write("minimap ring: ok\n")
