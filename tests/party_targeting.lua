-- DeckCentered_PartyFrames and Blizzard's D-pad party targeting: suppression,
-- restoration, navigation and combat. Simulation only: the mock follows
-- Forever's grid navigation, see tests/lib/party_frames_mock.lua.
local function World(options, saved)
    DeckPartyFramesDB = saved
    local M = assert(loadfile("tests/lib/party_frames_mock.lua"))()
    M.Load(options)
    return M
end
-- A party of `count` others, sorted as Blizzard sorts it.
local function Party(M, count, pets, members)
    for i = 1, 4 do M.units["party" .. i] = nil end
    local order = { "player" }
    for i = 1, count do
        M.Join("party" .. i)
        order[#order + 1] = "party" .. i
    end
    M.Sort(members or order, pets)
    M.Roster()
end
local function Legends()
    GroupTargeting.targetingActiveDPadFooter:RefreshInputLegend()
    RaidTargetingFreeSelection.raidTargetingFooter:RefreshInputLegend()
    return GroupTargeting.targetingActiveDPadFooter.inputLegend,
        RaidTargetingFreeSelection.raidTargetingFooter.inputLegend
end
-- Every value the module may touch.
local function State(M)
    local state = {}
    local function Add(name, region)
        state[#state + 1] = ("%s alpha=%s click=%s motion=%s ignore=%s anchor=%s"):format(name,
            region.alpha, tostring(region.click), tostring(region.motion),
            tostring(region.ignoreParentAlpha), tostring(M.anchors[region] ~= nil))
    end
    Add("frame", M.compact)
    Add("title", M.compact.title)
    Add("pointer", SmartNavigation.Pointer)
    for _, list in ipairs({ M.compact.memberUnitFrames, M.compact.petUnitFrames }) do
        for i, button in ipairs(list) do
            Add("button" .. i, button)
            Add("highlight" .. i, button.selectionHighlight)
            Add("ready" .. i, button.readyCheckIcon)
            Add("icon" .. i, button.readyCheckIcon.Icon)
            Add("status" .. i, button.centerStatusIcon)
        end
    end
    local a, b = GroupTargeting.targetingActiveDPadFooter.inputLegend,
        RaidTargetingFreeSelection.raidTargetingFooter.inputLegend
    if a then Add("prompts", a) Add("raidPrompts", b) end
    return table.concat(state, "\n")
end
local function Same(M, before, why)
    local now = State(M)
    assert(now == before, why .. "\n" .. now)
end
local function Classic()
    return DeckPartyFramesContainer:IsShown() and DeckPartyFrame1:IsVisible()
end

-- The untouched client, for comparison.
local M = World(nil, { enabled = false })
Party(M, 2)
Legends()
local native = State(M)
local function Untouched(world, why)
    Same(world, native, why)
    assert(not DeckPartyFramesContainer:IsShown(), why)
end

M = World(nil, { enabled = false })
Party(M, 2)
Legends()
Untouched(M, "switched off")

local function Suppressed(world)
    local frame = world.compact
    assert(frame.alpha == 0 and not frame.click and not frame.title.click and frame:IsShown())
    for _, list in ipairs({ frame.memberUnitFrames, frame.petUnitFrames }) do
        for _, button in ipairs(list) do
            assert(not button.click and not button.motion and not button.centerStatusIcon.click)
            assert(button.selectionHighlight.alpha == 0 and button.readyCheckIcon.alpha == 0
                and button.readyCheckIcon.Icon.alpha == 0)
        end
    end
end

-- Active: invisible, deaf to the mouse, prompts kept; also after Blizzard sets
-- its buttons up again. Every activation input restores all of it.
M = World()
Party(M, 2)
local prompts, raidPrompts = Legends()
assert(Classic())
Suppressed(M)
assert(prompts.ignoreParentAlpha and raidPrompts.ignoreParentAlpha)
CompactUnitFrame_SetUpFrame(M.compact.memberUnitFrames[2])
Suppressed(M)
M.Event("GROUP_ROSTER_UPDATE")
M.Event("GROUP_ROSTER_UPDATE")
local row = M.Row("Classic party frames")
local inputs = {
    switch = { function() M.ns.ActivateSetting(row) end, function() M.ns.ActivateSetting(row) end },
    gamepad = { function() M.gamepad = false M.Event("INPUT_DEVICE_INTERFACE_TRANSITION") end,
        function() M.gamepad = true M.Event("INPUT_DEVICE_INTERFACE_TRANSITION") end },
    editMode = { function() M.EditMode(true) end, function() M.EditMode(false) end },
    raid = { function() M.raid = true M.Roster() end, function() M.raid = false M.Roster() end },
    hover = { function() M.cvars.GamepadRaidTargetingHoverMode = true
            M.Event("CVAR_UPDATE", "GamepadRaidTargetingHoverMode", "1") end,
        function() M.cvars.GamepadRaidTargetingHoverMode = false
            M.Event("CVAR_UPDATE", "GamepadRaidTargetingHoverMode", "0") end },
}
for name, input in pairs(inputs) do
    input[1]()
    Untouched(M, name)
    input[2]()
    assert(Classic(), name)
    Suppressed(M)

    -- In combat nothing changes; the latest value applies once, afterwards.
    M.combat = true
    local held = State(M)
    input[1]()
    if name ~= "editMode" and name ~= "raid" then Same(M, held, name .. " in combat") end
    M.combat = false
    M.Event("PLAYER_REGEN_ENABLED")
    Untouched(M, name .. " after combat")
    M.combat = true
    input[2]()
    M.combat = false
    M.Event("PLAYER_REGEN_ENABLED")
    assert(Classic(), name .. " back after combat")
    Suppressed(M)
    -- Changed and changed back within one fight: nothing to do.
    M.combat = true
    input[1]()
    input[2]()
    M.combat = false
    M.Event("PLAYER_REGEN_ENABLED")
    assert(Classic(), name)
    Suppressed(M)
end
-- The layout switched during a fight.
M.combat = true
M.ns.ActivateSetting(M.Row("Party frames in a column"))
assert(DeckPartyFrame2.points[1][4] == 642)
M.combat = false
M.Event("PLAYER_REGEN_ENABLED")
assert(DeckPartyFrame2.points[1][4] == 24)

-- Missing pieces leave Blizzard's frames alone, without an error.
for _, name in ipairs({ "CompactPartyFrame", "GroupTargeting", "RaidTargetingFreeSelection",
    "SmartNavigation", "CompactUnitFrame_SetUnit", "CompactUnitFrame_SetUpFrame" }) do
    local value
    M = World({ before = function() value, _G[name] = _G[name], nil end })
    M.Event("GROUP_ROSTER_UPDATE")
    assert(not DeckPartyFramesContainer:IsShown() and M.compact.alpha == 1 and M.compact.click, name)
    assert(next(M.anchors) == nil and #M.errors == 0, name)
end
for _, path in ipairs({ { "GroupTargeting", "targetingActiveDPadFooter" },
    { "RaidTargetingFreeSelection", "raidTargetingFooter" }, { "SmartNavigation", "Pointer" },
    { "SmartNavigation", "SelectButton" }, { "CompactPartyFrame", "petUnitFrames" } }) do
    M = World({ before = function() _G[path[1]][path[2]] = nil end })
    assert(not DeckPartyFramesContainer:IsShown() and M.compact.alpha == 1, path[2])
end

-- Navigation: every unit Blizzard offers, along the axis only, and back again.
local function Walk(world, forward, backward, others, expected)
    world.Targeting("player")
    for _, unit in ipairs(expected) do
        local got = world.Press(forward)
        assert(got == unit, forward .. " reached " .. tostring(got) .. ", expected " .. unit)
        for _, direction in ipairs(others) do
            assert(world.Press(direction) == unit, direction .. " left " .. unit)
        end
        local cursor = unit:find("^party%d$") ~= nil
        assert(world.CursorShown() == cursor, "cursor on " .. unit)
    end
    for i = #expected - 1, 1, -1 do assert(world.Press(backward) == expected[i]) end
    world.Targeting(nil)
    assert(world.CursorShown() and SmartNavigation.Pointer.alpha == 1, "cursor restored")
end
local function Line(vertical)
    local world = World(nil, { vertical = vertical })
    Party(world, 3, { "pet", "partypet1", "partypet3" })
    return world
end
M = Line(false)
Walk(M, "right", "left", { "up", "down" },
    { "party1", "party2", "party3", "pet", "partypet1", "partypet3", "player" })
Walk(M, "left", "right", { "up", "down" },
    { "partypet3", "partypet1", "pet", "party3", "party2", "party1", "player" })
M = Line(true)
Walk(M, "up", "down", { "left", "right" },
    { "party1", "party2", "party3", "pet", "partypet1", "partypet3", "player" })
Walk(M, "down", "up", { "left", "right" },
    { "partypet3", "partypet1", "pet", "party3", "party2", "party1", "player" })

-- Blizzard's own sort order does not decide the order.
M = World()
Party(M, 3, nil, { "party3", "player", "party1", "party2" })
Walk(M, "right", "left", { "up", "down" }, { "party1", "party2", "party3", "player" })
-- Reassigned in a fight: the helpers follow, no secure write happens.
M.combat = true
M.Sort({ "party2", "party3", "player", "party1" })
Walk(M, "right", "left", { "up", "down" }, { "party1", "party2", "party3", "player" })
-- A member leaves and returns during the fight.
M.units.party2 = nil
M.Sort({ "player", "party1", "party3" })
M.Roster()
Walk(M, "right", "left", { "up", "down" }, { "party1", "party3", "player" })
M.Join("party2")
M.Sort({ "player", "party1", "party2", "party3" }, { "partypet2" })
M.Roster()
Walk(M, "right", "left", { "up", "down" }, { "party1", "party2", "party3", "partypet2", "player" })
assert(#M.errors == 0)

-- Without targeting the cursor is left alone, and so are other panels.
M = World()
Party(M, 1)
M.Targeting("player")
assert(not M.CursorShown())
SmartNavigation:SelectButton({})
assert(M.CursorShown(), "another panel's button")

-- A prompt legend created later also stays visible.
M = World()
Party(M, 1)
GroupTargeting.targetingActiveDPadFooter:RefreshInputLegend()
assert(GroupTargeting.targetingActiveDPadFooter.inputLegend.ignoreParentAlpha)

-- No anchors: Blizzard's own buttons must already fit the axis.
local function Unanchored(kind, vertical, count, pets)
    local world = World({ before = function() CreateAnchor = nil end }, { vertical = vertical })
    world.Arrange(kind)
    Party(world, count, pets)
    return world, DeckPartyFramesContainer:IsShown()
end
M, shown = Unanchored("row", false, 3)
assert(shown and next(M.anchors) == nil and M.compact.alpha == 0)
M.Targeting("player")
for _, unit in ipairs({ "party1", "party2", "party3", "player", "party1" }) do
    assert(M.Press("right") == unit and M.Press("up") == unit and M.Press("down") == unit)
    assert(not M.CursorShown(), "no preview without anchors")
end
assert(M.Press("left") == "player")
M.Targeting(nil)
assert(M.CursorShown())
M, shown = Unanchored("up", true, 3, { "pet", "partypet1" })
assert(shown)
M.Targeting("player")
for _, unit in ipairs({ "party1", "party2", "party3", "pet", "partypet1", "player" }) do
    assert(M.Press("up") == unit and M.Press("left") == unit)
end
assert(M.Press("down") == "partypet1")
for _, case in ipairs({ { "column", false }, { "column", true }, { "row", true },
    { "row", false, { "pet" } } }) do
    M, shown = Unanchored(case[1], case[2], 3, case[3])
    assert(not shown and M.compact.alpha == 1 and M.compact.memberUnitFrames[1].click,
        "unfitting " .. case[1])
end
-- Pets appearing in a fight break the line: decided when it ends.
M, shown = Unanchored("row", false, 2)
assert(shown)
M.combat = true
M.Sort({ "player", "party1", "party2" }, { "pet" })
M.Event("UNIT_PET", "player")
assert(Classic())
M.combat = false
M.Event("PLAYER_REGEN_ENABLED")
assert(not DeckPartyFramesContainer:IsShown() and M.compact.alpha == 1)
M.Sort({ "player", "party1", "party2" })
M.Event("UNIT_PET", "player")
assert(Classic())
print("party targeting: suppression, restoration, navigation and combat: ok")
