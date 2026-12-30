-- DeckCentered_Minimap: the game's experience bar gives way to the ring and
-- returns as it was. Simulation only: see tests/lib/minimap_mock.lua.
local function World(options, saved, setup)
    local M = assert(loadfile("tests/lib/minimap_mock.lua"))()
    if setup then setup(M) end
    M.Load(options, saved)
    return M
end

local function Dividers(container)
    local list = {}
    for divider in container.HorizontalDividersPool:EnumerateActive() do list[#list + 1] = divider end
    assert(#list > 0)
    return list
end

-- Experience hidden in this container: bar, frame and tick marks, no input.
local function Hidden(container)
    local bar = container.bars[4]
    assert(bar.alpha == 0, "bar")
    assert(not bar.click and not bar.motion and not bar.ExhaustionTick.click and not bar.ExhaustionTick.motion, "input")
    if container.shownBarIndex == 4 then
        assert(container.BarFrameTexture.alpha == 0, "frame")
        for _, divider in ipairs(Dividers(container)) do assert(divider.alpha == 0, "tick mark") end
    end
end
-- Everything as the game had it.
local function Restored(M)
    for _, container in ipairs(M.containers) do
        local bar = container.bars[4]
        assert(bar.alpha == 1 and bar.click and bar.motion, "bar")
        assert(bar.ExhaustionTick.click and bar.ExhaustionTick.motion, "tick")
        assert(container.BarFrameTexture.alpha == 1, "frame")
    end
    for _, frame in ipairs(M.frames) do
        if frame.parent == M.containers[1] or frame.parent == M.containers[2] then assert(frame.alpha == 1) end
    end
end
-- The frame and tick marks of a container without experience are untouched.
local function Framed(container)
    assert(container.BarFrameTexture.alpha == 1)
    for _, divider in ipairs(Dividers(container)) do assert(divider.alpha == 1) end
end

-- At a login the game's fade ends after the module has hidden the bar, and
-- writes full alpha on everything in the container.
local Login = World({ login = true })
assert(Login.containers[1].shownBarIndex == 4)
Hidden(Login.containers[1])
assert(not Login.BarSeen(4))
-- A fade in that is stopped writes the same.
for _, script in ipairs({ "OnFinished", "OnStop" }) do
    Login.containers[1].bars[4].alpha = 1
    for _, fn in ipairs(Login.containers[1].FadeInAnimation.scripts[script]) do fn() end
    Hidden(Login.containers[1])
end
Login.Switch().set(false)
Restored(Login)

-- A container that faded out is left at no alpha; experience coming back into
-- it must not leave its frame invisible once the ring is off.
local Again = World()
Again.reputation = true
Again.UpdateBars()
Again.reputation = false
Again.UpdateBars()
Hidden(Again.containers[1])
Again.Switch().set(false)
assert(Again.containers[1].bars[4].alpha == 1 and Again.containers[1].BarFrameTexture.alpha == 1, "frame")
for _, divider in ipairs(Dividers(Again.containers[1])) do assert(divider.alpha == 1, "tick mark") end

-- Experience alone: nothing of it is seen, and the containers keep their alpha
-- and place.
local M = World()
local main, second = M.containers[1], M.containers[2]
assert(main.shownBarIndex == 4 and main:IsShown() and main.alpha == 1)
Hidden(main)
Hidden(second)
assert(second.BarFrameTexture.alpha == 1, "no experience there")
assert(not M.BarSeen(4))

-- A tracked reputation takes the main container, experience the second.
M.reputation = true
M.UpdateBars()
assert(main.shownBarIndex == 1 and second.shownBarIndex == 4)
Framed(main)
assert(M.BarSeen(1) and main.bars[1].alpha == 1 and main.bars[1].click and main.bars[1].motion)
Hidden(second)
assert(not M.BarSeen(4))
M.reputation = false
M.UpdateBars()
assert(main.shownBarIndex == 4 and second.shownBarIndex == -1 and not M.BarSeen(1))
Hidden(main)
assert(second.BarFrameTexture.alpha == 1)

-- New tick marks after a resize are treated the same, on both kinds.
M.UpdateBars(20)
Hidden(main)
M.UpdateBars(5)
Hidden(main)
M.reputation = true
M.UpdateBars(20)
Framed(main)
Hidden(second)

-- The game may switch a container's bar without renewing its tick marks, as
-- SetShownBar does on a container that is not visible. The frame and tick
-- marks follow the switch all the same.
M = World()
main = M.containers[1]
local function Switch(index)
    main.pending = index
    main:ApplyPendingBarToShow()
end
Switch(1)
assert(main.shownBarIndex == 1)
Framed(main)
Switch(4)
Hidden(main)

-- Whatever was found comes back, not a fixed value.
local function Custom(m)
    local load = m.Load
    m.Load = function(options, saved)
        options = options or {}
        options.remove = function(world)
            local container = world.containers[1]
            container.bars[4].alpha, container.bars[4].click = 0.4, false
            container.bars[4].ExhaustionTick.motion = false
            container.BarFrameTexture.alpha = 0.7
            for _, divider in ipairs(Dividers(container)) do divider.alpha = 0.6 end
        end
        return load(options, saved)
    end
end
M = World(nil, nil, Custom)
Hidden(M.containers[1])
M.Switch().set(false)
local bar = M.containers[1].bars[4]
assert(bar.alpha == 0.4 and not bar.click and bar.motion)
assert(bar.ExhaustionTick.click and not bar.ExhaustionTick.motion)
assert(M.containers[1].BarFrameTexture.alpha == 0.7)
for _, divider in ipairs(Dividers(M.containers[1])) do assert(divider.alpha == 0.6) end

-- The ring's visibility and Edit Mode drive it.
local function Cycle(off, on, check)
    local W = World()
    Hidden(W.containers[1])
    off(W)
    ;(check or Restored)(W)
    on(W)
    Hidden(W.containers[1])
    Hidden(W.containers[2])
end
Cycle(function(m) m.Switch().set(false) end, function(m) m.Switch().set(true) end)
Cycle(function(m) m.holder:Hide() assert(m.BarSeen(4)) end, function(m) m.holder:Show() end)
Cycle(function(m) m.EditMode(true) assert(m.BarSeen(4) and m.Ring().frame:IsVisible()) end,
    function(m) m.EditMode(false) end)
Cycle(function(m)
    m.level = 60
    m.Fire("PLAYER_MAX_LEVEL_UPDATE", "player")
    m.UpdateBars()
end, function(m)
    m.level = 10
    m.UpdateBars()
    m.Fire("PLAYER_MAX_LEVEL_UPDATE", "player")
end, function(m)
    -- The game faded its containers out; only the input is ours to give back.
    for _, container in ipairs(m.containers) do
        local bar = container.bars[4]
        assert(container.shownBarIndex == -1 and bar.click and bar.motion and bar.ExhaustionTick.click)
    end
end)
-- Off with the switch, the bar stays through the game's own changes.
M = World(nil, { enabled = false })
Restored(M)
M.reputation = true
M.UpdateBars(20)
M.EditMode(true)
M.EditMode(false)
Restored(M)

-- A protected bar keeps its input in combat; after it, the latest state counts
-- and is written once.
local function Protected(m)
    local load = m.Load
    m.Load = function(options, saved)
        return load({ remove = function(world)
            for _, container in ipairs(world.containers) do
                container.bars[4].protected = true
                container.bars[4].ExhaustionTick.protected = true
            end
        end }, saved)
    end
end
M = World(nil, nil, Protected)
Hidden(M.containers[1])
M.Combat(true)
M.Switch().set(false)
bar = M.containers[1].bars[4]
assert(bar.alpha == 1 and not bar.click and not bar.motion, "alpha at once, input later")
M.Switch().set(true)
M.Switch().set(false)
local changes = M.mouseChanges
M.Combat(false)
Restored(M)
-- Two calls for each of the two bars and their ticks.
assert(M.mouseChanges - changes == 8, M.mouseChanges - changes)
M.Fire("PLAYER_REGEN_ENABLED")
assert(M.mouseChanges - changes == 8)
-- Back and forth within one fight writes nothing.
M.Combat(true)
M.Switch().set(true)
assert(M.containers[1].bars[4].click, "waits")
M.Switch().set(false)
changes = M.mouseChanges
M.Combat(false)
assert(M.mouseChanges == changes)
M.Combat(true)
M.Switch().set(true)
M.Combat(false)
Hidden(M.containers[1])
-- A bar that is not protected changes at once, also in combat.
M = World()
M.Combat(true)
M.Switch().set(false)
Restored(M)
M.Switch().set(true)
Hidden(M.containers[1])

-- With a part missing, the ring shows and the game's bar is left alone.
local function Untouched(remove)
    local W = assert(loadfile("tests/lib/minimap_mock.lua"))()
    local snapshot
    W.Load({ remove = function(world)
        remove(world)
        snapshot = {}
        for _, frame in ipairs(world.frames) do snapshot[frame] = { frame.alpha, frame.click, frame.motion } end
    end })
    assert(W.Ring().frame:IsVisible())
    W.UpdateBars(20)
    W.EditMode(true)
    W.EditMode(false)
    for frame, had in pairs(snapshot) do
        assert(frame.alpha == had[1] and frame.click == had[2] and frame.motion == had[3], "touched")
    end
    assert(W.mouseChanges == 0)
end
local function Without(field)
    return function(world) world.containers[2][field] = nil end
end
Untouched(function() MainStatusTrackingBarContainer = nil end)
Untouched(function() SecondaryStatusTrackingBarContainer = nil end)
Untouched(Without("bars"))
Untouched(function(world) world.containers[2].bars[4] = nil end)
Untouched(function(world) world.containers[1].bars[4].ExhaustionTick = nil end)
Untouched(Without("BarFrameTexture"))
Untouched(Without("HorizontalDividersPool"))
Untouched(function(world) world.containers[1].HorizontalDividersPool.EnumerateActive = nil end)
Untouched(Without("ApplyPendingBarToShow"))
Untouched(Without("UpdateDividers"))
Untouched(Without("shownBarIndex"))
Untouched(Without("FadeInAnimation"))
Untouched(function() StatusTrackingBarInfo = nil end)
Untouched(function() EventRegistry = nil end)
Untouched(function() hooksecurefunc = nil end)

io.write("minimap game bar: ok\n")
