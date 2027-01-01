-- Combat-safe wheels: registration, launchers, paging, close and key cleanup.
-- Simulation only: see tests/lib/secure_mock.lua.
local mock = assert(loadfile("tests/lib/secure_mock.lua"))()
local ns = {}
DeckCenteredDB = {}

local function noOp() end
function GetLocale() return "enUS" end
function UnitName(unit) return "Name of " .. unit end
C_Texture = { GetAtlasInfo = function() return {} end }
EventRegistry = { RegisterCallback = noOp }
GAMEPAD_SHOULDER_LEFT, GAMEPAD_SHOULDER_RIGHT, GAMEPAD_FACE_RIGHT = "PADLSHOULDER", "PADRSHOULDER", "PAD2"

UIParent = CreateFrame("Frame")
UIParent:SetSize(1280, 800)
local blocker = CreateFrame("Frame", "GameMenuFrame", UIParent)
CreateFrame("Frame", "DeckCenteredWheelShield", UIParent):Hide()
blocker:Hide()
for _, path in ipairs({ "DeckCentered/Locales.lua", "DeckCentered/SettingsRegistry.lua", "DeckCentered/InputState.lua", "DeckCentered/BindingOwner.lua",
    "DeckCentered/WheelRing.lua", "DeckCentered/Wheel.lua", "DeckCentered/SecureWheel.lua", "DeckCentered/QuickWheelItems.lua", "DeckCentered/QuickWheel.lua" }) do
    assert(loadfile(path))("DeckCentered", ns)
end

local ring = DeckCenteredSecureRing
assert(ring.protected)

-- The drawn text of whatever is visible.
local function Shown(text)
    for _, frame in ipairs(mock.frames) do
        if frame:IsVisible() then
            for _, region in ipairs(frame.regions) do
                if region.shown and region.text == text then return true end
            end
        end
    end
    return false
end
local function Drawn()
    for _, frame in ipairs(mock.frames) do
        if frame:IsVisible() and #frame.regions > 0 then return true end
    end
    return false
end
local function Bound(key) return mock.Override(key) end
-- Visible parts of the block above the ring: its bar, dots and prompts.
local function TopArt()
    local found = 0
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            local atlas = rawget(region, "atlas")
            if frame:IsVisible() and region.shown and (atlas == "gamepad-radial-menu-toptext"
                or atlas and atlas:match("^gamepad%-radialgamemenu%-cursorbg")
                or region.text == "LB" or region.text == "RB") then found = found + 1 end
        end
    end
    return found
end
-- Nothing shows below the ring: no bar and no hint.
local AIM_HINT = "Right stick: aim and release"
local function NothingBelow()
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            assert(not (frame:IsVisible() and region.shown
                and rawget(region, "atlas") == "gamepad-radial-menu-bottomtext"), "a bottom bar")
        end
    end
    assert(not Shown(AIM_HINT) and not Shown("Launcher: close") and not Shown("B Close"), "a hint shows")
