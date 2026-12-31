-- DeckCentered_Minimap: the controller list made of the addon drawer's entries.
-- Simulation only: see tests/lib/minimap_drawer_mock.lua.
local World = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()

local M = World({
    addons = { { name = "Notes", compartment = true },
        { name = "ForeverDungeonJournal", title = "DungeonJournal", compartment = true } },
    icons = { { name = "Questie", compartment = true }, { name = "ForeverDungeonJournal" },
        { name = "Lonely" } },
})
local seen = {}
local function Own(text)
    return { text = text, icon = "atlas-own",
        func = function(data, input, menu)
            M.clicks[#M.clicks + 1] = { name = text, first = data, second = input, third = menu }
        end,
        -- As the library's entries do, they read the name from the second
        -- argument, the menu's element description.
        funcOnEnter = function(row, description)
            assert(description.text == row.label.text)
            seen[#seen + 1] = "enter " .. description.text
        end,
        funcOnLeave = function(row, description)
            assert(description.text == row.label.text)
            seen[#seen + 1] = "leave " .. description.text
        end }
end
M.drawer:RegisterAddon(Own("zeta"))
M.drawer:RegisterAddon(Own("|Haddon:x|hAlpha|h"))
M.drawer:RegisterAddon({ text = "Broken", func = function() error("broken addon") end })
M.Settle()

-- What the drawer holds, as it is before the list.
local registered = {}
for index, data in ipairs(M.drawer.registeredAddons) do registered[index] = data end
local function Untouched()
    assert(#M.drawer.registeredAddons == #registered)
    for index, data in ipairs(registered) do assert(M.drawer.registeredAddons[index] == data, "reordered") end
    assert(M.opened == 0, "the game's drawer stays closed")
end

local function Open()
    assert(M.ns.OpenAddonList())
    return M.Shown()
end

-- Picking does what a left click does: on the library icon where the addon has
-- one, else on the drawer entry.
local texts, selected = Open()
local shown = table.concat(texts, ",")
assert(selected == texts[1])
local frame, rows = M.List()
assert(frame.point[2] == M.drawer, "at the drawer button")
for index, row in ipairs(rows) do
    local _, entry = M.Listed(texts[index])
    assert(row.icon.shown == (entry.icon ~= nil), texts[index])
    if entry.icon then assert(row.icon.texture == entry.icon or row.icon.atlas == entry.icon) end
end
M.Tap("PAD2")
Untouched()

local function Click(text)
    Open()
    local got = M.Choose(text)
    assert(got and got.name ~= nil, text)
    return got, frame
end
-- Questie has its own drawer entry and an icon: the icon gets the click.
local got = Click("Questie")
assert(got.name == "Questie" and got.first == M.lib.objects.Questie and got.second == "LeftButton")
-- An icon named after the folder of a TOC entry with another title.
got = Click("DungeonJournal")
assert(got.name == "ForeverDungeonJournal" and got.first == M.lib.objects.ForeverDungeonJournal
    and got.second == "LeftButton")
-- A library icon that this module added to the drawer.
got = Click("Lonely")
assert(got.first == M.lib.objects.Lonely and got.second == "LeftButton")
-- Entries from the TOC and from RegisterAddon without an icon.
got = Click("Notes")
assert(got.name == "Notes" and got.second.buttonName == "LeftButton" and got.third == frame)
got = Click("zeta")
assert(got.first == select(2, M.Listed("zeta")) and got.second.buttonName == "LeftButton" and got.third == frame)

-- The entries' tooltips follow the selection.
seen = {}
Open()
M.Tap("PADDUP")
assert(seen[#seen] == "enter zeta", "the last row")
M.Tap("PADDDOWN")
assert(seen[#seen - 1] == "leave zeta" and seen[#seen]:find("Alpha"))
M.Tap("PADDUP")
M.Tap("PAD2")
assert(seen[#seen] == "leave zeta", "left when the list closes")

-- An entry that raises an error: the list is closed and the keys are free.
Open()
M.Choose("Broken")
assert(#M.errors == 1 and M.errors[1]:find("broken addon") and not M.List() and M.Bound() == 0)
M.errors[1] = nil

-- An entry without a name, which another addon may register, does not keep the
-- others from being listed.
M.drawer.registeredAddons[#M.drawer.registeredAddons + 1] = { func = function() end }
assert(M.ns.OpenAddonList())
assert(#M.Shown() == #registered + 1 and M.Shown()[1] == "")
M.Tap("PAD2")
table.remove(M.drawer.registeredAddons)

-- The same addons, names and order as the game's menu, which sorts the list it
-- holds.
Untouched()
M.drawer:OpenMenu()
local names = {}
for index, element in ipairs(M.entries) do names[index] = element.text end
assert(table.concat(names, ",") == shown, shown)
assert(#M.errors == 0, M.errors[1])

io.write("minimap drawer list: ok\n")
