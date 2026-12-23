-- Aim and release on a combat-safe wheel. Simulation only: the order and the
-- stick readings of the client's direction keys are assumed.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock, ns = H.mock, H.ns
H.Load()
local ring = H.ring

local DIAGONAL = math.sqrt(0.5)
local at = {
    { 0, 1 }, { DIAGONAL, DIAGONAL }, { 1, 0 }, { DIAGONAL, -DIAGONAL },
    { 0, -1 }, { -DIAGONAL, -DIAGONAL }, { -1, 0 }, { -DIAGONAL, DIAGONAL },
}
local function Stick(slot, length)
    local direction = at[slot] or { 0, 0 }
    mock.stick = { x = direction[1] * (length or 1), y = direction[2] * (length or 1) }
end
-- A gesture step: "+UP 1" presses UP with the stick at slot 1; "-UP 0 0.3"
-- releases it. A "lost" release leaves the key up without an event.
local function Step(step, lost)
    local edge, key, slot, length = step:match("^([+-])(%u+) (%d) ?([%d.]*)$")
    Stick(tonumber(slot), tonumber(length))
    key = "PADRSTICK" .. key
    if edge == "+" then
        mock.Press(key)
    elseif lost then
        mock.held[key] = nil
    else
        mock.Release(key)
    end
end
-- A gesture takes time: the ring ticks between its steps.
local function Gesture(steps, lost)
    for index, step in ipairs(steps) do
        if index > 1 then mock.Update() end
        Step(step, index == lost)
    end
