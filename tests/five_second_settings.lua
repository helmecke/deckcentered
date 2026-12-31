-- DeckCentered_FiveSecondRule: the switch on its own subpage, registered with
-- the core's real registry. Simulation only: see
-- tests/lib/five_second_mock.lua.
local function World(options, saved)
    local M = assert(loadfile("tests/lib/five_second_mock.lua"))()
    return M.Load(options, saved)
end
local function Near(a, b) return a and math.abs(a - b) < 1e-9 end

-- On by default, on a subpage of its own.
local M = World()
assert(DeckFiveSecondRuleDB.enabled == true)
assert(#M.core.providers == 1)
local provider = M.core.providers[1]
assert(provider.id == "DeckFiveSecondRule" and provider.name == "DeckCentered: Five Second Rule")
assert(#provider.controls == 1)
local switch = provider.controls[1]
assert(switch.kind == "toggle" and switch.default == true and switch.get() == true)
assert(switch.label == "Show the five second rule on the mana bar")
M.Cast(M.Mana())
assert(M.Marker() == 0)

-- At once in both directions, also while it moves; the combat case has a
-- hidden mana cost.
for _, cost in ipairs({ 100, M.Secret() }) do
    M.Cast(M.Mana(cost))
    M.Advance(1)
    switch.set(false)
    assert(switch.get() == false and DeckFiveSecondRuleDB.enabled == false and not M.Marker())
    M.Advance(1)
    switch.set(true)
    assert(Near(M.Marker(), 0.4), "the time ran on")
    switch.set(false)
    M.Cast(M.Mana(cost))
    assert(not M.Marker(), "later spells show none")
    M.Advance(6)
    switch.set(true)
    assert(not M.Marker(), "nothing left over")
end

-- Saved account-wide: the TOC names one account variable and no character one,
-- and another character's login reads it.
switch.set(false)
local toc = assert(io.open("DeckCentered_FiveSecondRule/DeckCentered_FiveSecondRule.toc")):read("*a")
assert(toc:find("## SavedVariables: DeckFiveSecondRuleDB", 1, true) and not toc:find("PerCharacter"))
assert(toc:find("## Dependencies: DeckCentered", 1, true))
M = World(nil, DeckFiveSecondRuleDB)
assert(M.core.providers[1].controls[1].get() == false)
M.Cast(M.Mana())
assert(not M.Marker())

-- German.
M = World({ locale = "deDE" })
assert(M.core.providers[1].controls[1].label == "Fünf-Sekunden-Regel am Manabalken anzeigen")

io.write("five second settings: ok\n")
