-- DeckCentered_Minimap: the switches on their own subpage, registered with the
-- core's real registry. Simulation only: see tests/lib/minimap_mock.lua.
local function World(options, saved)
    local M = assert(loadfile("tests/lib/minimap_mock.lua"))()
    M.Load(options, saved)
    return M
end

-- On by default, on a subpage of its own.
local M = World()
assert(DeckMinimapDB.enabled == true and M.Ring().frame:IsVisible() and not M.BarSeen(M.EXPERIENCE))
assert(#M.core.providers == 1)
local provider = M.core.providers[1]
assert(provider.id == "DeckMinimap" and provider.name == "DeckCentered: Minimap" and #provider.controls == 3)
local switch = M.Switch()
assert(switch.kind == "toggle" and switch.default == true and switch.label == "Show experience ring around the minimap")

-- It works at once in both directions, also in combat.
for _, combat in ipairs({ false, true }) do
    M.Combat(combat)
    switch.set(false)
    assert(switch.get() == false and DeckMinimapDB.enabled == false)
    assert(not M.Ring().frame:IsVisible() and M.BarSeen(M.EXPERIENCE))
    switch.set(true)
    assert(switch.get() == true and M.Ring().frame:IsVisible() and not M.BarSeen(M.EXPERIENCE))
    assert(#M.errors == 0, M.errors[1])
end

-- Saved account-wide: the TOC names one account variable and no character one,
-- and a later login reads it.
switch.set(false)
local toc = assert(io.open("DeckCentered_Minimap/DeckCentered_Minimap.toc")):read("*a")
assert(toc:find("## SavedVariables: DeckMinimapDB", 1, true) and not toc:find("PerCharacter"))
assert(toc:find("## Dependencies: DeckCentered", 1, true))
M = World(nil, DeckMinimapDB)
assert(M.Switch().get() == false and not M.Ring().frame:IsVisible() and M.BarSeen(M.EXPERIENCE))
M.Fire("PLAYER_XP_UPDATE", "player")
assert(not M.Ring().frame:IsVisible())

-- German.
M = World({ locale = "deDE" })
assert(M.Switch().label == "Erfahrungsring um die Minikarte anzeigen")

-- Where the ring cannot be drawn, the switch changes nothing and raises nothing.
M = World({ noRenderMode = true })
M.Switch().set(false)
M.Switch().set(true)
assert(M.BarSeen(M.EXPERIENCE))

-- The drawer's two switches: on by default, account-wide, at once in both
-- directions and each on its own.
local World_ = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()
local ACCESS, ICONS = "Use the addon drawer with the controller", "Move addon icons from the minimap to the drawer"
local function Drawer(spec)
    spec = spec or {}
    spec.addons = { { name = "Notes", compartment = true } }
    spec.icons = { { name = "Lonely" } }
    local W = World_(spec)
    local rows = assert(loadfile("tests/lib/settings_rows.lua"))()(W.core)
    return W, rows.Find(ACCESS), rows.Find(ICONS)
end
local function Access(W)
    W.OpenRadial()
    local entry = W.Entry() ~= nil
    W.radial:Hide()
    W.drawer:OpenMenu()
    local right = W.Select("Notes").second.buttonName == "RightButton"
    assert(entry == right, "entry and select go together")
    return entry
end
local function Icons(W)
    W.Settle()
    local hidden = not W.lib.objects.Lonely:IsShown()
    assert(W.Listed("Lonely") == (hidden and 1 or 0))
    return hidden
end

local W, access, icons = Drawer()
assert(DeckMinimapDB.drawerAccess == true and DeckMinimapDB.hideIcons == true)
assert(access.kind == "toggle" and access.default == true and access.get() == true)
assert(icons.kind == "toggle" and icons.default == true and icons.get() == true)
assert(Access(W) and Icons(W))
for _, ring in ipairs({ true, false }) do
    W.core.providers[1].controls[1].set(ring)
    for _, a in ipairs({ false, true }) do
        for _, i in ipairs({ false, true }) do
            access.set(a)
            icons.set(i)
            assert(access.get() == a and icons.get() == i and DeckMinimapDB.enabled == ring)
            assert(Access(W) == a and Icons(W) == i, "each on its own")
            assert(W.Ring().frame:IsVisible() == ring)
        end
    end
end
access.set(false)
assert(Icons(W), "the icons stay hidden")
icons.set(false)

-- Another character reads the same account variable.
W, access, icons = Drawer({ saved = DeckMinimapDB })
assert(access.get() == false and icons.get() == false and not Access(W) and not Icons(W))

-- Where the ring cannot be drawn, the drawer's parts work all the same.
W, access, icons = Drawer({ noRenderMode = true })
assert(not W.Ring() and Access(W) and Icons(W))
access.set(false)
icons.set(false)
assert(not Access(W) and not Icons(W))

-- German.
W = Drawer({ locale = "deDE" })
local rows = assert(loadfile("tests/lib/settings_rows.lua"))()(W.core)
assert(rows.Find("Addon-Fach mit dem Controller bedienen") and rows.Find(
    "Addon-Symbole von der Minikarte ins Addon-Fach verlegen"))

io.write("minimap settings: ok\n")
