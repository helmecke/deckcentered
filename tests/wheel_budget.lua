-- What an open party wheel may cost, per frame, per event and in drawn art. A
-- game runs it beside a fight, so work that does not change what is on screen
-- is a bug. Simulation only: see tests/lib/secure_mock.lua.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock = H.mock
C_Texture.GetAtlasInfo = function()
    return { file = 1234, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 }
end
H.Load()
local ring = H.ring

-- What addon code writes to the ring about members out of reach.
local marks = 0
local write = ring.SetAttribute
ring.SetAttribute = function(self, name, value)
    if name:match("^far%-") then marks = marks + 1 end
    return write(self, name, value)
end

local calls, perUnit = {}, {}
local function Count(name) calls[name] = (calls[name] or 0) + 1 end
local function Counted(owner, key)
    local real = owner[key]
    owner[key] = function(...) Count(key); return real(...) end
end
-- What tells whether a member is within reach, and how often per member.
local REACH = { UnitExists = 1, UnitIsConnected = 1, UnitCanAssist = 2, UnitCanAttack = 2, UnitIsDeadOrGhost = 1,
    UnitIsVisible = 1, UnitPhaseReason = 1, IsSpellInRange = 2, UnitIsGhost = 1 }
-- What the running wheel's reach does not ask.
local unasked = { UnitIsGhost = true }
for key, argument in pairs(REACH) do
    local owner = key == "IsSpellInRange" and C_Spell or _G
    local real = owner[key]
    owner[key] = function(...)
        local of = key .. " " .. select(argument, ...)
        perUnit[of] = (perUnit[of] or 0) + 1
        if key ~= "UnitExists" then Count(key) end
        return real(...)
    end
end
for _, key in ipairs({ "GetDeviceMappedState", "GetAllDeviceIDs", "StickIndexToConfigName" }) do
    Counted(C_GamePad, key)
end
for _, key in ipairs({ "UnitHealthPercent", "UnitExists", "UnitName", "UnitClass", "SetPortraitTexture",
    "UnitGroupRolesAssignedEnum" }) do
    Counted(_G, key)
end

assert(DeckCentered:RegisterWheel({ version = 1, id = "Party", title = "Party", layout = "party" }))
local addon = CreateFrame("Button", "Addon", UIParent, "SecureHandlerClickTemplate")
addon:RegisterForClicks("AnyDown")
SecureHandlerSetFrameRef(addon, "wheel", DeckCenteredWheel_Party)
-- The reach that asks the most: every member only attackable, so each question
-- is put for each of them.
addon:SetAttribute("_onclick", [[ self:GetFrameRef("wheel"):RunAttribute("cast", 2061, self:GetAttribute("reach")) ]])
addon:SetAttribute("reach", "harm")
local function Open()
    mock.Click("Addon", "LeftButton", true)
    assert(ring:IsShown() and H.Drawn())
end

mock.group = "party"
mock.units = { player = true, party1 = true, party2 = true, party3 = true, party4 = true }
for index = 1, 4 do
    mock.assist["party" .. index], mock.attack["party" .. index] = false, true
end
Open()

-- Every change to a drawn widget from here on. The capture frames are input
-- plumbing that hides itself each frame, which draws nothing.
local writes = 0
local function Watch(object)
    for _, method in ipairs({ "Show", "Hide", "SetShown", "SetAlpha", "SetValue", "SetText", "SetTexture",
        "SetPoint", "SetSize", "SetRotation", "SetVertexColor", "SetTextColor", "SetDesaturated" }) do
        local real = rawget(object, method)
        if real then
            object[method] = function(...) writes = writes + 1; return real(...) end
        end
    end
end
for _, frame in ipairs(mock.frames) do
    if not frame.protected and frame ~= DeckCenteredWheelCameraCapture
        and frame ~= DeckCenteredWheelStickObserver then
        Watch(frame)
        for _, region in ipairs(frame.regions) do Watch(region) end
    end
end

