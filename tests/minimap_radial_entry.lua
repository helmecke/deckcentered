-- DeckCentered_Minimap: the "Addons" entry on the gamepad radial. Simulation
-- only: see tests/lib/minimap_drawer_mock.lua.
local World = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()
local NOTES = { { name = "Notes", compartment = true } }

local function Fresh(spec)
    spec = spec or {}
    spec.addons = spec.addons or NOTES
    return World(spec)
end

-- Only on the page of Calendar and Clock, in the last free place: below Clock,
-- leaving the first free one to Questie Gamepad.
local M = Fresh()
for _, page in ipairs({ 1, 2 }) do
    M.OpenRadial(page)
    assert(not M.Entry(), "only the right page shows the entry")
    M.radial:Hide()
end
M.OpenRadial(3)
local entry = M.Entry()
assert(entry and entry.place == 8 and entry.label.text == "Addons" and entry.icon.texture)
assert(entry.frame.parent == UIParent and entry.icon.desaturated == false and entry.frame.alpha < 1)
assert(entry.frame.width == 38 and entry.frame.height == 38, "as wide as the radial's plain icons")
assert(not (entry.art and entry.art.shown), "disabled art outside combat")
M.Turn(2)
M.Frame()
assert(not M.Entry())
M.Turn(3)
M.Frame()
assert(M.Entry())

-- It is aimed at like the game's entries.
M.Stick(8)
assert(M.Entry().frame.alpha == 1 and M.radial.SegmentHighlight.desaturated == false)
M.Turn(1)
M.Frame()
assert(M.radial.SegmentHighlight.desaturated == true, "the game's own state is back over an empty place")
M.radial:Hide()

-- Questie Gamepad draws over the first free place: picking there opens nothing.
M.OpenRadial(3)
M.Stick(3)
M.Stick(0)
M.Frame()
assert(M.radial:IsShown() and M.Lists() == 0)

-- Cancel: nothing opens and the radial stays.
M.Stick(8)
M.Cancel()
M.radial.lastDistanceSq = 0
M.Frame()
M.radial.isCancelled = false
M.Frame()
M.Frame()
assert(M.radial:IsShown() and M.Lists() == 0)

-- A pick, also a short flick seen in one frame only: the radial closes, and the
-- list opens once, a frame later, with its first
-- row selected.
M.Stick(8)
M.Stick(0)
assert(not M.radial:IsShown() and M.Lists() == 0 and not M.Entry(), "dismiss before opening")
M.Frame()
M.Frame()
assert(M.Lists() == 1 and select(2, M.Shown()) == "Notes")

-- While the radial's bindings are still active, nothing opens and nothing is
-- tried again.
M.OpenRadial()
M.Stick(8)
GamepadMode.IsBindingGroupActive = function() return true end
M.Stick(0)
M.Settle()
assert(M.Lists() == 1 and not M.radial:IsShown() and not M.List())
GamepadMode.IsBindingGroupActive = function() return M.bound end

