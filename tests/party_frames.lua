-- DeckCentered_PartyFrames: settings, the four frames, their contents and
-- layout. Simulation only: see tests/lib/party_frames_mock.lua.
local function World(options, saved)
    DeckPartyFramesDB = saved
    for i = 1, 4 do _G["DeckPartyFrame" .. i] = nil end
    local M = assert(loadfile("tests/lib/party_frames_mock.lua"))()
    M.Load(options)
    return M
end
local function Party(M, count, fields)
    for i = 1, 4 do M.units["party" .. i] = nil end
    for i = 1, count do M.Join("party" .. i, fields) end
    M.Roster()
end
local function Frame(i) return _G["DeckPartyFrame" .. i] end
local function At(i)
    local point = Frame(i).points[1]
    assert(#Frame(i).points == 1 and point[1] == "BOTTOMLEFT" and point[2] == UIParent)
    return point[4], point[5]
end
local function Positions(...)
    for i, expected in ipairs({ ... }) do
        local x, y = At(i)
        assert(x == expected[1] and y == expected[2],
            ("frame %d at %s,%s, expected %s,%s"):format(i, x, y, expected[1], expected[2]))
    end
end
local function Count()
    local shown = 0
    for i = 1, 4 do if Frame(i):IsVisible() then shown = shown + 1 end end
    return shown
end

-- Defaults, four secure buttons for the party only, and their clicks.
local M = World()
assert(DeckPartyFramesDB.enabled == true and DeckPartyFramesDB.vertical == false)
assert(DeckPartyFramesDB.row == nil and DeckPartyFramesDB.column == nil)
local secure = 0
for _, frame in ipairs(M.frames) do
    if frame.template == "SecureUnitButtonTemplate" then secure = secure + 1 end
    local unit = frame.attributes.unit
    assert(unit ~= "player" and not (unit or ""):find("pet"), "no player or pet frame")
end
assert(secure == 4)
for i = 1, 4 do
    local button = Frame(i)
    assert(button.attributes.unit == "party" .. i)
    assert(button.attributes["*type1"] == "target" and button.attributes["*type2"] == "togglemenu")
    assert(button.clicks[1] == "AnyUp" and button.width == 120 and button.height == 53)
end
assert(Count() == 0, "solo")
Party(M, 2)
assert(Count() == 2, "exactly the party")
for _, region in ipairs(Frame(1).children or {}) do
    assert(not (region.atlas or ""):lower():find("aura"), "no aura art")
end

-- Settings rows.
for _, label in ipairs({ "Classic party frames", "Party frame layout", "Party frame buffs and debuffs",
    "Party frame incoming heals",
    "Party frame range fading", "Party row \226\128\148 Horizontal offset", "Party row \226\128\148 Vertical offset",
    "Party row \226\128\148 Reset placement", "Party column \226\128\148 Horizontal offset",
    "Party column \226\128\148 Vertical offset", "Party column \226\128\148 Reset placement" }) do
    assert(M.Row(label), label)
end

-- Displayed states.
local unit = M.units.party1
unit.name, unit.health, unit.maxHealth, unit.power, unit.maxPower = "Ann", 40, 200, 5, 100
unit.powerType, unit.powerToken = 1, "RAGE"
M.Event("UNIT_HEALTH", "party1")
local one = Frame(1)
assert(one.name.text == "Ann" and one.portrait.portraitOf == "party1")
assert(one.health.value == 40 and one.health.max == 200 and one.power.value == 5 and one.power.max == 100)
assert(one.power.fill.atlas == "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Rage" and one.power.fill.mask)
assert(one.health.fill.atlas == "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health")
assert(one.status.text == "" and not one.portrait.desaturated and not one.target.shown)
unit.dead = true
M.Event("UNIT_HEALTH", "party1")
assert(one.status.text == "Dead" and one.health.value == 0 and one.power.value == 0 and one.portrait.desaturated)
unit.dead, unit.offline = false, true
M.Event("UNIT_CONNECTION", "party1", false)
assert(one.status.text == "Offline" and one.health.value == 0 and one.portrait.desaturated)
unit.offline = false
M.Event("UNIT_CONNECTION", "party1", true)
assert(one.status.text == "" and one.health.value == 40)
M.Event("UNIT_HEALTH", "raid7")
M.Event("UNIT_HEALTH", M.Secret("party1"))
M.target = "party2"
M.Event("PLAYER_TARGET_CHANGED")
assert(not one.target.shown and Frame(2).target.shown, "only the target is marked")

-- Secret values only pass through.
M.combat = true
unit.name, unit.health, unit.maxHealth = M.Secret("Ann"), M.Secret(10), M.Secret(20)
unit.power, unit.maxPower, unit.powerToken = M.Secret(1), M.Secret(2), M.Secret("RAGE")
M.secretTarget, M.target = true, "party1"
M.Event("UNIT_HEALTH", "party1")
M.Event("PLAYER_TARGET_CHANGED")
assert(M.Reveal(one.health.value) == 10 and M.Reveal(one.name.text) == "Ann")
assert(one.power.fill.atlas == "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Mana", "secret power kind")
assert(one.target.shown and one.target.alpha == 1 and Frame(2).target.alpha == 0)
assert(#M.errors == 0)

-- A row is centered, one to four members: 120 wide, 4 apart, 220 up.
M = World()
Party(M, 1)
Positions({ 580, 220 })
Party(M, 2)
Positions({ 518, 220 }, { 642, 220 })
Party(M, 3)
Positions({ 456, 220 }, { 580, 220 }, { 704, 220 })
Party(M, 4)
Positions({ 394, 220 }, { 518, 220 }, { 642, 220 }, { 766, 220 })
-- Someone missing in between: the members there are centered, the other follows.
M.units.party2 = nil
M.Roster()
assert(Count() == 3)
assert(At(1) == 456 and At(3) == 580 and At(4) == 704 and At(2) == 828)

-- A column starts at the bottom left and grows upward, with its own offsets.
assert(M.Activate(M.Row("Party row \226\128\148 Horizontal offset")))
assert(DeckPartyFramesDB.row.x == 8 and DeckPartyFramesDB.row.y == 220)
Party(M, 3)
assert(At(1) == 464)
assert(M.Activate(M.Row("Party frame layout")))
assert(DeckPartyFramesDB.vertical)
Positions({ 24, 220 }, { 24, 277 }, { 24, 334 })
assert(M.Activate(M.Row("Party column \226\128\148 Vertical offset")))
Positions({ 24, 256 }, { 24, 313 }, { 24, 370 })
assert(DeckPartyFramesDB.row.x == 8 and DeckPartyFramesDB.column.y == 256, "independent")

-- Saved values survive a reload; reset returns the default.
M = World(nil, DeckPartyFramesDB)
Party(M, 2)
Positions({ 24, 256 }, { 24, 313 })
assert(M.Activate(M.Row("Party column \226\128\148 Reset placement")))
assert(DeckPartyFramesDB.column == nil)
Positions({ 24, 220 }, { 24, 277 })

-- Fitted to the screen without changing what is saved.
M = World(nil, { vertical = true, column = { x = -500, y = 5000 } })
Party(M, 4)
Positions({ 0, 576 }, { 0, 633 }, { 0, 690 }, { 0, 747 })
assert(DeckPartyFramesDB.column.x == -500 and DeckPartyFramesDB.column.y == 5000)
M = World(nil, { row = { x = 5000, y = -50 } })
Party(M, 2)
Positions({ 1036, 0 }, { 1160, 0 })
UIParent.width = 800
M.Event("DISPLAY_SIZE_CHANGED")
Positions({ 556, 0 }, { 680, 0 })
assert(DeckPartyFramesDB.row.x == 5000)

-- In combat nothing protected is touched; changes apply once, afterwards.
M = World()
Party(M, 3)
M.combat = true
M.units.party3 = nil
M.Roster()
assert(Count() == 2 and At(1) == 456, "the gap stays in combat")
M.Activate(M.Row("Party frame layout"))
M.Event("DISPLAY_SIZE_CHANGED")
assert(At(1) == 456 and #M.errors == 0)
M.Join("party3")
M.units.party3.name = "Late"
M.Roster()
assert(Count() == 3 and Frame(3).name.text == "Late", "unit watch and contents work in combat")
M.units.party3 = nil
M.Roster()
M.combat = false
M.Event("PLAYER_REGEN_ENABLED")
Positions({ 24, 220 }, { 24, 277 })

-- Off, on another character too.
M = World(nil, { enabled = false })
Party(M, 2)
assert(Count() == 0 and not DeckPartyFramesContainer:IsShown() and next(M.drivers) == nil)
assert(M.Activate(M.Row("Classic party frames")) and Count() == 2)
assert(M.Activate(M.Row("Classic party frames")) and Count() == 0)

-- Gamepad UI off, Edit Mode and raids.
M = World()
Party(M, 2)
M.gamepad = false
M.Event("INPUT_DEVICE_INTERFACE_TRANSITION")
assert(Count() == 0)
M.gamepad = true
M.Event("INPUT_DEVICE_INTERFACE_TRANSITION")
assert(Count() == 2)
M.EditMode(true)
assert(Count() == 0)
M.EditMode(false)
assert(Count() == 2)
M.raid = true
M.Roster()
assert(Count() == 0)
M.raid = false
M.Roster()
assert(Count() == 2)
M.combat, M.raid = true, true
M.Roster()
assert(Count() == 0, "the state driver hides them in a fight too")

-- The registered items: explanations, defaults and what depends on what.
M = World()
local enabled, layout = M.Row("Classic party frames"), M.Row("Party frame layout")
local auras = M.Row("Party frame buffs and debuffs")
assert(enabled.default == true and auras.default == true and auras.parent == enabled)
assert(layout.kind == "dropdown" and layout.default == "row" and layout.get() == "row" and layout.parent == enabled)
assert(layout.options[1].value == "row" and layout.options[1].label == "Row"
    and layout.options[2].value == "column" and layout.options[2].label == "Column")
for _, control in ipairs(M.ns.providers[1].controls) do
    assert(control.tooltip and control.tooltip ~= "", control.label)
end
local row, column = M.Row("Party row \226\128\148 Vertical offset"), M.Row("Party column \226\128\148 Vertical offset")
assert(row.parent == layout and column.parent == layout and row.enabled() and not column.enabled())
layout.set("column")
assert(DeckPartyFramesDB.vertical == true and column.enabled() and not row.enabled())
enabled.set(false)
assert(not auras.enabled() and not layout.enabled() and not column.enabled() and not row.enabled())
assert(DeckPartyFramesDB.vertical == true and DeckPartyFramesDB.auras == true, "values are kept")

-- A column saved by the former switch stays a column.
M = World(nil, { vertical = true })
assert(M.Row("Party frame layout").get() == "column" and DeckPartyFramesDB.vertical == true)
Party(M, 2)
Positions({ 24, 220 }, { 24, 277 })

-- A core without sliders and dropdowns keeps the switch.
M = World({ noControls = true }, { vertical = true })
local column_switch = M.Row("Party frames in a column")
assert(column_switch.kind == "toggle" and column_switch.get() == true and not M.Row("Party frame layout"))
assert(M.Row("Party column \226\128\148 Vertical offset").parent == nil and #M.ns.providers[1].controls == 11)
assert(M.Activate(column_switch) and DeckPartyFramesDB.vertical == false)

-- An older core takes the switches and keeps default offsets.
M = World({ oldCore = true })
assert(M.Row("Classic party frames") and M.Row("Party frames in a column"))
assert(not M.Row("Party row \226\128\148 Horizontal offset"))
Party(M, 1)
Positions({ 580, 220 })

-- Aura icons. The mock's engine selects; see its Auras and Icons.
local BUFFS, DEBUFFS = "HELPFUL|PLAYER", "HARMFUL|RAID"
local function Aura(id, fields)
    local aura = { id = id, icon = "icon" .. id, from = "other" }
    for key, value in pairs(fields or {}) do aura[key] = value end
    return aura
end
local function Mine(id, expires) return Aura(id, { from = "player", expires = expires }) end
local function Debuff(id, removable, dispel)
    return Aura(id, { harmful = true, removable = removable, dispel = dispel })
end
local function Ids(M, i, filter)
    local ids = {}
    for _, icon in ipairs(M.Icons(Frame(i))) do
        if not filter or icon.filter == filter then ids[#ids + 1] = icon.id end
    end
    return table.concat(ids, ",")
end

M = World()
Party(M, 2)
for i = 1, 4 do
    local container = assert(M.Container(Frame(i)), "a container per button")
    assert(container.unit == "party" .. i and #container.groups == 2)
    local buffs, debuffs = container.groups[1], container.groups[2]
    assert(buffs.filter == BUFFS and buffs.limit == 5 and buffs.sort == AuraContainerSortMethod.ExpirationOnly)
    assert(debuffs.filter == DEBUFFS and debuffs.limit == 5 and debuffs.layout.forceNewLine)
end
-- Own buffs of any duration (a permanent one too) and removable debuffs only.
M.Auras("party1", { Mine(1), Aura(2, { from = "other", expires = 10 }), Debuff(3, true, "Magic"),
    Debuff(4, false, "Curse"), Aura(5, { from = "player", expires = 3600, count = 3 }) })
assert(Ids(M, 1, BUFFS) == "5,1" and Ids(M, 1, DEBUFFS) == "3", Ids(M, 1))
assert(Ids(M, 2) == "", "each frame its own member")
local icons = M.Icons(Frame(1))
assert(icons[1].texture == "icon5" and icons[1].count == 3 and icons[1].expires == 3600)
assert(icons[2].count == "" and icons[3].dispel == "Magic")
for _, icon in ipairs(icons) do
    assert(icon.width == 20 and icon.height == 20)
    assert(not rawget(icon.frame, "click") and not rawget(icon.frame, "motion"), "no mouse")
    assert(rawget(icon.frame, "cooldown").reverse and rawget(icon.frame, "cooldown").hideNumbers)
    assert(not pcall(function() return icon.frame:GetSize() end), "addon access is denied")
end
-- Six own buffs, one permanent: the shortest five, the permanent one is left out.
M.Auras("party1", { Mine(1), Mine(2, 60), Mine(3, 20), Mine(4, 900), Mine(5, 30), Mine(6, 120) })
assert(Ids(M, 1, BUFFS) == "3,5,2,6,4")
-- In combat secret auras appear, change and go without addon code seeing them.
M.combat = true
M.Auras("party2", { Debuff(7, true, "Poison") })
local icon = M.Icons(Frame(2))[1]
assert(icon.id == 7 and issecretvalue(icon.texture) and M.Reveal(icon.dispel) == "Poison")
M.Auras("party2", {})
assert(Ids(M, 2) == "" and #M.errors == 0)

-- Another character in the same place: the roster update makes the frame follow.
M.Auras("party2", { Mine(8) })
assert(Ids(M, 2) == "8")
M.Join("party2", { auras = { Mine(9) } })
assert(Ids(M, 2) == "8", "the game alone does not notice")
M.Roster()
assert(Ids(M, 2) == "9")
M.Join("party2", { auras = { Mine(10) } })
M.Event("PARTY_MEMBER_ENABLE", "party2")
assert(Ids(M, 2) == "10")
-- Leaving and joining again, also in combat.
M.units.party2 = nil
M.Roster()
assert(Ids(M, 2) == "")
M.Join("party2", { auras = { Mine(11) } })
M.Roster()
assert(Ids(M, 2) == "11" and #M.errors == 0)

-- Placement: above the frame and centered in the row, right of it in the
-- column; the debuff line lies above the buffs and an empty line collapses.
local function Rect(i, id)
    for _, icon in ipairs(M.Icons(Frame(i))) do
        if icon.id == id then return icon.x, icon.y end
    end
    error("no icon " .. id)
end
local function Placed(i, id, x, y)
    local ax, ay = Rect(i, id)
    assert(ax == x and ay == y, ("icon %d at %s,%s, expected %s,%s"):format(id, ax, ay, x, y))
end
M = World()
Party(M, 1)
M.Auras("party1", { Debuff(2, true, "Magic") })
Placed(1, 2, 630, 275)
M.Auras("party1", { Mine(1), Debuff(2, true, "Magic") })
Placed(1, 1, 630, 275)
Placed(1, 2, 630, 297)
M.Auras("party1", { Mine(1), Mine(3) })
Placed(1, 1, 619, 275)
Placed(1, 3, 641, 275)
-- A layout switch moves them with their frames.
M.Activate(M.Row("Party frame layout"))
Placed(1, 1, 148, 225)
Placed(1, 3, 170, 225)
M.Activate(M.Row("Party frame layout"))
Placed(1, 1, 619, 275)
-- In combat or with party targeting open the icons wait as the frames do.
M.combat = true
M.Activate(M.Row("Party frame layout"))
Placed(1, 1, 619, 275)
M.combat = false
M.Event("PLAYER_REGEN_ENABLED")
Placed(1, 1, 148, 225)
M.Sort({ "player", "party1" })
M.Targeting("player")
M.Activate(M.Row("Party frame layout"))
M.Timers()
Placed(1, 1, 148, 225)
M.Targeting(nil)
Placed(1, 1, 619, 275)
assert(#M.errors == 0)

-- Full lines: no icon covers a frame or another icon. At the default offsets
-- the buff line ends below the player and target frames, which start at 295.
local function Overlap(a, b)
    return a.x < b.x + b.width and b.x < a.x + a.width and a.y < b.y + b.height and b.y < a.y + a.height
end
for _, vertical in ipairs({ false, true }) do
    M = World(nil, { vertical = vertical })
    Party(M, 4)
    local rects, icons = {}, 0
    for i = 1, 4 do
        local auras = {}
        for id = 1, 5 do
            auras[#auras + 1] = Mine(id)
            auras[#auras + 1] = Debuff(10 + id, true, "Magic")
        end
        M.Auras("party" .. i, auras)
        local x, y = At(i)
        rects[#rects + 1] = { x = x, y = y, width = 120, height = 53 }
    end
    for i = 1, 4 do
        for _, icon in ipairs(M.Icons(Frame(i))) do
            icons = icons + 1
            for _, other in ipairs(rects) do assert(not Overlap(icon, other), "overlap") end
            rects[#rects + 1] = icon
            if not vertical and icon.filter == BUFFS then
                assert(icon.y >= 273 and icon.y + icon.height <= 295)
            end
        end
    end
    assert(icons == 40)
end

-- The icons' own switch: on by default, saved, and applied at once even in
-- combat and under open targeting. The frames stay.
M = World()
assert(DeckPartyFramesDB.auras == true)
Party(M, 2)
M.Auras("party1", { Mine(1) })
assert(Ids(M, 1) == "1")
assert(M.Activate(M.Row("Party frame buffs and debuffs")))
assert(DeckPartyFramesDB.auras == false and Ids(M, 1) == "" and Count() == 2 and At(1) == 518)
M = World(nil, DeckPartyFramesDB)
Party(M, 2)
M.Auras("party1", { Mine(1) })
assert(DeckPartyFramesDB.auras == false and Ids(M, 1) == "" and Count() == 2, "off after a reload")
M.combat = true
assert(M.Activate(M.Row("Party frame buffs and debuffs")))
assert(Ids(M, 1) == "1", "on again in combat")
assert(M.Activate(M.Row("Party frame buffs and debuffs")))
assert(Ids(M, 1) == "" and Count() == 2)
M.combat = false
M.Sort({ "player", "party1", "party2" })
M.Targeting("player")
assert(M.Activate(M.Row("Party frame buffs and debuffs")))
assert(Ids(M, 1) == "1", "on under open targeting")
M.Targeting(nil)
assert(#M.errors == 0)

-- Incoming heals. The mock's calculator fills from a unit's healMine and
-- healOthers and clamps to the missing health.
local ATLAS = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Status"
local function Heal(M, unit, event, fields)
    for key, value in pairs(fields) do M.units[unit][key] = value end
    M.Event(event, unit)
end
-- What the own and the others' segments hold, as the bars got it.
local function Bars(M, i, all, mine, max)
    local button = Frame(i)
    local a, b = button.healAll, button.healMine
    assert(M.Reveal(a.value) == all and M.Reveal(b.value) == mine,
        ("heals %s,%s, expected %s,%s"):format(tostring(M.Reveal(a.value)), tostring(M.Reveal(b.value)), all, mine))
    assert(M.Reveal(a.max) == (max or 100) and M.Reveal(b.max) == (max or 100) and a.min == 0 and b.min == 0)
end

M = World()
Party(M, 2)
assert(M.ns and Frame(1).healAll and Frame(1).healMine)
Bars(M, 1, 0, 0)
Heal(M, "party1", "UNIT_HEAL_PREDICTION", { health = 40, healMine = 25 })
Bars(M, 1, 25, 25) -- own only: the own bar covers the other one
Heal(M, "party1", "UNIT_HEAL_PREDICTION", { healMine = 0, healOthers = 15 })
Bars(M, 1, 15, 0) -- others only
Heal(M, "party1", "UNIT_HEAL_PREDICTION", { healMine = 25 })
Bars(M, 1, 40, 25) -- both: own to 25, the others' from there to 40
Bars(M, 2, 0, 0)
Heal(M, "party1", "UNIT_HEAL_PREDICTION", { healMine = 50, healOthers = 90 })
Bars(M, 1, 60, 50) -- overheal ends at the missing health
Heal(M, "party1", "UNIT_HEAL_PREDICTION", { health = 100 })
Bars(M, 1, 0, 0) -- full health
Heal(M, "party1", "UNIT_HEAL_PREDICTION", { health = 40, healMine = 0, healOthers = 0 })
Bars(M, 1, 0, 0) -- the heal ended
-- Health and maximum health change without a prediction event.
Heal(M, "party1", "UNIT_HEAL_PREDICTION", { healMine = 25, healOthers = 15 })
Heal(M, "party1", "UNIT_HEALTH", { health = 90 })
Bars(M, 1, 10, 10)
Heal(M, "party1", "UNIT_MAXHEALTH", { maxHealth = 200 })
Bars(M, 1, 40, 25, 200)
Heal(M, "party1", "UNIT_HEALTH", { health = 40, maxHealth = 100 })
Bars(M, 1, 40, 25)
-- A dead or offline member shows none, whatever the game still reports.
Heal(M, "party1", "UNIT_HEALTH", { dead = true })
Bars(M, 1, 0, 0)
Heal(M, "party1", "UNIT_HEALTH", { dead = false })
Bars(M, 1, 40, 25)
Heal(M, "party1", "UNIT_CONNECTION", { offline = true })
Bars(M, 1, 0, 0)
Heal(M, "party1", "UNIT_CONNECTION", { offline = false })
Bars(M, 1, 40, 25)
-- Another character in the same place, and one leaving and joining again.
M.Join("party1", { health = 30, healOthers = 5 })
M.Roster()
Bars(M, 1, 5, 0)
M.units.party1 = nil
M.Roster()
M.Join("party1", { health = 50, healMine = 7 })
M.Roster()
Bars(M, 1, 7, 7)
-- In combat every result and health value is secret and only passes on.
M.combat = true
Heal(M, "party1", "UNIT_HEAL_PREDICTION",
    { health = M.Secret(40), maxHealth = M.Secret(100), healMine = 25, healOthers = 15 })
Bars(M, 1, 40, 25)
assert(issecretvalue(Frame(1).healAll.value) and issecretvalue(Frame(1).healMine.value)
    and issecretvalue(Frame(1).healAll.max))
Heal(M, "party1", "UNIT_HEAL_PREDICTION", { healMine = 0, healOthers = 0 })
Bars(M, 1, 0, 0)
M.Join("party1", { health = 10, healOthers = 30 })
M.Roster()
Bars(M, 1, 30, 0)
assert(#M.errors == 0)

-- Both bars start at the health fill, are cut by the health mask, take no
-- mouse and lie above the health bar and below the mark and status text. No
-- clip frame: the mock has no SetClipsChildren, so a call would have failed.
for i = 1, 4 do
    local button = Frame(i)
    local health = button.health
    for _, bar in ipairs({ button.healAll, button.healMine }) do
        assert(bar.kind == "StatusBar" and bar.parent == health and bar.width == 70 and bar.height == 10)
        assert(bar.fill.atlas == ATLAS and bar.fill.mask == button.healthMask and health.fill.mask == bar.fill.mask)
        assert(not bar.click and not bar.motion and not bar.protected)
        local top, bottom = bar.points[1], bar.points[2]
        assert(#bar.points == 2 and top[1] == "TOPLEFT" and top[2] == health.fill and top[3] == "TOPRIGHT"
            and bottom[1] == "BOTTOMLEFT" and bottom[2] == health.fill and bottom[3] == "BOTTOMRIGHT")
        assert(top[4] == 0 and top[5] == 0 and bottom[4] == 0 and bottom[5] == 0)
    end
    assert(button.healAll:GetFrameLevel() == health:GetFrameLevel() + 1)
    assert(button.healMine:GetFrameLevel() == health:GetFrameLevel() + 2)
    assert(button.target.parent:GetFrameLevel() == health:GetFrameLevel() + 3)
    assert(button.status.parent == button.target.parent)
    assert(button.healMine.barColor[2] == 0.6 and button.healAll.barColor[2] == 0.4, "each its color")
end

-- The heals' own switch: after the aura switch, on by default, saved, applied
-- at once even in combat and under open targeting, and greyed out with the
-- frames off.
local SWITCH = "Party frame incoming heals"
-- Whether every heal bar, or none, shows.
local function Segments(M, shown, why)
    for i = 1, 4 do
        assert(Frame(i).healAll.shown == shown and Frame(i).healMine.shown == shown, why)
        assert(Frame(i).health.shown, why)
    end
end
M = World()
local switch = M.Row(SWITCH)
assert(DeckPartyFramesDB.heals == true and switch.default == true and switch.parent == M.Row("Classic party frames"))
local order = {}
for index, control in ipairs(M.ns.providers[1].controls) do order[control.label] = index end
assert(order[SWITCH] == order["Party frame buffs and debuffs"] + 1)
Party(M, 2)
Segments(M, true, "on")
assert(M.Activate(M.Row(SWITCH)))
assert(DeckPartyFramesDB.heals == false and Count() == 2 and At(1) == 518)
Segments(M, false, "off")
Heal(M, "party1", "UNIT_HEAL_PREDICTION", { health = 40, healMine = 20 })
Segments(M, false, "off stays off through a report")
assert(Frame(1).health.value == 40)
M = World(nil, DeckPartyFramesDB)
Party(M, 2, { health = 40, healMine = 20 })
assert(DeckPartyFramesDB.heals == false)
Segments(M, false, "off after a reload")
assert(M.Activate(M.Row(SWITCH)))
Segments(M, true, "on again")
Bars(M, 1, 20, 20) -- a reported heal shows at once
assert(M.Activate(M.Row("Classic party frames")) and not M.Row(SWITCH).enabled())
assert(DeckPartyFramesDB.heals == true, "value kept")
assert(M.Activate(M.Row("Classic party frames")) and M.Row(SWITCH).enabled())
M.combat = true
assert(M.Activate(M.Row(SWITCH)))
Segments(M, false, "off in combat")
assert(M.Activate(M.Row(SWITCH)))
Segments(M, true, "on in combat")
M.combat = false
M.Sort({ "player", "party1", "party2" })
M.Targeting("player")
assert(M.Activate(M.Row(SWITCH)))
Segments(M, false, "off under open targeting")
assert(M.Activate(M.Row(SWITCH)))
Segments(M, true, "on under open targeting")
M.Targeting(nil)
assert(#M.errors == 0)

-- A game without any part of the prediction: the frames work as before, and
-- no heal event is registered.
local missing = {
    function() CreateUnitHealPredictionCalculator = nil end,
    function() CreateUnitHealPredictionCalculator = function() end end,
    function() UnitGetDetailedHealPrediction = nil end,
    function() Enum.UnitIncomingHealClampMode = nil end,
    function(mock) mock.Calculator.GetIncomingHeals = nil end,
    function(mock) mock.Calculator.SetIncomingHealClampMode = nil end,
    function(mock) mock.Calculator.SetIncomingHealOverflowPercent = nil end,
    function() HEALTHBAR_MY_HEAL_PREDICTION_COLOR = nil end,
    function() HEALTHBAR_OTHER_HEAL_PREDICTION_COLOR = nil end,
}
for index, remove in ipairs(missing) do
    DeckPartyFramesDB = nil
    for i = 1, 4 do _G["DeckPartyFrame" .. i] = nil end
    local mock = assert(loadfile("tests/lib/party_frames_mock.lua"))()
    mock.Load({ before = function() remove(mock) end })
    mock.Join("party1", { health = 40, healMine = 20 })
    mock.Roster()
    for _, frame in ipairs(mock.frames) do
        assert(not frame.events.UNIT_HEAL_PREDICTION, "registered without prediction " .. index)
        assert(frame.parent == nil or frame.parent.kind ~= "StatusBar", "heal bar " .. index)
    end
    assert(Frame(1).healAll == nil and Frame(1).healMine == nil)
    Heal(mock, "party1", "UNIT_HEALTH", { health = 55 })
    assert(Frame(1).health.value == 55 and Frame(1).power.value == 30 and #mock.errors == 0)
    Heal(mock, "party1", "UNIT_HEALTH", { dead = true })
    assert(Frame(1).status.text == "Dead" and Frame(1).health.value == 0)
end

-- Range fading. Nothing may read a button's alpha: it may be secret.
local FADE = "Party frame range fading"
local function Guarded(M)
    for i = 1, 4 do Frame(i).GetAlpha = function() error("the button's alpha was read") end end
    return M
end
-- What the button was last given.
local function Shade(i) return M.Reveal(Frame(i).alpha) end
local function Ranged(M, unit, fields, event)
    for key, value in pairs(fields) do M.units[unit][key] = value end
    M.Event(event or "UNIT_IN_RANGE_UPDATE", M.Secret(unit), M.Secret(false))
end
M = Guarded(World())
Party(M, 2)
assert(Shade(1) == 1 and Shade(2) == 1, "in range")
M.units.party2.inRange = false
Ranged(M, "party1", { inRange = false })
assert(Shade(1) == 0.5 and Shade(2) == 1, "out of range; only the event's frame")
assert(issecretvalue(Frame(1).alpha), "the alpha stays secret")
Ranged(M, "party1", { inRange = true })
assert(Shade(1) == 1, "back")
Ranged(M, "party1", { inRange = false, checkedRange = false })
assert(Shade(1) == 1, "unchecked range shows fully")
Ranged(M, "party1", { checkedRange = true })
assert(Shade(1) == 0.5)
M.units.party1.offline = true
M.Event("UNIT_CONNECTION", "party1", false)
assert(Shade(1) == 1 and Frame(1).status.text == "Offline", "offline is not faded")
M.units.party1.offline = false
M.Event("UNIT_CONNECTION", "party1", true)
assert(Shade(1) == 0.5)
M.units.party1.inRange = true
M.Event("UNIT_HEALTH", "party1")
assert(Shade(1) == 1, "every refresh asks again")
-- Another phase, also phase 0; a secret reason is left alone.
Ranged(M, "party1", { phase = 0 }, "UNIT_PHASE")
assert(Shade(1) == 0.5 and not issecretvalue(Frame(1).alpha))
Ranged(M, "party1", { phase = M.Secret(1) }, "UNIT_PHASE")
assert(Shade(1) == 1, "secret phase")
Ranged(M, "party1", { inRange = false }, "UNIT_PHASE")
assert(Shade(1) == 0.5, "secret phase: the range decides")
M.units.party1.phase = nil
M.combat = true
Ranged(M, "party1", { inRange = false })
assert(Shade(1) == 0.5)
Ranged(M, "party1", { inRange = true })
assert(Shade(1) == 1 and #M.errors == 0)
-- A hidden frame's member is not asked about.
M.combat = false
M.units.party2 = nil
M.Roster()
M.Event("UNIT_IN_RANGE_UPDATE", M.Secret("party2"), M.Secret(true))
assert(#M.errors == 0)

-- Its switch, after the heals one: on by default, saved, applied at once.
M = Guarded(World())
local switch = M.Row(FADE)
assert(DeckPartyFramesDB.range == true and switch.default == true and switch.parent == M.Row("Classic party frames"))
local order = {}
for index, control in ipairs(M.ns.providers[1].controls) do order[control.label] = index end
assert(order[FADE] == order["Party frame incoming heals"] + 1)
Party(M, 2, { inRange = false })
assert(Shade(1) == 0.5 and Shade(2) == 0.5)
assert(M.Activate(M.Row(FADE)))
assert(DeckPartyFramesDB.range == false and Shade(1) == 1 and Shade(2) == 1 and Count() == 2)
Ranged(M, "party1", { phase = 2 }, "UNIT_PHASE")
assert(Shade(1) == 1, "off stays off")
M = Guarded(World(nil, DeckPartyFramesDB))
Party(M, 2, { inRange = false })
assert(DeckPartyFramesDB.range == false and Shade(1) == 1, "off after a reload")
M.combat = true
assert(M.Activate(M.Row(FADE)) and Shade(1) == 0.5, "on in combat")
assert(M.Activate(M.Row(FADE)) and Shade(1) == 1, "off in combat")
M.combat = false
M.Sort({ "player", "party1", "party2" })
M.Targeting("player")
assert(M.Activate(M.Row(FADE)) and Shade(1) == 0.5, "on under open targeting")
assert(M.Activate(M.Row(FADE)) and Shade(1) == 1, "off under open targeting")
M.Targeting(nil)
assert(M.Activate(M.Row("Classic party frames")) and not M.Row(FADE).enabled())
assert(#M.errors == 0)

-- Each missing call drops only its own part, and its event.
local function Events(M)
    local registered = {}
    for _, frame in ipairs(M.frames) do
        for event in pairs(frame.events) do registered[event] = true end
    end
    return registered
end
local function Without(remove)
    DeckPartyFramesDB = nil
    for i = 1, 4 do _G["DeckPartyFrame" .. i] = nil end
    local mock = assert(loadfile("tests/lib/party_frames_mock.lua"))()
    mock.Load({ before = function() remove(mock) end })
    mock.Join("party1")
    mock.Join("party2")
    mock.Roster()
    return mock
end
for _, remove in ipairs({
    function() UnitInRange = nil end,
    function() C_CurveUtil = nil end,
    function() C_CurveUtil.EvaluateColorValueFromBoolean = nil end,
}) do
    local mock = Without(remove)
    assert(not Events(mock).UNIT_IN_RANGE_UPDATE and Events(mock).UNIT_PHASE)
    mock.units.party1.inRange = false
    Heal(mock, "party1", "UNIT_HEALTH", { health = 55 })
    assert(Frame(1).health.value == 55 and mock.Reveal(Frame(1).alpha) == 1)
    Heal(mock, "party1", "UNIT_PHASE", { phase = 1 })
    assert(mock.Reveal(Frame(1).alpha) == 0.5 and #mock.errors == 0, "the phase still fades")
end
M = Without(function() UnitPhaseReason = nil end)
assert(Events(M).UNIT_IN_RANGE_UPDATE and not Events(M).UNIT_PHASE)
Ranged(M, "party1", { inRange = false, phase = 1 })
assert(Shade(1) == 0.5 and Shade(2) == 1 and #M.errors == 0, "the range still fades")

-- Without the game's container the frames work as before.
M = World({ before = function() AuraContainerSortMethod = nil end })
Party(M, 2)
M.Event("PARTY_MEMBER_ENABLE", "party1")
assert(M.Activate(M.Row("Party frame buffs and debuffs")))
assert(Count() == 2 and #M.containers == 0 and #M.errors == 0)

M = World({ before = function() function GetLocale() return "deDE" end end })
assert(M.Row("Party frame layout") == nil and #M.ns.providers[1].controls == 11)
assert(M.Row("Anordnung der Gruppenfenster").options[2].label == "Spalte")
assert(M.Row("Stärkungs- und Schwächungszauber der Gruppe"))
assert(M.Row("Eingehende Heilung an Gruppenfenstern"))
assert(M.Row("Gruppenfenster außer Reichweite abdunkeln"))
print("party frames: settings, contents, secret values and layout: ok")
