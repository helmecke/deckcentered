-- The Quick wheel's page row: the first shown content in the middle, the others
-- after and before it in turn, and every launcher on the start page.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock, ns = H.mock, H.ns

local BINDING = "DECKCENTERED_CUSTOM_WHEEL"
local chat = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) chat[#chat + 1] = message end }
H.Load()
local ring = H.ring

mock.items[1] = { name = "Bread", spell = "food", sub = 5 }
for id = 11, 20 do mock.items[id] = { name = "Errand " .. id, class = 12, spell = "Use" } end
mock.items[601] = { name = "Charm", spell = "Use", equip = "INVTYPE_TRINKET" }
mock.saved.F7 = BINDING
mock.Event("UPDATE_BINDINGS")

local function Read()
    mock.Event("BAG_UPDATE_DELAYED")
    mock.Event("PLAYER_EQUIPMENT_CHANGED", 13, true)
    mock.Update(0.2)
end
-- quests: how many pages they fill, or false for the page switched off.
local function Contents(consumables, quests, equipment)
    DeckCenteredDB.quickWheel = { consumables = consumables, quest = quests ~= false }
    local bag = { 1, 11 }
    if quests == 2 then
        for id = 12, 20 do bag[#bag + 1] = id end
    end
    mock.bag, mock.worn = bag, equipment and { [13] = 601 } or {}
    Read()
    ns.PublishQuickWheel()
end

-- The page shown, told by what it holds. Q2 is the second quest item page.
local PAGES = { C = "Bread", Q = "Errand 11", Q2 = "Errand 19", E = "Charm", W = "Alpha",
    ["-"] = ns.labels.wheelNothing }
local function Page()
    local found
    for letter, text in pairs(PAGES) do
        if H.Shown(text) then
            assert(not found, "two pages at once")
            found = letter
        end
    end
    return assert(found, "no page")
end

-- The pages met by pressing one shoulder once around, from the page shown.
local function Walk(key, count)
    local met = {}
    for index = 1, count do
        mock.Tap(key)
        met[index] = Page()
    end
    return table.concat(met, " ")
end

local GENERAL = {
    key = function() mock.Tap("F7") end,
    macro = function() mock.Macro("DeckCenteredQuickWheel") end,
    old = function() mock.Macro("DeckCenteredCustomWheelLauncher") end,
}
local CONTENT = {
    C = "DeckCenteredQuickWheelConsumables", Q = "DeckCenteredQuickWheelQuestItems",
    E = "DeckCenteredQuickWheelEquipment", W = "DeckCenteredQuickWheelAddonWindows",
}

-- row: the pages from left to right; start: the position of the start page.
local function Check(row, start, case)
    local pages = {}
    for letter in row:gmatch("%S+") do pages[#pages + 1] = letter end
    local count = #pages
    local function Around(step)
        local met = {}
        for index = 1, count do met[index] = pages[(start - 1 + index * step) % count + 1] end
        return table.concat(met, " ")
    end
    for name, launch in pairs(GENERAL) do
        launch()
        assert(ring:IsShown() and Page() == pages[start], case .. ", " .. name .. " opened on " .. Page())
        launch()
        assert(not ring:IsShown(), case .. ", " .. name .. " did not close")
    end
    GENERAL.macro()
    if count > 1 then
        local right, left = Walk("PADRSHOULDER", count), Walk("PADLSHOULDER", count)
        assert(right == Around(1), case .. ": right " .. right)
        assert(left == Around(-1), case .. ": left " .. left)
    else
        assert(not mock.Override("PADRSHOULDER") and not mock.Override("PADLSHOULDER"), case)
    end
    GENERAL.macro()
    for letter, name in pairs(CONTENT) do
        local first
        for index = count, 1, -1 do
            if pages[index] == letter then first = index end
        end
        local said = #chat
        mock.Macro(name)
        if first then
            assert(ring:IsShown() and ring:GetAttribute("page") == first and Page() == letter,
                case .. ": " .. name)
            mock.Macro(name)
        else
            assert(#chat == said + 1, case .. ": no reason from " .. name)
        end
        assert(not ring:IsShown(), case .. ": " .. name .. " left a wheel")
    end
end

local function Both(row, start, case)
    for _, combat in ipairs({ false, true }) do
        mock.SetCombat(combat)
        Check(row, start, case .. (combat and " in combat" or ""))
        mock.SetCombat(false)
        mock.Update(0.2)
    end
end

-- Without addon windows. Each: consumables, quest item pages, equipment, row, start.
for _, case in ipairs({
    { true, 1, true, "E C Q", 2 },
    { true, 2, true, "E C Q Q2", 2 },
    { true, 1, false, "C Q", 1 },
    { true, 2, false, "C Q Q2", 1 },
    { true, false, true, "C E", 1 },
    { true, false, false, "C", 1 },
    { false, 1, true, "Q E", 1 },
    { false, 2, true, "Q Q2 E", 1 },
    { false, 1, false, "Q", 1 },
    { false, 2, false, "Q Q2", 1 },
    { false, false, true, "E", 1 },
    { false, false, false, "-", 1 },
}) do
    Contents(case[1], case[2], case[3])
    Both(case[4], case[5], case[4])
end

-- The titles met going right once around: an unequipped slot empties at once,
-- so the page's content cannot tell there.
local function Titles(count)
    local met = {}
    for index = 1, count do
        mock.Tap("PADRSHOULDER")
        for _, label in ipairs({ ns.labels.wheelConsumables, ns.labels.wheelQuestItems, ns.labels.wheelEquipment }) do
            if H.Shown(label) then met[index] = label end
        end
    end
    return table.concat(met, ", ")
end

-- The open wheel keeps its row and page while gear comes or goes; the next
-- opening places the pages anew.
for _, combat in ipairs({ false, true }) do
    for _, gear in ipairs({ true, false }) do
        Contents(true, 1, not gear)
        mock.SetCombat(combat)
        GENERAL.macro()
        local before = Titles(gear and 2 or 3)
        mock.worn = gear and { [13] = 601 } or {}
        Read()
        assert(ring:IsShown() and Page() == "C" and Titles(gear and 2 or 3) == before, "an open row changed")
        GENERAL.macro()
        mock.SetCombat(false)
        mock.Update(0.2)
        Check(gear and "E C Q" or "C Q", gear and 2 or 1, gear and "gear came" or "gear went")
    end
end

-- A first window registered in a fight: the row changes when the fight ends.
Contents(true, 1, true)
mock.SetCombat(true)
GENERAL.macro()
assert(DeckCentered:RegisterWindow({ version = 1, id = "Alpha", title = "Alpha", icon = 1, open = function() end }))
assert(ring:IsShown() and Walk("PADRSHOULDER", 3) == "Q E C", "the window page came in the fight")
mock.SetCombat(false)
assert(not ring:IsShown())
Check("E C Q W", 2, "a window came")

-- With windows.
for _, case in ipairs({
    { true, 1, true, "E C Q W", 2 },
    { true, 2, true, "E C Q Q2 W", 2 },
    { true, 1, false, "W C Q", 2 },
    { true, 2, false, "W C Q Q2", 2 },
    { true, false, true, "W C E", 2 },
    { true, false, false, "C W", 1 },
    { false, 1, true, "W Q E", 2 },
    { false, 2, true, "W Q Q2 E", 2 },
    { false, 1, false, "Q W", 1 },
    { false, 2, false, "Q Q2 W", 1 },
    { false, false, true, "E W", 1 },
    { false, false, false, "W", 1 },
}) do
    Contents(case[1], case[2], case[3])
    Both(case[4], case[5], case[4])
end

-- A switch changed with the wheel open closes it, and the pages are placed anew.
Contents(true, 1, true)
GENERAL.macro()
DeckCenteredDB.quickWheel = { consumables = false }
ns.PublishQuickWheel()
assert(not ring:IsShown())
Check("W Q E", 2, "consumables switched off")
DeckCenteredDB.quickWheel = { equipment = false }
ns.PublishQuickWheel()
Check("W C Q", 2, "equipment switched off with a usable trinket worn")

-- With everything shown the second of four dots is lit.
local function Lit()
    local dots = {}
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            local atlas = rawget(region, "atlas")
            if frame:IsVisible() and region.shown and atlas and atlas:match("cursorbg") then
                dots[#dots + 1] = { x = region.point[4], lit = atlas:match("neutral$") ~= nil }
            end
        end
    end
    table.sort(dots, function(a, b) return a.x < b.x end)
    for index, dot in ipairs(dots) do dots[index] = dot.lit and "o" or "." end
    return table.concat(dots)
end
Contents(true, 1, true)
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    GENERAL.macro()
    assert(Lit() == ".o..", "dots: " .. Lit())
    GENERAL.macro()
    mock.SetCombat(false)
end

-- A registered wheel keeps its order and opens on its first page, also with a
-- group asking to be the start: that is no public option.
local function Group(title, spell, start)
    return { title = title, start = start, entries = { { title = title, icon = 1, spell = spell } } }
end
assert(DeckCentered:RegisterWheel({ version = 1, id = "Own", title = "Own",
    groups = { Group("First", 1), Group("Second", 2, true), Group("Third", 3) } }))
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    GENERAL.macro()
    H.Open("Own")
    assert(ring:GetAttribute("page") == 1 and H.Shown("First"), "not on page 1")
    mock.Tap("PADRSHOULDER")
    assert(H.Shown("Second"))
    mock.Tap("PADRSHOULDER")
    assert(H.Shown("Third"))
    H.Open("Own")
    assert(not ring:IsShown())
    mock.SetCombat(false)
end
assert(#H.errors == 0, H.errors[1])
print("secure quick order: ok")