end
local function Closed()
    assert(not ring:IsShown() and not Drawn() and #mock.overrides == 0)
    assert(not ring:GetAttribute("waiting"))
end

local function Entries(prefix, count)
    local entries = {}
    for index = 1, count do
        entries[index] = { title = prefix .. index, icon = index, activate = noOp }
    end
    return entries
end
local function Spec(id, title, entries, more)
    return { version = 1, id = id, title = title,
        groups = { { title = "Main", entries = entries }, more } }
end

-- Malformed and duplicate requests change nothing.
local function Refused(method, spec)
    local frames, attributes = #mock.frames, 0
    for _ in pairs(ring.attributes) do attributes = attributes + 1 end
    local ok, reason = DeckCentered[method](DeckCentered, spec)
    assert(ok == false and type(reason) == "string")
    local after = 0
    for _ in pairs(ring.attributes) do after = after + 1 end
    assert(#mock.frames == frames and after == attributes, "a refused request changed state")
end
for _, spec in ipairs({
    Spec("bad id", "Bad", {}),
    Spec(nil, "Bad", {}),
    { version = 2, id = "Bad", title = "Bad", groups = {} },
    Spec("Bad", "Bad", { { title = "Nothing", icon = 1 } }),
    Spec("Bad", "Bad", { { title = "Two", icon = 1, spell = 1, activate = noOp } }),
    Spec("Bad", "Bad", { { title = "Unit", icon = 1, unit = "target" } }),
}) do
    Refused("RegisterWheel", spec)
end
-- Fixed slots with gaps are the core's own; an addon's list may not have holes.
local gaps = Spec("Gaps", "Gaps", { [1] = { title = "One", icon = 1, spell = 1 },
    [3] = { title = "Three", icon = 1, spell = 3 } })
gaps.groups[1].fixed = true
Refused("RegisterWheel", gaps)
Refused("RegisterWheel", "no table")
Refused("UpdateWheel", Spec("Unknown", "Unknown", {}))
assert(not DeckCenteredWheel_Bad)

local first = Spec("Tools", "Tools", Entries("Tool ", 10))
assert(DeckCentered:RegisterWheel(first) == true)
first.groups[1].entries[1].title = "Changed by the caller"
assert(DeckCentered:RegisterWheel(Spec("Single", "Single", Entries("Only ", 1))))
Refused("RegisterWheel", Spec("Tools", "Replaced", {}))
local launcher = assert(DeckCenteredWheel_Tools)
assert(launcher.protected)
Closed()

local command = "CLICK DeckCenteredWheel_Tools:LeftButton"
mock.saved.PAD3 = command
mock.saved.PADRSHOULDER, mock.saved.PADLSHOULDER, mock.saved.PAD2 = "RIGHT", "LEFT", "BACK"
local function Page(number)
    assert(ring:IsShown() and ring:GetAttribute("page") == number)
    assert(Shown("Main  " .. number .. "/2"), "page " .. number .. " not drawn")
end

for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)

    mock.Tap("PAD3")
    Page(1)
    assert(not Shown("Tools") and Shown("Tool 1") and not Shown("Tool 9") and not Shown("Changed by the caller"))
    assert(Bound("PAD2") and Bound("PADLSHOULDER") and Bound("PADRSHOULDER"))
    NothingBelow()
    assert(TopArt() == 5, "no top block: " .. TopArt())
    mock.Tap("PADRSHOULDER")
    Page(2)
    assert(Shown("Tool 9") and not Shown("Tool 1"))
    mock.Tap("PADRSHOULDER")
    Page(1)
    mock.Tap("PADLSHOULDER")
    Page(2)
    mock.Tap("PAD2")
    Closed()
    assert(GetBindingAction("PAD2") == "BACK", "B returns to gameplay")

    -- Reopening starts on the first page, and the launcher cancels.
    mock.Tap("PAD3")
    Page(1)
    mock.Tap("PAD3")
    Closed()

    -- A crossbar macro clicks once; its release does nothing.
    mock.Macro("DeckCenteredWheel_Tools")
    Page(1)
    mock.Click("DeckCenteredWheel_Tools", "Macro", true)
    mock.Click("DeckCenteredWheel_Tools", "LeftButton", false)
    Page(1)
    mock.Macro("DeckCenteredWheel_Tools")
    Closed()

    -- Held shoulders stay with gameplay until released.
    mock.held.PADRSHOULDER = true
    mock.Tap("PAD3")
    assert(Bound("PADLSHOULDER") and Bound("PAD2") and not Bound("PADRSHOULDER"))
    assert(GetBindingAction("PADRSHOULDER") == "RIGHT", "gameplay keeps the held button's release")
    mock.Update()
    assert(not Bound("PADRSHOULDER"))
    mock.Release("PADRSHOULDER")
    assert(ring:GetAttribute("page") == 1, "the release went to gameplay")
    mock.Update()
    assert(Bound("PADRSHOULDER"), "a released button is taken")
    mock.Tap("PADRSHOULDER")
    assert(ring:GetAttribute("page") == 2, "the next press pages")
    mock.Tap("PAD2")
    Closed()

    -- One page leaves the shoulders alone.
    mock.saved.F1 = "CLICK DeckCenteredWheel_Single:LeftButton"
    mock.Tap("F1")
    assert(Shown("Only 1") and Bound("PAD2") and not Bound("PADLSHOULDER") and not Bound("PADRSHOULDER"))
    assert(not Shown("Single") and not Shown("Main") and TopArt() == 0, "a top block on one page")

    -- Another launcher replaces the open wheel, on its first page.
    mock.Tap("PAD3")
    Page(1)
    assert(not Shown("Only 1") and Bound("PADRSHOULDER"))
    mock.Tap("PADRSHOULDER")
    mock.Tap("F1")
    assert(Shown("Only 1") and not Bound("PADRSHOULDER"))
    assert(not Shown("Main  2/2") and TopArt() == 0, "a top block left over")

    -- An ineligible launcher leaves the open wheel alone.
    mock.pad = false
    mock.Tap("PAD3")
    mock.pad = true
    assert(Shown("Only 1") and ring:IsShown())
    mock.Tap("PAD2")
    Closed()

    -- The launcher's own key keeps its binding.
    mock.saved.PAD2 = "CLICK DeckCenteredWheel_Single:LeftButton"
    mock.Tap("PAD2")
    mock.Update()
    assert(ring:IsShown() and not Bound("PAD2"))
    assert(Shown("Only 1") and not Shown(AIM_HINT) and not Shown("Launcher: close"), "a hint shows")
    mock.Tap("PAD2")
    Closed()
    mock.saved.PAD2 = "BACK"

    -- Without a controller or with the UI hidden, nothing opens, now or later.
    mock.pad = false
    mock.Tap("PAD3")
    mock.pad = true
    Closed()
    mock.Engine(UIParent.Hide, UIParent)
    mock.Tap("PAD3")
    Closed()
    mock.Engine(UIParent.Show, UIParent)
    Closed()

    -- Hiding the whole UI closes the wheel for good.
    mock.Tap("PAD3")
    mock.Engine(UIParent.Hide, UIParent)
    mock.Engine(UIParent.Show, UIParent)
    Closed()
end

-- A fight starting with the wheel open leaves it open and usable.
mock.SetCombat(false)
mock.Tap("PAD3")
mock.Tap("PADRSHOULDER")
mock.SetCombat(true)
Page(2)
mock.Tap("PADRSHOULDER")
Page(1)
assert(not DeckCentered:OpenWheel({ version = 1, title = "Ordinary",
    groups = { { title = "Group", entries = {} } } }))
Page(1)
mock.Tap("PAD2")
Closed()
mock.SetCombat(false)

-- Another UI having input refuses the launcher outside combat.
for _, owner in ipairs({
    function(on) blocker:SetShown(on) end,
}) do
    owner(true)
    mock.Tap("PAD3")
    Closed()
    owner(false)
    Closed()
end
mock.Tap("PAD3")
assert(ring:IsShown())
ns.ClaimInput("window")
Closed()

-- Contents are fixed during combat; only the last update applies after it.
local function Slot(wheel, page, slot, field)
    return ring:GetAttribute("w" .. wheel .. "-" .. page .. "-" .. slot .. "-" .. field)
end
mock.Tap("PAD3")
mock.SetCombat(true)
assert(DeckCentered:UpdateWheel(Spec("Tools", "Second", Entries("Second ", 3))) == true)
assert(DeckCentered:UpdateWheel(Spec("Tools", "Third", {
    { title = "Spell", icon = 1, spell = "Renew" },
    { title = "Item", icon = 1, item = 6948 },
    { title = "Macro", icon = 1, macro = "/sit" },
    { icon = 1, unit = "party1" },
    { title = "Heal", icon = 1, unit = "party2", spell = 139 },
    { title = "Off", icon = 1, spell = 1, disabled = true },
    { title = "Callback", icon = 1, activate = noOp },
    { title = "Named item", icon = 1, item = "Hearthstone" },
})) == true)
assert(DeckCentered:RegisterWheel(Spec("Late", "Late", Entries("Late ", 1))) == true)
Refused("RegisterWheel", Spec("Late", "Late twice", {}))
Refused("UpdateWheel", Spec("Tools", "Bad", { { title = "Bad", icon = 1 } }))
assert(not DeckCenteredWheel_Late)
Page(1)
assert(Shown("Tool 1") and ring:GetAttribute("w1-pages") == 2 and Slot(1, 1, 1, "kind") == "activate")
mock.SetCombat(false)
assert(not ring:IsShown(), "an update closes the wheel it replaces")
assert(DeckCenteredWheel_Late)
mock.Tap("PAD3")
assert(Shown("Macro") and Shown("Name of party1") and not Shown("Second 1"))
assert(not Shown("Third") and TopArt() == 0, "one page has no title")
assert(ring:GetAttribute("w1-pages") == 1 and not Bound("PADRSHOULDER"))
for slot, expected in ipairs({
    { "spell", "Renew" }, { "item", "item:6948" }, { "macro", "/sit" }, { "target", nil, "party1" },
    { "spell", 139, "party2" }, {}, { "activate" }, { "item", "Hearthstone" },
}) do
    assert(Slot(1, 1, slot, "kind") == expected[1] and Slot(1, 1, slot, "value") == expected[2]
        and Slot(1, 1, slot, "unit") == expected[3], "slot " .. slot)
end
assert(Slot(1, 2, 1, "kind") == nil, "attributes of removed pages are cleared")
mock.Tap("PAD2")
Closed()

-- Outside combat an update applies at once.
assert(DeckCentered:UpdateWheel(Spec("Tools", "Fourth", Entries("Fourth ", 1))))
assert(Slot(1, 1, 1, "kind") == "activate" and Slot(1, 1, 2, "kind") == nil)

-- The documented registration, key binding and macro work as written.
local docs = assert(io.open("DEVELOPMENT.md", "r")):read("*a"):gsub("\r", "")
local section = assert(docs:match("\n### Combat%-safe wheels\n(.-)\n### "))
local snippet = assert(section:match("```lua\n(.-)\n```"))
local declared = assert(section:match('<Binding name="(.-)"'))
local macro = assert(section:match("\n/click (%S+) Macro\n"))
local printed
print = function(message) printed = message end
assert(loadstring(snippet))()
assert(DeckCenteredWheel_MyAddonTools and declared == "CLICK DeckCenteredWheel_MyAddonTools:LeftButton"
    and macro == "DeckCenteredWheel_MyAddonTools" and _G["BINDING_NAME_" .. declared] == "My tools wheel")
assert(printed == nil)
mock.saved.F2 = declared
for _, open in ipairs({ function() mock.Tap("F2") end, function() mock.Macro(macro) end }) do
    open()
    assert(Shown("Hearthstone") and Shown("Dance") and Shown("Name of party1"))
    assert(not Shown("My tools") and TopArt() == 0, "one page has no title")
    mock.Tap("PAD2")
    Closed()
end

-- No wheel opened here has a glow, as the game's radial.
for _, frame in ipairs(mock.frames) do assert(not frame.template:find("Glow"), "a glow on a wheel") end
io.write("secure wheel: ok\n")
