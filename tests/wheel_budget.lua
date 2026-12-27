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

local calls = {}
local function Count(name) calls[name] = (calls[name] or 0) + 1 end
local function Counted(owner, key)
    local real = owner[key]
    owner[key] = function(...) Count(key); return real(...) end
end
for _, key in ipairs({ "GetDeviceMappedState", "GetAllDeviceIDs", "StickIndexToConfigName" }) do
    Counted(C_GamePad, key)
end
for _, key in ipairs({ "UnitHealthPercent", "UnitExists", "UnitName", "UnitClass", "SetPortraitTexture" }) do
    Counted(_G, key)
end

assert(DeckCentered:RegisterWheel({ version = 1, id = "Party", title = "Party", layout = "party" }))
local addon = CreateFrame("Button", "Addon", UIParent, "SecureHandlerClickTemplate")
addon:RegisterForClicks("AnyDown")
SecureHandlerSetFrameRef(addon, "wheel", DeckCenteredWheel_Party)
addon:SetAttribute("_onclick", [[ self:GetFrameRef("wheel"):RunAttribute("cast", 2061) ]])
local function Open()
    mock.Click("Addon", "LeftButton", true)
    assert(ring:IsShown() and H.Drawn())
end

mock.group = "party"
mock.units = { player = true, party1 = true, party2 = true, party3 = true, party4 = true }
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
    calls, writes = {}, 0
    run()
    return calls, writes
end
local function Nothing(run, what)
    local made, wrote = Measure(run)
    assert(next(made) == nil and wrote == 0, what .. ": " .. tostring(next(made)) .. ", " .. wrote .. " writes")
end
-- A second at 60 frames, nothing drawn. Idle, nothing can be cast and ten
-- looks at the controller do. With a pick armed every frame looks once, so no
-- release can cast on an aim whose controller has gone.
local function Second(what, looks, least)
    local made, wrote = Measure(function()
        for _ = 1, 60 do mock.Update(1 / 60) end
    end)
    local reads = made.GetDeviceMappedState or 0
    assert(reads <= looks and reads >= least, what .. ": state reads " .. reads)
    assert((made.GetAllDeviceIDs or 0) <= looks, what .. ": device lists " .. tostring(made.GetAllDeviceIDs))
    assert((made.StickIndexToConfigName or 0) <= 2 * looks, what .. ": stick names")
    for name in pairs(made) do
        assert(name == "GetDeviceMappedState" or name == "GetAllDeviceIDs" or name == "StickIndexToConfigName",
            what .. " called " .. name)
    end
    assert(wrote == 0, what .. " wrote " .. wrote .. " times")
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

    -- A member's health moves their four bars and nothing else.
    for _, event in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH" }) do
        for _, health in ipairs({ 50, mock.Secret(20) }) do
            mock.health.party1 = health
            local made, wrote = Measure(function() mock.Event(event, "party1") end)
            assert(made.UnitHealthPercent == 1, "curve reads " .. tostring(made.UnitHealthPercent))
            -- Four bars, and the fill and "Dead" shown or hidden (the mock
            -- counts SetShown and the Show or Hide inside it).
            assert(wrote <= 8, event .. " wrote " .. wrote .. " times")
            assert(Pictures() == 5)
        end
        mock.health = {}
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

-- Opening again builds nothing, and a closed wheel does nothing.
mock.Tap("PAD2")
H.Closed()
local frames = #mock.frames
for _ = 1, 5 do
    Open()
    mock.Tap("PAD2")
end
assert(#mock.frames == frames, "openings pile up frames")
Nothing(function()
    for _ = 1, 60 do mock.Update(1 / 60) end
    mock.Event("UNIT_HEALTH", "party1")
    mock.Event("UNIT_NAME_UPDATE", "party1")
end, "closed")
assert(#H.errors == 0, H.errors[1])
io.write("wheel budget: ok\n")
