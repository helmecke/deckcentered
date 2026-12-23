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
local function Gesture(steps, lost)
    for index, step in ipairs(steps) do Step(step, index == lost) end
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

io.write("secure picking: ok\n")
