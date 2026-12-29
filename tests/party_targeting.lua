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
end
-- The alpha a region is drawn with.
local function Drawn(region)
    local alpha = 1
    while region do
        alpha = alpha * region.alpha
        if region.ignoreParentAlpha then break end
        region = region.parent
    end
    return alpha
end
-- Every part of both prompt legends is drawn with this alpha and takes no mouse.
local function Prompts(alpha, why)
    for _, footer in ipairs({ GroupTargeting.targetingActiveDPadFooter,
        RaidTargetingFreeSelection.raidTargetingFooter }) do
        assert(footer.parts and #footer.parts > 0)
        for _, part in ipairs(footer.parts) do
            assert(Drawn(part) == alpha, why .. ": prompt drawn with " .. Drawn(part))
            assert(not part.click and not part.motion, why .. ": prompt takes the mouse")
        end
    end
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
    for name, footer in pairs({ prompts = GroupTargeting and GroupTargeting.targetingActiveDPadFooter,
        raidPrompts = RaidTargetingFreeSelection and RaidTargetingFreeSelection.raidTargetingFooter }) do
        for i = 1, footer.parts and 4 or 0 do Add(name .. i, footer.parts[i]) end
    end
    table.sort(state)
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

-- Active: invisible with its prompts and deaf to the mouse; also after Blizzard
-- sets its buttons up again. Every activation input restores all of it.
M = World()
Party(M, 2)
Legends()
assert(Classic())
Suppressed(M)
Prompts(0, "targeting closed")
M.Targeting("player")
Prompts(0, "targeting open")
assert(M.Press("right") == "party1")
Legends()
Prompts(0, "prompts refreshed during targeting")
M.Targeting(nil)
Prompts(0, "targeting closed again")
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
    Legends()
    Prompts(1, name)
    input[2]()
    assert(Classic(), name)
    Suppressed(M)
    Prompts(0, name .. " back")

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
for _, name in ipairs({ "CompactPartyFrame", "GroupTargeting",
    "SmartNavigation", "CompactUnitFrame_SetUnit", "CompactUnitFrame_SetUpFrame" }) do
    local value
    M = World({ before = function() value, _G[name] = _G[name], nil end })
    M.Event("GROUP_ROSTER_UPDATE")
    assert(not DeckPartyFramesContainer:IsShown() and M.compact.alpha == 1 and M.compact.click, name)
    assert(next(M.anchors) == nil and #M.errors == 0, name)
end
for _, path in ipairs({ { "SmartNavigation", "Pointer" },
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

-- A prompt legend created later is invisible too.
M = World()
Party(M, 1)
assert(not GroupTargeting.targetingActiveDPadFooter.inputLegend)
Legends()
Prompts(0, "created later")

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
-- An open session keeps Blizzard's cached grid, cursor attachment and latched
-- hover mode, so every change waits until it closes.
local function Activate(world, label)
    world.ns.ActivateSetting(world.Row(label))
    world.Timers()
end
-- The cursor stands on a helper that covers the member's classic frame.
local function OnFrame(world, index)
    local proxy, button = world.CursorOn(), _G["DeckPartyFrame" .. index]
    return proxy.points[1][4] == button.points[1][4] and proxy.points[1][5] == button.points[1][5]
end
local function RowSession(world)
    world.Targeting("player")
    assert(world.Press("right") == "party1" and world.Press("right") == "party2")
    assert(world.Press("up") == "party2" and world.CursorShown() and OnFrame(world, 2))
end
local function StillRow(world, why)
    assert(Classic() and DeckPartyFrame2.points[1][4] == 580, why)
    Suppressed(world)
    assert(world.Press("up") == "party2" and world.Press("right") == "party3", why)
    assert(world.CursorShown() and OnFrame(world, 3), why)
    assert(world.Press("left") == "party2" and OnFrame(world, 2), why)
end
local function NowColumn(world)
    assert(Classic() and DeckPartyFrame2.points[1][4] == 24)
    Walk(world, "up", "down", { "left", "right" }, { "party1", "party2", "party3", "player" })
end

-- Row to column during a session, as with the mouse in /dc.
M = World()
Party(M, 3)
RowSession(M)
Activate(M, "Party frames in a column")
StillRow(M, "switched during targeting")
M.Targeting(nil)
NowColumn(M)

-- Switched in a fight that ends while targeting is still open.
M = World()
Party(M, 3)
RowSession(M)
M.combat = true
Activate(M, "Party frames in a column")
M.combat = false
M.Event("PLAYER_REGEN_ENABLED")
StillRow(M, "combat ended during targeting")
M.Targeting(nil)
NowColumn(M)

-- Closed in a fight: applied when it ends.
M = World()
Party(M, 3)
RowSession(M)
Activate(M, "Party frames in a column")
M.combat = true
M.Targeting(nil)
assert(DeckPartyFrame2.points[1][4] == 580)
M.combat = false
M.Event("PLAYER_REGEN_ENABLED")
NowColumn(M)

-- Roster changes during a session, also in a fight. Blizzard keeps targeting
-- open and rebuilds its grid: the order follows the frames as shown, and they
-- are arranged anew only after it closes.
local function Steps(world, key, units)
    for _, unit in ipairs(units) do
        assert(world.Press(key) == unit, key .. " missed " .. unit)
        assert(world.target == unit, "not targeted: " .. unit)
        local index = tonumber(unit:match("^party(%d)$"))
        assert(world.CursorShown() == (index ~= nil), "cursor on " .. unit)
        if index then assert(OnFrame(world, index), "cursor off " .. unit) end
    end
end
for _, fight in ipairs({ false, true }) do
    M = World()
    Party(M, 3)
    RowSession(M)
    local x = DeckPartyFrame3.points[1][4]
    M.combat = fight
    -- The selected member leaves: Blizzard starts over on the first button.
    M.units.party2, M.target = nil, nil
    M.Sort({ "player", "party1", "party3" })
    M.Roster()
    assert(GroupTargeting:IsActive() and M.target == "player" and not M.CursorShown())
    Steps(M, "right", { "party1", "party3", "player" })
    Steps(M, "left", { "party3", "party1" })
    assert(M.Press("up") == "party1" and M.Press("down") == "party1")
    -- They return, and Blizzard sorts differently: the target stays selected.
    M.Join("party2")
    M.Sort({ "party3", "party2", "player", "party1" })
    M.Roster()
    assert(GroupTargeting:IsActive() and M.target == "party1")
    Steps(M, "right", { "party2", "party3", "player", "party1" })
    Steps(M, "left", { "player", "party3", "party2" })
    assert(DeckPartyFrame3.points[1][4] == x, "arranged during targeting")
    M.combat = false
    M.Event("PLAYER_REGEN_ENABLED")
    assert(DeckPartyFrame3.points[1][4] == x, "arranged during targeting")
    M.Targeting(nil)
end
-- Someone who joins during a session is shown past the end and reached there.
M = World()
M.Join("party1")
M.Join("party3")
M.Sort({ "player", "party1", "party3" })
M.Roster()
M.Targeting("player")
M.Join("party2")
M.Sort({ "player", "party1", "party2", "party3" })
M.Roster()
Steps(M, "right", { "party1", "party3", "party2", "player" })
local before = DeckPartyFrame2.points[1][4]
M.Targeting(nil)
assert(DeckPartyFrame2.points[1][4] < before, "back in party order")
M.Targeting("player")
Steps(M, "right", { "party1", "party2", "party3", "player" })

-- Switching off during a session, also in a fight: restored when it closes.
for _, fight in ipairs({ false, true }) do
    M = World()
    Party(M, 3)
    M.Arrange("column")
    RowSession(M)
    M.combat = fight
    Activate(M, "Classic party frames")
    if fight then
        M.combat = false
        M.Event("PLAYER_REGEN_ENABLED")
    end
    StillRow(M, "switched off during targeting")
    M.Targeting(nil)
    assert(not DeckPartyFramesContainer:IsShown() and next(M.anchors) == nil and M.compact.alpha == 1)
    assert(M.compact.memberUnitFrames[2].click and SmartNavigation.Pointer.alpha == 1)
    M.Targeting("player")
    assert(M.Press("down") == "party1" and M.CursorOn() == M.compact.memberUnitFrames[2])
    -- Switched on again during the native session: native until it closes.
    Activate(M, "Classic party frames")
    assert(not DeckPartyFramesContainer:IsShown() and next(M.anchors) == nil)
    assert(M.Press("down") == "party2")
    M.Targeting(nil)
    assert(Classic())
    Suppressed(M)
end

-- Hover targeting is latched for the session, whatever the option says later.
local function Hover(world, on)
    world.cvars.GamepadRaidTargetingHoverMode = on
    world.Event("CVAR_UPDATE", "GamepadRaidTargetingHoverMode", on and "1" or "0")
end
local function Native(world, why)
    assert(not DeckPartyFramesContainer:IsShown() and next(world.anchors) == nil, why)
    assert(world.compact.alpha == 1 and world.compact.memberUnitFrames[2].click, why)
    assert(SmartNavigation.Pointer.alpha == 1, why)
end
-- Applied before the option is turned on, or never applied since login.
for _, atLogin in ipairs({ false, true }) do
    for _, fight in ipairs({ false, true }) do
        M = World({ cvars = { GamepadRaidTargetingHoverMode = atLogin or nil } })
        Party(M, 2)
        M.Arrange("column")
        if not atLogin then Hover(M, true) end
        Native(M, "hover on")
        M.target = nil
        M.Targeting("player")
        M.combat = fight
        Hover(M, false)
        if fight then
            M.combat = false
            M.Event("PLAYER_REGEN_ENABLED")
        end
        Native(M, "hover latched")
        assert(M.Press("down") == "party1" and M.target == nil)
        M.Event("GROUP_ROSTER_UPDATE")
        Native(M, "hover latched after roster change")
        M.Targeting(nil)
        assert(Classic(), "evaluated again on close")
        Suppressed(M)
    end
end
-- The option turned on during a session that selects by targeting.
M = World()
Party(M, 2)
M.Targeting("player")
Hover(M, true)
assert(M.Press("right") == "party1" and M.target == "party1" and Classic() and OnFrame(M, 1))
M.Targeting(nil)
Native(M, "hover after close")
print("party targeting: suppression, restoration, navigation and combat: ok")
