-- Disabled wheel slots: the game radial's art under them and its greyed mark
-- when aimed at, on ordinary and combat-safe wheels. Simulation only: see
-- tests/lib/secure_mock.lua.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock, ns = H.mock, H.ns
UISpecialFrames, SlashCmdList = {}, {}

local DISABLED, MARK = "gamepad-radial-menu-disabled", "gamepad-radial-menu-selected"
local heard = {}
SOUNDKIT = { GAMEPAD_RADIAL_MENU_HIGHLIGHT = "aim" }
function PlaySound(kit) heard[#heard + 1] = kit end

DeckCenteredDB.quickWheel = { consumables = false, quest = false }
H.Load()
local ring = H.ring

local picked = {}
local function Entry(title, disabled)
    return { title = title, icon = 1, disabled = disabled,
        activate = function() picked[#picked + 1] = title end }
end
local function Spec(id)
    -- First page: slot 2 and 3 disabled, 4 to 8 unset. Second: slot 2 enabled,
    -- slot 3 unset.
    return { version = 1, id = id, title = id, groups = {
        { title = "First", entries = { Entry("One"), Entry("Two", true), Entry("Three", true) } },
        { title = "Second", entries = { Entry("Four", true), Entry("Five") } } } }
end
assert(DeckCentered:RegisterWheel(Spec("Full")))
assert(DeckCentered:RegisterWheel({ version = 1, id = "Party", title = "Party", layout = "party" }))

-- Visible regions with this atlas.
local function Regions(atlas)
    local found = {}
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            if frame:IsVisible() and region.shown and rawget(region, "atlas") == atlas then
                found[#found + 1] = region
            end
        end
    end
    return found
end
-- The slot a wedge of the ring lies on.
local function Slot(region)
    local angle = math.atan2(region.point[5], region.point[4])
    return math.floor((math.pi / 2 - angle) / (math.pi / 4) + 0.5) % 8 + 1
end
local function Art(expected, step)
    local slots = {}
    for _, region in ipairs(Regions(DISABLED)) do
        local slot = Slot(region)
        slots[#slots + 1] = slot
        local point = region.point
        assert(math.abs(math.sqrt(point[4] ^ 2 + point[5] ^ 2) - 150) < 0.01, step .. ": off the ring")
        -- Turned as the mark on the same slot is.
        assert(math.abs(region.rotation - (math.pi - (slot - 1) * math.pi / 4)) < 0.001, step .. ": turned")
    end
    table.sort(slots)
    assert(table.concat(slots, ",") == expected, step .. ": art on " .. table.concat(slots, ","))
end
-- The mark, as "slot" or "slot greyed", and its sounds since the last look.
local function Marked(expected, sounds, step)
    local mark = Regions(MARK)
    local got = ""
    if mark[1] then got = Slot(mark[1]) .. (mark[1].desaturated and " greyed" or "") end
    assert(#mark <= 1 and got == expected, step .. ": marked '" .. got .. "'")
    assert(#heard == sounds, step .. ": " .. #heard .. " sounds")
    heard = {}
end
local function Label(title)
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            if frame:IsVisible() and region.shown and region.text == title then
                return table.concat(region.textColor, ",")
            end
        end
    end
end
local GREY = "0.5,0.5,0.5"

-- Slot 1 is up, slot 2 up and right, slot 3 right, slot 5 down.
local AIMS = { [1] = { 0, 1, "PADRSTICKUP" }, [2] = { 0.7, 0.75, "PADRSTICKUP" },
    [3] = { 1, 0, "PADRSTICKRIGHT" }, [5] = { 0, -1, "PADRSTICKDOWN" } }
local held
-- The new direction is pressed before the old one is let go, which would pick.
local function Aim(slot)
    local aim = AIMS[slot]
    mock.stick = { x = aim[1], y = aim[2] }
    mock.Press(aim[3])
    if held and held ~= aim[3] then mock.Release(held) end
    held = aim[3]
    mock.Update()
end
local function LetGo()
    mock.stick = { x = 0, y = 0 }
    mock.Release(held)
    held = nil
    mock.Update()
end

-- The combat-safe wheel.
for _, combat in ipairs({ false, true }) do
    local step = combat and "combat" or "no combat"
    mock.SetCombat(combat)
    H.Open("Full")
    mock.Update()
    Art("2,3", step .. " first page")
    Marked("", 0, step .. " no aim")
    Aim(2)
    Marked("2 greyed", 1, step .. " disabled slot")
    assert(Label("Two") == GREY, "the label stays grey")
    mock.Update()
    Marked("2 greyed", 0, step .. " resting")
    LetGo()
    assert(H.ring:IsShown() and #picked == 0, step .. ": a disabled slot was picked")
    Marked("", 0, step .. " let go")
    Aim(1)
    Marked("1", 1, step .. " enabled slot")
    Aim(3)
    Marked("3 greyed", 1, step .. " from enabled to disabled")
    LetGo()
    Aim(5)
    Marked("", 0, step .. " unset slot")
    LetGo()
    assert(H.ring:IsShown() and #picked == 0)
    mock.Tap("PADRSHOULDER")
    mock.Update()
    Art("1", step .. " second page")
    mock.Tap("PADRSHOULDER")
    mock.Update()
    Art("2,3", step .. " paged back")
    mock.Tap("PAD2")
    H.Closed()
    Art("", step .. " closed")
end
mock.SetCombat(false)

-- A party wheel has shares, no slots: none of the art is left over.
mock.group, mock.units = "party", { player = true, party1 = true }
H.names = { player = "Me", party1 = "Ann" }
local addon = CreateFrame("Button", "Addon", UIParent, "SecureHandlerClickTemplate")
addon:RegisterForClicks("AnyDown")
SecureHandlerSetFrameRef(addon, "wheel", DeckCenteredWheel_Party)
addon:SetAttribute("_onclick", [[ self:GetFrameRef("wheel"):RunAttribute("cast", 2061) ]])
H.Open("Full")
mock.Click("Addon", "LeftButton", true)
mock.Update()
assert(ring:IsShown())
Art("", "party wheel")
mock.Tap("PAD2")
H.Open("Full")
mock.Update()
Art("2,3", "after the party wheel")
mock.Tap("PAD2")

-- Without the atlas the icon and label stay greyed.
local info = C_Texture.GetAtlasInfo
C_Texture.GetAtlasInfo = function(atlas) if atlas ~= DISABLED then return info(atlas) end end
H.Open("Full")
mock.Update()
Art("", "no atlas")
assert(Label("Two") == GREY)
mock.Tap("PAD2")
C_Texture.GetAtlasInfo = info

-- An ordinary wheel.
local function Point(slot)
    local aim = AIMS[slot] or { 0, 0 }
    mock.stick = { x = aim[1], y = aim[2] }
    mock.Update()
end
assert(DeckCentered:OpenWheel(Spec("Plain")))
Art("2,3", "ordinary")
Point(2)
Marked("2 greyed", 1, "ordinary disabled slot")
Point(2)
Marked("2 greyed", 0, "ordinary resting")
Point(0)
Point(0)
mock.Update()
assert(ns.WheelIsOpen() and #picked == 0, "ordinary: a disabled slot was picked")
Marked("", 0, "ordinary let go")
Point(1)
Marked("1", 1, "ordinary enabled slot")
Point(3)
Marked("3 greyed", 1, "ordinary from enabled to disabled")
Point(0)
Point(0)
mock.Update()
assert(ns.WheelIsOpen() and #picked == 0, "the slot aimed before is not picked either")
Point(5)
Marked("", 0, "ordinary unset slot")
Point(0)
mock.Tap("PADRSHOULDER")
Art("1", "ordinary second page")
Marked("", 0, "ordinary paged")
Point(2)
Marked("2", 1, "ordinary enabled again")
Point(0)
Point(0)
mock.Update()
assert(not ns.WheelIsOpen() and picked[1] == "Five" and #picked == 1)

assert(#H.errors == 0, H.errors[1])
print("wheel disabled slots: ok")