-- The game's entries work and the radial's tables stay as they were.
for index, key in pairs({ [1] = "time", [2] = "calendar", [5] = "pvp" }) do
    M.OpenRadial()
    M.Stick(index)
    M.Stick(0)
    M.Settle()
    assert(M.used[#M.used] == key and M.Lists() == 1, key)
end
local pages = 0
for _ in pairs(M.radial.mainMenuPages) do pages = pages + 1 end
local count = 0
for index, key in pairs(M.right.buttons) do
    count = count + 1
    assert(({ [1] = "time", [2] = "calendar", [5] = "pvp" })[index] == key)
end
assert(pages == 3 and count == 3 and M.radial.mainMenuPages[3] == M.right)

-- A page with fewer than two free places shows no entry.
M = Fresh()
for i = 3, 7 do
    if i ~= 5 then M.right.buttons[i] = "other" end
end
M.OpenRadial()
assert(not M.Entry(), "one free place")
M.radial:Hide()
M.right.buttons[7] = nil
M.OpenRadial()
assert(M.Entry() and M.Entry().place == 8, "two free places")

-- Nothing in the drawer: the game shows no button, and there is no entry.
M = Fresh({ addons = {} })
assert(not M.drawer:IsShown())
M.OpenRadial()
assert(not M.Entry())
M.Stick(8)
M.Stick(0)
M.Settle()
assert(M.Lists() == 0 and M.radial:IsShown())

-- No entry without the controller interface, the switch or the drawer.
M = Fresh()
M.gamepad = false
M.OpenRadial()
assert(not M.Entry())
M = Fresh({ saved = { drawerAccess = false } })
M.OpenRadial()
assert(not M.Entry())
M = Fresh({ without = { drawer = true } })
M.OpenRadial()
assert(not M.Entry() and #M.errors == 0)

-- No entry over an open menu, and none once the controller is gone.
M = Fresh()
M.OpenRadial()
M.menuOpen = true
M.Frame()
assert(not M.Entry())
M.menuOpen = false
M.Frame()
assert(M.Entry())
M.Fire("GAME_PAD_DISCONNECTED")
M.Frame()
assert(not M.Entry())

-- In combat the entry stays, greyed out, and a pick does nothing, then or later.
M = Fresh()
M.OpenRadial()
M.Combat(true)
M.Frame()
entry = M.Entry()
assert(entry and entry.icon.desaturated and entry.label.textColor[1] == 0.5)
-- The radial's disabled art, placed and turned as on its own places.
local function Art(step)
    local art = M.Entry().art
    assert(art and art.shown and art.atlas == "gamepad-radial-menu-disabled" and art.atlasSize, step)
    local place = M.Entry().place
    assert(art.point[1] == "CENTER" and art.point[2] == M.radial.Background and art.point[4] == place * 10
        and art.point[5] == -place and art.rotation == place / 10, step .. ": misplaced")
    assert(art.layer == "BACKGROUND", step .. ": over the icon")
end
Art("combat")
M.Turn(1)
M.Frame()
assert(not M.Entry())
M.Turn(3)
M.Frame()
Art("page changed back")
M.Stick(8)
assert(M.radial.SegmentHighlight.desaturated == true)
M.Stick(0)
M.Settle()
assert(M.radial:IsShown() and M.Lists() == 0 and M.Entry())
assert(not M.blocked, "no secure call is tried in combat")
M.Combat(false)
M.Settle()
assert(M.Lists() == 0, "nothing opens after the fight")
entry = M.Entry()
assert(entry.icon.desaturated == false and entry.label.textColor[1] == 1)
assert(not entry.art.shown, "disabled art after the fight")
M.Stick(8)
M.Stick(0)
M.Settle()
assert(M.Lists() == 1)

-- Combat starting between the pick and the list's frame opens nothing.
M = Fresh()
M.OpenRadial()
M.Stick(8)
M.Stick(0)
M.Combat(true)
M.Settle()
M.Combat(false)
M.Settle()
assert(M.Lists() == 0)

-- A client without a part of the list has no entry, and the game's drawer is
-- never opened.
M = Fresh({ without = { list = true } })
M.OpenRadial()
assert(not M.Entry() and #M.errors == 0)
M = Fresh()
M.missing["gamepad-largecursor-white"] = true
M.OpenRadial()
assert(not M.Entry() and M.opened == 0)

-- Without the place's geometry or the art the entry is drawn as before.
for name, lack in pairs({
    offset = function() for _, segment in ipairs(M.radial.SegmentList) do segment.GetSegmentRotationAndOffset = nil end end,
    background = function() M.radial.Background = nil end,
    atlas = function() M.missing["gamepad-radial-menu-disabled"] = true end,
}) do
    M = Fresh()
    lack()
    M.OpenRadial()
    M.Combat(true)
    M.Frame()
    entry = M.Entry()
    assert(entry and entry.icon.desaturated and not (entry.art and entry.art.shown) and #M.errors == 0, name)
    M.Combat(false)
end

assert(#M.errors == 0, M.errors[1])
io.write("minimap radial entry: ok\n")