-- One picture and one mask per member, however their health stands.
local function Pictures()
    local shown = 0
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            local texture = rawget(region, "texture")
            if type(texture) == "string" and texture:match("party%-share") and region.shown
                and frame:IsVisible() then
                assert(#region.masks == 1)
                shown = shown + 1
            end
        end
    end
    return shown
end
assert(Pictures() == 5, "pictures: " .. Pictures())

local function Measure(run)
    calls, perUnit, writes, marks = {}, {}, 0, 0
    run()
    return calls, writes
end
local function Nothing(run, what)
    local made, wrote = Measure(run)
    assert(next(made) == nil and wrote == 0 and marks == 0, what .. ": " .. tostring(next(made)) .. ", " .. wrote .. " writes")
end
-- A second at 60 frames, nothing drawn. Idle, nothing can be cast and ten
-- looks at the controller do. With a pick armed every frame looks once, so no
-- release can cast on an aim whose controller has gone. Each member's reach is
-- read with each look.
local function Second(what, looks, least)
    local made, wrote = Measure(function()
        for _ = 1, 60 do mock.Update(1 / 60) end
    end)
    local reads = made.GetDeviceMappedState or 0
    assert(reads <= looks and reads >= least, what .. ": state reads " .. reads)
    assert((made.GetAllDeviceIDs or 0) <= looks, what .. ": device lists " .. tostring(made.GetAllDeviceIDs))
    assert((made.StickIndexToConfigName or 0) <= 2 * looks, what .. ": stick names")
    for name in pairs(made) do
        assert(name == "GetDeviceMappedState" or name == "GetAllDeviceIDs" or name == "StickIndexToConfigName"
            or REACH[name], what .. " called " .. name)
    end
    local most = looks == 60 and 61 or looks
    for name in pairs(REACH) do
        local least = unasked[name] and 0 or least
        for index = 1, 4 do
            local count = perUnit[name .. " party" .. index] or 0
            assert(count <= most and count >= least, what .. ": " .. name .. " " .. count .. " times")
        end
        assert(not perUnit[name .. " player"] or name == "UnitExists", what .. " read the player's reach")
    end
    assert(wrote == 0, what .. " wrote " .. wrote .. " times")
    assert(marks == 0, what .. " marked the ring " .. marks .. " times")
end

for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    mock.stick = { x = 0, y = 0 }
    Second(combat and "idle in combat" or "idle", 10, 1)
    mock.stick = { x = 1, y = 0 }
    mock.Press("PADRSTICKRIGHT")
    assert(ring:GetAttribute("aimed"), "no pick armed to measure")
    Second(combat and "aiming in combat" or "aiming", 60, 60)
    mock.Release("PADRSTICKRIGHT")
    -- Opened with the stick at rest, so that the next press arms.
    mock.stick = { x = 0, y = 0 }
    if not ring:IsShown() then Open() end

    -- A member going out of reach and coming back is drawn once each way.
    for _, range in ipairs({ false, true }) do
        mock.range.party1 = range
        local _, wrote = Measure(function() mock.Update(0.1) end)
        assert(wrote > 0 and wrote <= 12, "a change wrote " .. wrote .. " times")
        -- One mark outside combat; in combat the ring takes none.
        assert(marks == (combat and 0 or 1), "a change marked the ring " .. marks .. " times")
        Nothing(function() mock.Event("UNIT_NAME_UPDATE", "target") end, "after a change")
        _, wrote = Measure(function() mock.Update(0.1) end)
        assert(wrote == 0 and marks == 0, "a settled change wrote " .. wrote .. " times")
    end

    -- A member's health moves their four bars and nothing else, greyed or not.
    for _, event in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH" }) do
        for _, health in ipairs({ 50, mock.Secret(20) }) do
            mock.health.party1 = health
            mock.range.party1 = event == "UNIT_HEALTH"
            mock.Update(0.1)
            local made, wrote = Measure(function() mock.Event(event, "party1") end)
            assert(made.UnitHealthPercent == 1, "curve reads " .. tostring(made.UnitHealthPercent))
            -- Four bars, and the fill and "Dead" shown or hidden (the mock
            -- counts SetShown and the Show or Hide inside it).
            assert(wrote <= 8, event .. " wrote " .. wrote .. " times")
            assert(Pictures() == 5)
        end
        mock.health, mock.range = {}, {}
        mock.Update(0.1)
    end
    -- The rest of the world's units cost nothing.
    Nothing(function()
        mock.Event("UNIT_HEALTH", "nameplate1")
        mock.Event("UNIT_MAXHEALTH", "target")
        mock.Event("UNIT_NAME_UPDATE", "nameplate1")
        mock.Event("UNIT_NAME_UPDATE", "raid7")
    end, "strangers")
    -- A member's name still arrives.
    H.names.party2 = combat and "Bea" or "Ben"
    mock.Event("UNIT_NAME_UPDATE", "party2")
    assert(H.Shown(H.names.party2), "a member's name did not update")
end
mock.SetCombat(false)

-- A resurrection asks about ghosts, not about attacking, as often.
mock.Tap("PAD2")
mock.Engine(addon.SetAttribute, addon, "reach", "dead")
-- Living members a resurrection reaches, so that every question is put.
mock.assist = {}
Open()
unasked = { UnitCanAttack = true }
mock.stick = { x = 0, y = 0 }
Second("idle for a resurrection", 10, 1)
mock.stick = { x = 1, y = 0 }
mock.Press("PADRSTICKRIGHT")
Second("aiming for a resurrection", 60, 60)
mock.Release("PADRSTICKRIGHT")

-- Opening again builds nothing, and a closed wheel does nothing.
mock.stick = { x = 0, y = 0 }
if ring:IsShown() then mock.Tap("PAD2") end
H.Closed()
local frames = #mock.frames
for _ = 1, 5 do
    Open()
    mock.Tap("PAD2")
end
assert(#mock.frames == frames, "openings pile up frames")
mock.range.party1 = false
Nothing(function()
    for _ = 1, 60 do mock.Update(1 / 60) end
    mock.Event("UNIT_HEALTH", "party1")
    assert(next(perUnit) == nil, "a closed wheel read a member")
end, "closed")
-- A member's name, which can bring their class, asks only who the tank is:
-- once per position, and nothing is drawn or marked.
local made, drawn = Measure(function() mock.Event("UNIT_NAME_UPDATE", "party1") end)
assert(drawn == 0 and marks == 0, "a closed wheel drew a name")
for name in pairs(made) do
    assert(name == "UnitExists" or name == "UnitClass" or name == "UnitGroupRolesAssignedEnum",
        "a closed wheel called " .. name)
end
for of, count in pairs(perUnit) do
    assert(of:match("^UnitExists party%d$") and count == 1, "a closed wheel asked " .. of .. " " .. count)
end

-- A Quick wheel page of items: counts and cooldowns are read when it shows and
-- on a bag event, never per frame and never while closed.
mock.items[1] = { name = "Bread", spell = "food", sub = 5 }
mock.items[2] = { name = "Water", spell = "drink", sub = 5 }
mock.items[3] = { name = "Bandage", spell = "firstAid", sub = 7 }
mock.bag = { 1, 2, 3 }
mock.stick = { x = 0, y = 0 }
mock.Event("BAG_UPDATE_DELAYED")
mock.Update(0.1)
-- How often each shown item's count and cooldown were read, all alike.
local function Reads(run)
    mock.counted, mock.cooled = {}, {}
    run()
    local each
    for id = 1, 3 do
        local count, cooldown = mock.counted[id] or 0, mock.cooled[id] or 0
        assert(count == cooldown and (each == nil or each == count), "uneven reads of item " .. id)
        each = count
    end
    return each
end
local function Frames()
    for _ = 1, 60 do mock.Update(1 / 60) end
end
assert(Reads(function() mock.Macro("DeckCenteredQuickWheel") end) == 1, "an opening reads each item once")
assert(ring:IsShown() and H.Shown("Bread") and H.Shown("Bandage"))
assert(Reads(Frames) == 0, "an idle wheel read items")
mock.stick = { x = 1, y = 0 }
mock.Press("PADRSTICKRIGHT")
assert(Reads(Frames) == 0, "an aimed wheel read items")
for _, event in ipairs({ "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN" }) do
    assert(Reads(function() mock.Event(event) end) == 1, event .. " reads")
end
mock.Tap("PAD2")
mock.Release("PADRSTICKRIGHT")
mock.stick = { x = 0, y = 0 }
H.Closed()
assert(Reads(function()
    mock.Event("BAG_UPDATE_DELAYED")
    mock.Event("BAG_UPDATE_COOLDOWN")
    Frames()
end) == 0, "a closed wheel read items")
assert(#H.errors == 0, H.errors[1])
io.write("wheel budget: ok\n")
