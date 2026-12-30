-- DeckCentered_Minimap: the switch on its own subpage, registered with the
-- core's real registry. Simulation only: see tests/lib/minimap_mock.lua.
local function World(options, saved)
    local M = assert(loadfile("tests/lib/minimap_mock.lua"))()
    M.Load(options, saved)
    return M
end

-- On by default, on a subpage of its own with this one switch.
local M = World()
assert(DeckMinimapDB.enabled == true and M.Ring().frame:IsVisible() and not M.BarSeen(M.EXPERIENCE))
assert(#M.core.providers == 1)
local provider = M.core.providers[1]
assert(provider.id == "DeckMinimap" and provider.name == "DeckCentered: Minimap" and #provider.controls == 1)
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

io.write("minimap settings: ok\n")
