-- DeckCentered_Minimap: the controller's select in the addon drawer. Simulation
-- only: see tests/lib/minimap_drawer_mock.lua.
local World = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()

local function Setup(spec)
    spec = spec or {}
    spec.addons = { { name = "Notes", compartment = true } }
    spec.icons = { { name = "Questie", compartment = true } }
    local M = World(spec)
    M.drawer:RegisterAddon({ text = "Own", func = function(data, input, menu)
        M.clicks[#M.clicks + 1] = { name = "Own", first = data, second = input, third = menu }
    end })
    M.drawer:OpenMenu()
    return M
end

-- The button name each kind of entry's click function received. An entry from
-- the TOC or from RegisterAddon gets the data, the input and the menu; the
-- library hands on the menu and the button.
local function Button(got)
    if got.name == "Questie" then return got.second end
    return got.second.buttonName
end
local ENTRIES = { "Notes", "Own", "Questie" }

-- Select is a right click, with the entry's data and the menu.
local M = Setup()
for _, text in ipairs(ENTRIES) do
    local got, element, menu = M.Select(text)
    assert(Button(got) == "RightButton", text)
    if text == "Questie" then
        assert(got.first == menu, "menu")
    else
        assert(got.first == element.data and got.third == menu and got.second.context == "MouseButton", text)
    end
end

-- Only a left click is taken for the select button.
assert(Button(M.Pick("Notes", "MiddleButton")) == "MiddleButton")

-- The mouse keeps its buttons, with the controller interface on and off, whether
-- the click runs before or after the release is reported.
for _, gamepad in ipairs({ true, false }) do
    for _, clickFirst in ipairs({ true, false }) do
        M.gamepad = gamepad
        for _, buttonName in ipairs({ "LeftButton", "RightButton", "MiddleButton" }) do
            for _, text in ipairs(ENTRIES) do
                assert(Button(M.Mouse(text, buttonName, clickFirst)) == buttonName, text .. " " .. buttonName)
                M.Settle()
            end
        end
    end
end
M.gamepad = false
assert(Button(M.Select("Notes")) == "LeftButton", "without the controller interface nothing changes")

-- A controller press right before and a frame after a mouse click.
M.gamepad = true
assert(Button(M.Select("Notes")) == "RightButton")
assert(Button(M.Mouse("Notes", "LeftButton")) == "LeftButton")
M.Frame()
assert(Button(M.Select("Notes")) == "RightButton")
assert(Button(M.Mouse("Notes", "LeftButton", true)) == "LeftButton")
M.Frame()
assert(Button(M.Select("Notes")) == "RightButton")
-- A second press before the first release has settled stays a mouse press.
M.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
M.Fire("GLOBAL_MOUSE_UP", "LeftButton")
M.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
M.Frame()
assert(Button(M.Pick("Notes")) == "LeftButton")
M.Fire("GLOBAL_MOUSE_UP", "LeftButton")
M.Frame()

-- The switch off: the game's handling, on the open menu and on new ones.
DeckMinimapDB.drawerAccess = false
assert(Button(M.Select("Notes")) == "LeftButton")
M.drawer:OpenMenu()
assert(Button(M.Select("Questie")) == "LeftButton")
for _, element in ipairs(M.entries) do
    assert(element.responder == element.data.func, "the menu is left as the game made it")
end
DeckMinimapDB.drawerAccess = true
M.drawer:OpenMenu()
assert(Button(M.Select("Questie")) == "RightButton")

-- Only the drawer's menu is touched.
local tags = 0
for tag in pairs(M.modify) do
    tags = tags + 1
    assert(tag == "MENU_ADDON_COMPARTMENT", tag)
end
assert(tags == 1 and #M.modify.MENU_ADDON_COMPARTMENT == 1)

-- Without Menu.ModifyMenu only the right click is missing.
M = Setup({ without = { modifyMenu = true } })
assert(Button(M.Select("Notes")) == "LeftButton")
M.OpenRadial()
assert(M.Entry())

assert(#M.errors == 0, M.errors[1])
io.write("minimap drawer select: ok\n")
