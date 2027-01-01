-- The wheels' sounds, the game radial's: on appearing, disappearing, turning a
-- page and aiming, on ordinary, combat-safe and party wheels, and their switch.
-- Simulation only: see tests/lib/secure_mock.lua.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock, ns = H.mock, H.ns
UISpecialFrames, SlashCmdList = {}, {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }

local heard = {}
local KITS = { GAMEPAD_RADIAL_MENU_OPEN = "open", GAMEPAD_RADIAL_MENU_CLOSE = "close",
    GAMEPAD_RADIAL_MENU_TAB_OVER = "page", GAMEPAD_RADIAL_MENU_HIGHLIGHT = "aim" }
SOUNDKIT = KITS
function PlaySound(kit) heard[#heard + 1] = kit end
-- What has played since the last look.
local function Heard(expected, step)
    local got = table.concat(heard, " ")
    heard = {}
    assert(got == expected, step .. ": heard '" .. got .. "', not '" .. expected .. "'")
end

DeckCenteredDB.quickWheel = { quest = false }
H.Load()
local ring = H.ring
assert(DeckCentered:RegisterWindow({ version = 1, id = "notes", title = "Notes", icon = 1, open = function() end }))

local function Entry(title, disabled) return { title = title, icon = 1, activate = function() end, disabled = disabled } end
local function Spec(id)
    -- Slots 3 to 8 of the first page are unset.
    return { version = 1, id = id, title = id, groups = {
        { title = "First", entries = { Entry("One"), Entry("Two") } },
        { title = "Second", entries = { Entry("Three") } } } }
end
assert(DeckCentered:RegisterWheel(Spec("Full")))
assert(DeckCentered:RegisterWheel(Spec("Other")))
assert(DeckCentered:RegisterWheel({ version = 1, id = "Party", title = "Party", layout = "party" }))
Heard("", "registered")

-- Slot 1 is up, slot 2 up and right, slot 5 down.
local AIMS = { [1] = { 0, 1, "PADRSTICKUP" }, [2] = { 0.7, 0.75, "PADRSTICKUP" }, [5] = { 0, -1, "PADRSTICKDOWN" } }
-- The marks on screen.
local function Marks()
    local found = 0
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            if frame:IsVisible() and region.shown and rawget(region, "atlas") == "gamepad-radial-menu-selected" then
                found = found + 1
            end
        end
    end
    return found
end
local held
local function Rest()
    mock.stick = { x = 0, y = 0 }
    if held then mock.Release(held) held = nil end
end
-- The new direction is pressed before the old one is let go, which would pick.
local function Steer(x, y, key)
    mock.stick = { x = x, y = y }
    mock.Press(key)
    if held and held ~= key then mock.Release(held) end
    held = key
    mock.Update()
end
local function Aim(slot) Steer(unpack(AIMS[slot])) end
local function Close()
    mock.Tap("PAD2")
    held, mock.stick = nil, { x = 0, y = 0 }
    mock.held = {}
end

-- A combat-safe wheel, in and out of combat.
for _, combat in ipairs({ false, true }) do
    local step = combat and "combat" or "no combat"
    mock.SetCombat(combat)
    H.Open("Full")
    mock.Update()
    Heard("open", step .. " open")
    Aim(1)
    Heard("aim", step .. " aim")
    mock.Update()
    mock.Update()
    Aim(1)
    Heard("", step .. " resting aim")
    Aim(2)
    Heard("aim", step .. " next slot")
    Aim(5)
    Heard("", step .. " unset slot")
    Aim(2)
    Heard("aim", step .. " back")
    -- Redrawn after a roster change, and after a binding change.
    mock.Event("GROUP_ROSTER_UPDATE")
    mock.Event("UNIT_NAME_UPDATE", "player")
    mock.Engine(ring.SetAttribute, ring, "bound1", ring:GetAttribute("bound1"))
    mock.Update()
    Heard("", step .. " redraw")
    Rest()
    Heard("close", step .. " pick")
    H.Closed()

    H.Open("Full")
    Heard("open", step .. " again")
    mock.Tap("PADRSHOULDER")
    mock.Update()
    Heard("page", step .. " shoulder")
    -- The same slot of another page is another place.
    Aim(1)
    Heard("aim", step .. " aim on the second page")
    -- With the stick still held, the aim starts over: no mark, no aim sound.
    mock.Tap("PADLSHOULDER")
    mock.Update()
    Heard("page", step .. " page turned while aiming")
    assert(Marks() == 0, step .. ": a mark after the page turn")
    -- The stick has to center before it aims again; that picks nothing.
    Rest()
    mock.Update()
    Heard("", step .. " centered after the page turn")
    Aim(1)
    Heard("aim", step .. " aim on the first page")
    assert(Marks() == 1)
    -- One wheel replaces the other.
    H.Open("Other")
    Heard("close open", step .. " another wheel")
    Close()
    Heard("close", step .. " cancel")
    mock.Update()
    Heard("", step .. " closed")
    -- Closed while aimed, the same wheel aimed at the same slot sounds again.
    for _ = 1, 2 do
        H.Open("Other")
        Aim(1)
        Close()
        Heard("open aim close", step .. " reopened")
    end

    -- A page macro turns the Quick wheel's page.
    mock.Macro("DeckCenteredQuickWheel")
    Heard("open", step .. " Quick wheel")
    -- Aimed at the first page's unset slot, where the next page has a window.
    Aim(1)
    Heard("", step .. " unset item slot")
    mock.Macro("DeckCenteredQuickWheelAddonWindows")
    Heard("page", step .. " page macro while aiming")
    assert(Marks() == 0, step .. ": a mark after the page macro")
    mock.Macro("DeckCenteredQuickWheelAddonWindows")
    Heard("close", step .. " page macro closes")
    mock.Macro("DeckCenteredQuickWheelAddonWindows")
    Heard("open", step .. " page macro opens")
    Close()
    Heard("close", step .. " Quick wheel closed")

    -- A launch that draws nothing.
    H.blocker:Show()
    H.Open("Full")
    mock.Update()
    Close()
    H.blocker:Hide()
    mock.Update()
    Heard("", step .. " rejected")
end
mock.SetCombat(false)
Heard("", "after the fight")

-- A combat-safe wheel that turns invisible in combat.
mock.SetCombat(true)
H.Open("Full")
Heard("open", "before it is lost")
H.blocker:Show()
Heard("close", "lost")
mock.Update()
H.blocker:Hide()
mock.SetCombat(false)
mock.Update()
Heard("", "hidden for good")

-- A party wheel: shares, also one out of reach.
local addon = CreateFrame("Button", "Addon", UIParent, "SecureHandlerClickTemplate")
addon:RegisterForClicks("AnyDown")
SecureHandlerSetFrameRef(addon, "wheel", DeckCenteredWheel_Party)
addon:SetAttribute("_onclick", [[
    self:GetFrameRef("wheel"):RunAttribute("cast", self:GetAttribute("spell"), self:GetAttribute("reach"))
]])
local function Cast(spell, reach)
    mock.Engine(addon.SetAttribute, addon, "spell", spell)
    mock.Engine(addon.SetAttribute, addon, "reach", reach)
    mock.Click("Addon", "LeftButton", true)
    mock.Update()
end
mock.group, mock.units = "party", { player = true, party1 = true, party2 = true }
H.names = { player = "Me", party1 = "Ann", party2 = "Bob" }
-- Three shares: the player up, then clockwise.
local function Share(degrees, key)
    local angle = math.rad(90 - degrees)
    Steer(math.cos(angle), math.sin(angle), key)
end
for _, combat in ipairs({ false, true }) do
    local step = combat and "party in combat" or "party"
    mock.SetCombat(combat)
    mock.range.party2 = false
    Cast(2061)
    Heard("open", step .. " open")
    Share(0, "PADRSTICKUP")
    Heard("aim", step .. " own share")
    Share(120, "PADRSTICKRIGHT")
    Heard("aim", step .. " next share")
    Share(240, "PADRSTICKLEFT")
    Heard("", step .. " unreachable share")
    Share(120, "PADRSTICKRIGHT")
    Heard("aim", step .. " back")
    mock.Event("GROUP_ROSTER_UPDATE")
    mock.Update()
    Heard("", step .. " redraw")
    Close()
    Heard("close", step .. " cancel")

    mock.dead.party1 = true
    Cast(2061)
    Share(120, "PADRSTICKRIGHT")
    Heard("open", step .. " a dead member is out of reach")
    Cast(2006, "dead")
    Heard("", step .. " another spell")
    assert(Marks() == 0, step .. ": a mark after the spell switch")
    Close()
    Heard("close", step .. " cancel after the switch")
    mock.dead.party1 = nil
end
mock.SetCombat(false)
mock.range.party2, mock.group, mock.units = nil, nil, { player = true }

-- An ordinary wheel.
local function Open() return DeckCentered:OpenWheel(Spec("Plain")) end
-- The stick at a slot, without direction keys.
local function Point(slot)
    local aim = AIMS[slot] or { 0, 0 }
    mock.stick = { x = aim[1], y = aim[2] }
    mock.Update()
end
-- A shoulder held at the opening is bound once let go, which redraws.
mock.held.PADLSHOULDER = true
assert(Open())
Heard("open", "ordinary open")
Point(1)
Heard("aim", "ordinary aim")
Point(1)
Heard("", "ordinary resting aim")
mock.held.PADLSHOULDER = nil
mock.Update()
assert(mock.Override("PADLSHOULDER"), "bound")
Heard("", "ordinary redraw")
Point(5)
Heard("", "ordinary unset slot")
Point(2)
Heard("aim", "ordinary next slot")
mock.Tap("PADRSHOULDER")
Heard("page", "ordinary shoulder")
Point(0)
Point(1)
Heard("aim", "ordinary aim on the second page")
Point(0)
Point(0)
mock.Update()
Heard("close", "ordinary pick")
assert(not ns.WheelIsOpen())
assert(Open())
mock.Tap("PAD2")
Heard("open close", "ordinary cancel")
H.blocker:Show()
assert(not Open())
H.blocker:Hide()
Heard("", "ordinary rejected")

-- The switch on the Quick wheel's subpage: on unless the player saved it off.
ns.CreateSettingsPages = function() end
assert(loadfile("DeckCentered/DeckCentered.lua"))("DeckCentered", ns)
mock.Event("ADDON_LOADED", "DeckCentered")
local switches, count = {}, 0
for _, provider in ipairs(ns.providers) do
    if provider.id == "QuickWheel" then
        for _, control in ipairs(provider.controls) do
            switches[control.key], count = control, count + 1
        end
    end
end
local sounds = assert(switches.sounds, "no sound switch")
assert(count == 4 and sounds.label == "Wheel sounds" and sounds.default == true and sounds.get() == true)
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    -- From the next sound, with a wheel already open.
    H.Open("Full")
    Heard("open", "switch still on")
    sounds.set(false)
    assert(DeckCenteredDB.quickWheel.sounds == false, "saved for the account")
    mock.Tap("PADRSHOULDER")
    Aim(1)
    assert(ring:GetAttribute("page") == 2, "the wheel pages as before")
    Close()
    H.Closed()
    H.Open("Party")
    mock.Macro("DeckCenteredQuickWheel")
    mock.Macro("DeckCenteredQuickWheelAddonWindows")
    Close()
    if not combat then
        assert(Open())
        Point(1)
        mock.Tap("PADRSHOULDER")
        mock.Tap("PAD2")
    end
    Heard("", "switched off")
    sounds.set(true)
    H.Open("Full")
    Close()
    Heard("open close", "switched on")
end
mock.SetCombat(false)
assert(switches.consumables.get() and not switches.quest.get() and switches.equipment.get())
local german = {}
local getLocale = GetLocale
GetLocale = function() return "deDE" end
assert(loadfile("DeckCentered/Locales.lua"))("DeckCentered", german)
GetLocale = getLocale
assert(german.labels.wheelSounds == "Radklänge" and german.labels.wheelSoundsSwitch)

-- A client without the sound kits keeps the wheels silent.
for _, kits in ipairs({ {}, false }) do
    SOUNDKIT = kits or nil
    H.Open("Full")
    mock.Tap("PADRSHOULDER")
    Aim(1)
    Close()
    assert(Open())
    Point(1)
    mock.Tap("PAD2")
    Heard("", "no sound kits")
end

-- No wheel glows, as the game's radial does not.
for _, frame in ipairs(mock.frames) do
    assert(not frame.template:find("FrameGlow"), "a wheel glows")
end

assert(#H.errors == 0, H.errors[1])
print("wheel sounds: ok")