end
-- The spells cast since the last call, joined.
local function Cast()
    local spells = {}
    for _, action in ipairs(mock.actions) do
        assert(action.kind == "spell")
        spells[#spells + 1] = action.value
    end
    mock.actions = {}
    return table.concat(spells, " ")
end

local entries = {}
for slot = 1, 8 do entries[slot] = { title = "Slot " .. slot, icon = slot, spell = 100 + slot } end
assert(DeckCentered:RegisterWheel(H.Spec("Full", entries)))
assert(DeckCentered:RegisterWheel(H.Spec("Gaps", {
    { title = "Up", icon = 1, spell = 1 },
    { title = "Off", icon = 1, spell = 2, disabled = true },
}, { title = "Second", entries = { { title = "Paged", icon = 1, spell = 3 } } })))

local function Open(id)
    if ring:IsShown() then mock.Tap("PAD2") end
    Stick()
    H.Open(id or "Full")
    assert(ring:IsShown())
end
local function Picked(spell, steps, lost)
    Gesture(steps, lost)
    local cast = Cast()
    assert(cast == tostring(spell), ("expected %s, cast '%s': %s, lost %s"):format(
        tostring(spell), cast, table.concat(steps, ", "), tostring(lost)))
    H.Closed()
end
local function Nothing(steps, lost)
    Gesture(steps, lost)
    assert(Cast() == "" and ring:IsShown(), "expected no pick: " .. table.concat(steps, ", "))
end

local names = { "UP", "RIGHT", "DOWN", "LEFT" }
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)

    -- Each direction and diagonal, springing back along its line or to zero.
    for slot = 1, 8 do
        local keys = {}
        for index, name in ipairs(names) do
            local dot = at[slot][1] * at[index * 2 - 1][1] + at[slot][2] * at[index * 2 - 1][2]
            if dot > 0.5 then keys[#keys + 1] = name end
        end
        for _, reading in ipairs({ " 0.3", " 0" }) do
            local steps = {}
            for _, key in ipairs(keys) do steps[#steps + 1] = "+" .. key .. " " .. slot end
            for _, key in ipairs(keys) do
                steps[#steps + 1] = "-" .. key .. " " .. (reading == " 0" and "0" or slot .. reading)
            end
            Open()
            Picked(100 + slot, steps)
        end
    end

    -- The diagonal sequence the trial missed, and the same rolled across.
    local diagonal = { "+RIGHT 3", "+UP 2", "-UP 3", "-RIGHT 3 0.3" }
    local rolling = { "+RIGHT 3", "+UP 2", "-RIGHT 1", "+LEFT 8", "-UP 7", "-LEFT 7 0.3" }
    for _, sequence in ipairs({ { steps = diagonal, spell = 103 }, { steps = rolling, spell = 107 } }) do
        Open()
        Picked(sequence.spell, sequence.steps)
        -- The same with a centered last reading.
        local centered = { unpack(sequence.steps) }
        centered[#centered] = centered[#centered]:gsub(" %d 0%.3$", " 0")
        Open()
        Picked(sequence.spell, centered)
        -- With any one release lost.
        for lost, step in ipairs(sequence.steps) do
            if step:sub(1, 1) == "-" then
                Open()
                if lost < #sequence.steps then
                    Picked(sequence.spell, sequence.steps, lost)
                else
                    -- The last one is the let-go: nothing yet, then the next
                    -- gesture picks exactly once, despite the stale direction.
                    Nothing(sequence.steps, lost)
                    Picked(105, { "+DOWN 5", "-DOWN 5 0.3" })
                end
            end
        end
    end

    -- A lost release is dropped when the opposite direction is pressed, so
    -- it does not hold up a release that reads far from the center.
    Open()
    Nothing({ "+RIGHT 3", "-RIGHT 3" }, 2)
    Picked(107, { "+LEFT 7", "-LEFT 7 0.6" })

    -- A release reading still pushed out is not letting go while another
    -- direction is held.
    Open()
    Nothing({ "+RIGHT 3", "+UP 2", "-RIGHT 2 0.6" })
    Picked(102, { "-UP 0" })

    -- A flick springing past center picks its own side, not the opposite one.
    for _, length in ipairs({ "0.3", "0.5", "1" }) do
        Open()
        Picked(103, { "+RIGHT 3", "-RIGHT 7 " .. length })
        Open()
        Picked(102, { "+RIGHT 3", "+UP 2", "-RIGHT 6 " .. length, "-UP 6 " .. length })
    end

    -- No pick without aim: a release alone, or a stick pushed before opening.
    Open()
    Nothing({ "-RIGHT 3 0.3" })
    Nothing({ "-UP 0" })
    mock.Tap("PAD2")
    Stick(3)
    H.Open("Full")
    Nothing({ "+UP 2", "-UP 3", "-RIGHT 0" })
    Picked(101, { "+UP 1", "-UP 1 0.3" })

    -- Empty and disabled slots keep the wheel open and drop an earlier aim.
    Open("Gaps")
    Nothing({ "+RIGHT 3", "-RIGHT 3 0.3" })
    Nothing({ "+RIGHT 2", "+UP 2", "-RIGHT 0" })
    Nothing({ "+UP 1", "+RIGHT 2", "-UP 3", "-RIGHT 0" })
    Picked(1, { "+UP 1", "-UP 1 0.3" })

    -- Paging while pushed needs a fresh aim.
    Open("Gaps")
    Gesture({ "+UP 1" })
    mock.Tap("PADRSHOULDER")
    Nothing({ "-UP 0" })
    mock.Tap("PADLSHOULDER")
    mock.Tap("PADRSHOULDER")
    Picked(3, { "+UP 1", "-UP 1 0.3" })
    -- A launcher cancels an aim; the release then reaches nothing.
    Open()
    Gesture({ "+UP 1" })
    H.Open("Full")
    Gesture({ "-UP 0" })
    assert(Cast() == "")
    H.Closed()

    -- A pad that cannot be read closes the wheel without a pick.
    Open()
    Gesture({ "+UP 1" })
    mock.pad = false
    mock.Release("PADRSTICKUP")
    mock.pad = true
    assert(Cast() == "")
    H.Closed()
end

-- Spell, item and macro entries: exactly their own attributes on the button
-- that committed, and nothing left over from the previous pick.
assert(DeckCentered:RegisterWheel(H.Spec("Actions", {
    { title = "Spell", icon = 1, spell = "Renew" },
    { title = "Item", icon = 1, item = 6948 },
    { title = "Macro", icon = 1, macro = "/sit" },
    { title = "Named", icon = 1, item = "Hearthstone" },
})))
local button = DeckCenteredWheelStickRight
assert(button.protected and button:GetAttribute("useOnKeyDown") == false)
local function Attributes(expected)
    for _, name in ipairs({ "type", "spell", "item", "macrotext", "unit" }) do
        assert(button:GetAttribute(name) == expected[name],
            name .. " is " .. tostring(button:GetAttribute(name)))
    end
end
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    for _, pick in ipairs({
        { 1, { type = "spell", spell = "Renew" }, "Renew" },
        { 2, { type = "item", item = "item:6948" }, "item:6948" },
        { 3, { type = "macro", macrotext = "/sit" }, "/sit" },
        { 4, { type = "item", item = "Hearthstone" }, "Hearthstone" },
        { 1, { type = "spell", spell = "Renew" }, "Renew" },
    }) do
        -- Always release with RIGHT, aimed by the reading.
        Open("Actions")
        Gesture({ "+RIGHT " .. pick[1], "-RIGHT " .. pick[1] .. " 0.3" })
        Attributes(pick[2])
        assert(#mock.actions == 1 and mock.actions[1].kind == pick[2].type
            and mock.actions[1].value == pick[3] and mock.actions[1].unit == nil)
        mock.actions = {}
        H.Closed()
        -- Later stick input reaches nothing.
        Gesture({ "+RIGHT 3", "-RIGHT 0" })
        assert(#mock.actions == 0)
    end
    -- A press or a pick-less release clears what the last pick left.
    Open("Actions")
    Gesture({ "+RIGHT 5" })
    Attributes({})
    Gesture({ "-RIGHT 5 0.3" })
    Attributes({})
    assert(#mock.actions == 0 and ring:IsShown())
end

-- Callbacks run once, one stick poll after the release.
mock.SetCombat(false)
local calls, fail = 0, false
assert(DeckCentered:RegisterWheel(H.Spec("Calls", { { title = "Call", icon = 1, activate = function()
    H.Closed()
    calls = calls + 1
    if fail then error("callback failed") end
end } })))
local function Release()
    Open("Calls")
    Gesture({ "+UP 1", "-UP 1 0.3" })
    H.Closed()
    assert(#mock.actions == 0)
end
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    local before = calls
    Release()
    assert(calls == before, "the callback waits for the confirming poll")
    mock.Update()
    mock.Update()
    assert(calls == before + 1)

    fail = true
    Release()
    mock.Update()
    fail = false
    assert(calls == before + 2 and #H.errors > 0 and H.errors[#H.errors]:find("callback failed"))
    Release()
    mock.Update()
    assert(calls == before + 3, "an error leaves the wheel usable")

    -- A disconnect, or anything that takes the input, discards the pick.
    for name, interrupt in pairs({
        notification = function() mock.Event("GAME_PAD_DISCONNECTED") end,
        device = function() mock.pad = false end,
        logout = function() mock.Event("PLAYER_LOGOUT") end,
        loading = function() mock.Event("PLAYER_ENTERING_WORLD") end,
        menu = function() mock.Engine(H.blocker.Show, H.blocker) end,
        another = function() H.Open("Full") end,
        surface = function() ns.ClaimInput("window") end,
    }) do
        Release()
        interrupt()
        mock.Update()
        mock.pad = true
        mock.Engine(H.blocker.Hide, H.blocker)
        mock.Update()
        assert(calls == before + 3, name)
    end
end
-- A fight starting before the confirmation does not discard a combat-safe pick.
mock.SetCombat(false)
local before = calls
Release()
mock.SetCombat(true)
mock.Update()
assert(calls == before + 1)
mock.SetCombat(false)

-- Party positions act on whoever holds them at the time of the pick.
H.names = { player = "Me", party1 = "Ann" }
mock.units = { player = true, party1 = true }
assert(DeckCentered:RegisterWheel(H.Spec("Party", {
    { icon = 1, unit = "party1" },
    { icon = 1, unit = "party1", spell = "Renew" },
    { icon = 1, unit = "party2" },
    { icon = 1, unit = "party2", spell = "Renew" },
    { title = "Self", icon = 1, unit = "player" },
})))
local function Pick(slot)
    Open("Party")
    Gesture({ "+RIGHT " .. slot, "-RIGHT " .. slot .. " 0.3" })
    H.Closed()
    local actions = mock.actions
    mock.actions = {}
    return actions
end
local function Acts(slot, kind, unit, value)
    local actions = Pick(slot)
    assert(#actions == 1 and actions[1].kind == kind and actions[1].unit == unit
        and actions[1].value == value, "slot " .. slot)
end
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    H.names.party1, mock.units.party2 = "Ann", nil
    Open("Party")
    assert(H.Shown("Ann") and H.Shown("Self"))
    -- A different player takes the position while the wheel is open.
    H.names.party1 = "Bob"
    mock.Event("GROUP_ROSTER_UPDATE")
    assert(H.Shown("Bob") and not H.Shown("Ann"))
    H.names.party1 = "Cat"
    mock.Event("UNIT_NAME_UPDATE", "party1")
    assert(H.Shown("Cat"))
    Acts(1, "target", "party1")
    Acts(2, "spell", "party1", "Renew")
    Acts(5, "target", "player")
    -- Empty positions close the wheel and touch no other unit.
    for _, slot in ipairs({ 3, 4 }) do
        assert(#Pick(slot) == 0, "empty position " .. slot)
        assert(DeckCenteredWheelStickRight:GetAttribute("type") == nil)
    end
    mock.units.party2 = true
    Acts(3, "target", "party2")
    Acts(4, "spell", "party2", "Renew")
end

io.write("secure picking: ok\n")
