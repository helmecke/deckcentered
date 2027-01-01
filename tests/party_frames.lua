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
    "Party frame incoming heals and absorbs",
    "Party frame range fading",
    "Party frame status marks", "Party row \226\128\148 Horizontal offset", "Party row \226\128\148 Vertical offset",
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
Positions({ 1036, 22 }, { 1160, 22 }) -- room for the buffs below
UIParent.width = 800
M.Event("DISPLAY_SIZE_CHANGED")
Positions({ 556, 22 }, { 680, 22 })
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
assert(M.Row("Party column \226\128\148 Vertical offset").parent == nil and #M.ns.providers[1].controls == 12)
assert(M.Activate(column_switch) and DeckPartyFramesDB.vertical == false)

-- An older core takes the switches and keeps default offsets.
M = World({ oldCore = true })
assert(M.Row("Classic party frames") and M.Row("Party frames in a column"))
assert(not M.Row("Party row \226\128\148 Horizontal offset"))
Party(M, 1)
Positions({ 580, 220 })

-- Aura icons. The mock's engine selects; see its Auras and Icons.
local BUFFS, DEBUFFS = "HELPFUL|PLAYER", "HARMFUL|RAID"
local SHORT = "HARMFUL|!RAID|!CROWD_CONTROL"
local function Aura(id, fields)
    local aura = { id = id, icon = "icon" .. id, from = "other" }
    for key, value in pairs(fields or {}) do aura[key] = value end
    return aura
end
local function Mine(id, expires) return Aura(id, { from = "player", expires = expires }) end
local function Debuff(id, removable, dispel)
    return Aura(id, { harmful = true, removable = removable, dispel = dispel })
end
-- Weakened Soul as any priest leaves it: 15 seconds, no dispel type.
local function Soul(id, fields)
    local aura = Aura(id, { harmful = true, byPlayer = true, duration = 15, expires = 100 })
    for key, value in pairs(fields or {}) do aura[key] = value end
    return aura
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
    local containers = M.Containers(Frame(i))
    assert(#containers == 2, "one container per line")
    assert(containers[1].unit == "party" .. i and containers[2].unit == "party" .. i)
    assert(#containers[1].groups == 1 and #containers[2].groups == 2)
    local buffs, debuffs, short = containers[1].groups[1], containers[2].groups[1], containers[2].groups[2]
    assert(buffs.filter == BUFFS and buffs.limit == 5 and buffs.sort == AuraContainerSortMethod.ExpirationOnly)
    -- Five debuff icons at most, one of them for the short ones.
    assert(debuffs.filter == DEBUFFS and debuffs.limit == 4 and next(debuffs.candidates) == nil)
    assert(short.filter == SHORT and short.limit == 1)
    assert(short.candidates.isFromPlayerOrPlayerPet == true and short.candidates.maxDuration == 15)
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

-- Placement: in the row the debuffs above the frame and the buffs below it,
-- each line centered; in the column both right of it, the debuffs above the
-- buffs.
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
Placed(1, 2, 630, 270)
M.Auras("party1", { Mine(1) })
Placed(1, 1, 630, 206)
M.Auras("party1", { Mine(1), Debuff(2, true, "Magic") })
Placed(1, 1, 630, 206)
Placed(1, 2, 630, 270)
M.Auras("party1", { Mine(1), Mine(3) })
Placed(1, 1, 619, 206)
Placed(1, 3, 641, 206)
-- A layout switch moves them with their frames. An empty buff line is 1 high,
-- so lone debuffs sit low in the column, 3 above where the buffs would.
M.Activate(M.Row("Party frame layout"))
Placed(1, 1, 148, 225)
Placed(1, 3, 170, 225)
M.Auras("party1", { Debuff(2, true, "Magic") })
Placed(1, 2, 148, 228)
M.Auras("party1", { Mine(1), Debuff(2, true, "Magic") })
Placed(1, 1, 148, 225)
Placed(1, 2, 148, 247)
M.Activate(M.Row("Party frame layout"))
Placed(1, 1, 630, 206)
Placed(1, 2, 630, 270)
-- In combat or with party targeting open the icons wait as the frames do.
M.combat = true
M.Activate(M.Row("Party frame layout"))
Placed(1, 1, 630, 206)
M.combat = false
M.Event("PLAYER_REGEN_ENABLED")
Placed(1, 1, 148, 225)
M.Sort({ "player", "party1" })
M.Targeting("player")
M.Activate(M.Row("Party frame layout"))
M.Timers()
Placed(1, 1, 148, 225)
M.Targeting(nil)
Placed(1, 1, 630, 206)
assert(#M.errors == 0)

-- The row is fitted to the screen with its icons; the saved offset stays. The
-- column has nothing below or above its frames and is fitted as before.
M = World(nil, { row = { x = 0, y = 8 } })
Party(M, 1)
M.Auras("party1", { Mine(1), Debuff(2, true, "Magic") })
assert(select(2, At(1)) == 22 and DeckPartyFramesDB.row.y == 8)
Placed(1, 1, 630, 8)
M = World(nil, { row = { x = 0, y = 5000 } })
Party(M, 1)
M.Auras("party1", { Debuff(2, true, "Magic") })
assert(select(2, At(1)) == UIParent.height - 53 - 22 and DeckPartyFramesDB.row.y == 5000)
Placed(1, 2, 630, UIParent.height - 25)
M = World(nil, { row = { x = 0, y = 23 } })
Party(M, 1)
assert(select(2, At(1)) == 23, "an offset with room is taken as it is")
M = World(nil, { vertical = true, column = { x = 24, y = 0 } })
Party(M, 1)
assert(select(2, At(1)) == 0)

-- In the row each line lies 2 from the visible art, which spans 5 to 45 below
-- the button's top, not from the button's edges.
M = World()
Party(M, 1)
M.Auras("party1", { Mine(1), Debuff(2, true, "Magic") })
local top = select(2, At(1)) + Frame(1).height
assert(select(2, Rect(1, 1)) + 20 == top - 45 - 2, "buffs under the art")
assert(select(2, Rect(1, 2)) == top - 5 + 2, "debuffs over the art")

-- Full lines: no icon covers a frame or another icon. At the default offsets
-- the debuffs end below the player and target frames, which start at 295, and
-- the buffs start above the bottom action bar, which ends at 196.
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
        auras[#auras + 1] = Soul(30)
        M.Auras("party" .. i, auras)
        local x, y = At(i)
        -- In the row the lines reach into the button, up to its visible art.
        rects[#rects + 1] = vertical and { x = x, y = y, width = 120, height = 53 }
            or { x = x, y = y + 8, width = 120, height = 40 }
    end
    for i = 1, 4 do
        for _, icon in ipairs(M.Icons(Frame(i))) do
            icons = icons + 1
            for _, other in ipairs(rects) do assert(not Overlap(icon, other), "overlap") end
            rects[#rects + 1] = icon
            if not vertical then
                assert(icon.y >= 196 and icon.y + icon.height <= 295)
            end
        end
    end
    assert(icons == 40)
end

-- The aggro badge stays clear of a full buff line and of the mark's slot.
for _, vertical in ipairs({ false, true }) do
    M = World(nil, { vertical = vertical })
    Party(M, 1)
    M.units.party1.threat = 3
    M.Event("UNIT_THREAT_SITUATION_UPDATE", "party1")
    M.Auras("party1", { Mine(1), Mine(2), Mine(3), Mine(4), Mine(5) })
    local button = Frame(1)
    local badge, portrait = button.marks.badge, button.portrait.points[1]
    assert(badge:IsVisible() and #M.Icons(button) == 5)
    local x, y = At(1)
    local at = badge.points[1]
    local rect = { x = x + portrait[4] + at[4] - 8, y = y + button.height + portrait[5]
        - button.portrait.height + at[5] - 8, width = 16, height = 16 }
    for _, icon in ipairs(M.Icons(button)) do assert(not Overlap(icon, rect), "badge over a buff") end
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

-- What the shield bar and stripes hold, and whether the glow is lit.
local function Shield(M, i, amount, over, max)
    local button = Frame(i)
    for _, bar in ipairs({ button.absorb, button.absorbStripes }) do
        assert(M.Reveal(bar.value) == amount and M.Reveal(bar.max) == (max or 100) and bar.min == 0,
            ("shield %s, expected %s"):format(tostring(M.Reveal(bar.value)), amount))
    end
    assert(button.overAbsorb.alpha == (over and 1 or 0), "glow")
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
-- A heal absorb lands or fades while the heal is on the way.
Heal(M, "party1", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED", { healAbsorb = 30 })
Bars(M, 1, 10, 10)
Heal(M, "party1", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED", { healAbsorb = 0 })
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
    assert(button.target.parent:GetFrameLevel() == health:GetFrameLevel() + 5)
    assert(button.status.parent == button.target.parent)
    assert(button.healMine.barColor[2] == 0.6 and button.healAll.barColor[2] == 0.4, "each its color")
end

-- A missing color global takes the module's own color, not the feature.
for _, case in ipairs({
    { "HEALTHBAR_MY_HEAL_PREDICTION_COLOR", { 0.6, 1, 1 }, { 0, 0.4, 0.3 } },
    { "HEALTHBAR_OTHER_HEAL_PREDICTION_COLOR", { 0, 0.6, 0.5 }, { 0.1, 0.45, 0.9 } },
}) do
    DeckPartyFramesDB = nil
    for i = 1, 4 do _G["DeckPartyFrame" .. i] = nil end
    local mock = assert(loadfile("tests/lib/party_frames_mock.lua"))()
    mock.Load({ before = function() _G[case[1]] = nil end })
    mock.Join("party1", { health = 40, healMine = 20 })
    mock.Roster()
    for part, bar in ipairs({ Frame(1).healMine, Frame(1).healAll }) do
        local expected = case[part + 1]
        for channel = 1, 3 do assert(bar.barColor[channel] == expected[channel], case[1]) end
        assert(bar:IsVisible() and bar.value == 20, case[1])
    end
    assert(#mock.errors == 0)
end

-- Absorb shields. The mock's calculator clamps a unit's absorb to the health
-- missing after incoming heals.
local SHIELD, STRIPES = "UNIT_ABSORB_AMOUNT_CHANGED", "Interface\\RaidFrame\\Shield-Overlay"
M = World()
Party(M, 2)
Shield(M, 1, 0, false)
Heal(M, "party1", SHIELD, { health = 40, absorb = 20 })
Shield(M, 1, 20, false) -- a shield alone
Shield(M, 2, 0, false)
Heal(M, "party1", "UNIT_HEAL_PREDICTION", { healMine = 25, healOthers = 15 })
Shield(M, 1, 20, false) -- after the heals
Heal(M, "party1", SHIELD, { absorb = 50 })
Shield(M, 1, 20, true) -- ends at the end of the bar
Heal(M, "party1", "UNIT_HEAL_PREDICTION", { healMine = 0, healOthers = 0 })
Shield(M, 1, 50, false)
Heal(M, "party1", "UNIT_HEALTH", { health = 100 })
Shield(M, 1, 0, true) -- full health: only the glow
Heal(M, "party1", "UNIT_MAXHEALTH", { maxHealth = 200 })
Shield(M, 1, 50, false, 200)
Heal(M, "party1", "UNIT_HEALTH", { health = 40, maxHealth = 100 })
Heal(M, "party1", SHIELD, { absorb = 0 })
Shield(M, 1, 0, false) -- used up
Heal(M, "party1", SHIELD, { absorb = 90 })
Shield(M, 1, 60, true)
Heal(M, "party1", "UNIT_HEALTH", { dead = true })
Shield(M, 1, 0, false)
Heal(M, "party1", "UNIT_HEALTH", { dead = false })
Shield(M, 1, 60, true)
Heal(M, "party1", "UNIT_CONNECTION", { offline = true })
Shield(M, 1, 0, false)
Heal(M, "party1", "UNIT_CONNECTION", { offline = false })
Shield(M, 1, 60, true)
-- Another character in the same place.
M.Join("party1", { health = 30 })
M.Roster()
Shield(M, 1, 0, false)
M.Join("party1", { health = 30, absorb = 25 })
M.Roster()
Shield(M, 1, 25, false)
-- In combat both answers are secret and only pass on.
M.combat = true
Heal(M, "party1", SHIELD, { health = M.Secret(40), maxHealth = M.Secret(100), absorb = 90 })
Shield(M, 1, 60, true)
assert(issecretvalue(Frame(1).absorb.value) and issecretvalue(Frame(1).absorbStripes.value))
Heal(M, "party1", SHIELD, { absorb = 5 })
Shield(M, 1, 5, false)
M.combat = false
assert(#M.errors == 0)

-- The shield and its stripes start where the others' heals end, are cut by the
-- health mask, take no mouse and lie above the heals and below the mark. The
-- glow sits at the health bar's right end.
for i = 1, 4 do
    local button = Frame(i)
    local health, heals = button.health, button.healAll.fill
    for part, bar in ipairs({ button.absorb, button.absorbStripes }) do
        assert(bar.kind == "StatusBar" and bar.parent == health and bar.width == 70 and bar.height == 10)
        assert(bar.fill.mask == button.healthMask and not bar.click and not bar.motion and not bar.protected)
        local top, bottom = bar.points[1], bar.points[2]
        assert(#bar.points == 2 and top[1] == "TOPLEFT" and top[2] == heals and top[3] == "TOPRIGHT"
            and bottom[1] == "BOTTOMLEFT" and bottom[2] == heals and bottom[3] == "BOTTOMRIGHT")
        assert(top[4] == 0 and top[5] == 0 and bottom[4] == 0 and bottom[5] == 0)
        assert(bar:GetFrameLevel() == health:GetFrameLevel() + 2 + part)
    end
    assert(button.absorb.fill.atlas == ATLAS)
    assert(button.absorb.barColor[1] == 0.9 and button.absorb.barColor[3] == 0.7)
    local stripes = button.absorbStripes
    assert(stripes.fill.atlas == STRIPES and stripes.fill.horizTile and stripes.fill.vertTile and not stripes.barColor)
    -- Tiled, so the file repeats, on the bar's own fill with its mask.
    assert(stripes.fill.file == STRIPES and stripes.fill.wrap[1] == "REPEAT" and stripes.fill.wrap[2] == "REPEAT")
    assert(stripes:GetStatusBarTexture() == stripes.fill and stripes.fill.mask == button.healthMask)
    local glow = button.overAbsorb
    assert(glow.parent == stripes and glow.layer == "OVERLAY" and glow.mask == button.healthMask)
    assert(glow.file == "Interface\\RaidFrame\\Shield-Overshield" and glow.blend == "ADD" and glow.width == 16)
    local top, bottom = glow.points[1], glow.points[2]
    assert(#glow.points == 2 and top[1] == "TOPLEFT" and top[2] == health and top[3] == "TOPRIGHT" and top[4] == -7
        and bottom[1] == "BOTTOMLEFT" and bottom[2] == health and bottom[3] == "BOTTOMRIGHT" and bottom[4] == -7)
end

-- A missing shield color takes white.
do
    DeckPartyFramesDB = nil
    for i = 1, 4 do _G["DeckPartyFrame" .. i] = nil end
    local mock = assert(loadfile("tests/lib/party_frames_mock.lua"))()
    mock.Load({ before = function() HEALTHBAR_TOTAL_ABSORB_COLOR = nil end })
    mock.Join("party1", { health = 40, absorb = 20 })
    mock.Roster()
    local color = Frame(1).absorb.barColor
    assert(color[1] == 1 and color[2] == 1 and color[3] == 1 and Frame(1).absorb.value == 20)
    assert(#mock.errors == 0)
end

-- A condition or comparison on a secret cannot be trapped in Lua 5.1, so no
-- calculator result may be used other than as a widget setter's argument.
do
    local source = assert(io.open("DeckCentered_PartyFrames/Heals.lua", "r")):read("*a"):gsub("%-%-[^\n]*", "")
    local results = {}
    for names in source:gmatch("local ([%w_, ]+) = calculator:Get%w+%(%)") do
        for name in names:gmatch("[%w_]+") do results[#results + 1] = name end
    end
    assert(#results == 4, "results: " .. #results)
    for _, name in ipairs(results) do
        local uses, passed = 0, 0
        for line in source:gmatch("[^\n]+") do
            if not line:find("= calculator:Get", 1, true) then
                for _ in line:gmatch("%f[%w_]" .. name .. "%f[^%w_]") do uses = uses + 1 end
                for _ in line:gmatch(":SetValue%(" .. name .. "%)") do passed = passed + 1 end
                for _ in line:gmatch(":SetAlphaFromBoolean%(" .. name .. ", 1, 0%)") do passed = passed + 1 end
            end
        end
        assert(uses > 0 and uses == passed, name .. " is read")
    end
end

-- The heals' own switch: after the aura switch, on by default, saved, applied
-- at once even in combat and under open targeting, and greyed out with the
-- frames off.
local SWITCH = "Party frame incoming heals and absorbs"
-- Whether every heal and shield bar, or none, shows.
local function Segments(M, shown, why)
    for i = 1, 4 do
        assert(Frame(i).healAll.shown == shown and Frame(i).healMine.shown == shown, why)
        assert(Frame(i).absorb.shown == shown and Frame(i).absorbStripes.shown == shown, why)
        assert(Frame(i).overAbsorb.parent == Frame(i).absorbStripes, why) -- hides with them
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
Party(M, 2, { health = 40, healMine = 20, absorb = 10 })
assert(DeckPartyFramesDB.heals == false)
Segments(M, false, "off after a reload")
assert(M.Activate(M.Row(SWITCH)))
Segments(M, true, "on again")
Bars(M, 1, 20, 20) -- a reported heal shows at once
Shield(M, 1, 10, false) -- and so does a reported shield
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
}
for index, remove in ipairs(missing) do
    DeckPartyFramesDB = nil
    for i = 1, 4 do _G["DeckPartyFrame" .. i] = nil end
    local mock = assert(loadfile("tests/lib/party_frames_mock.lua"))()
    mock.Load({ before = function() remove(mock) end })
    mock.Join("party1", { health = 40, healMine = 20 })
    mock.Roster()
    for _, frame in ipairs(mock.frames) do
        assert(not frame.events.UNIT_HEAL_PREDICTION and not frame.events.UNIT_HEAL_ABSORB_AMOUNT_CHANGED
            and not frame.events.UNIT_ABSORB_AMOUNT_CHANGED, "registered without prediction " .. index)
        assert(frame.parent == nil or frame.parent.kind ~= "StatusBar", "heal bar " .. index)
    end
    assert(Frame(1).healAll == nil and Frame(1).healMine == nil and Frame(1).absorb == nil)
    Heal(mock, "party1", "UNIT_HEALTH", { health = 55 })
    assert(Frame(1).health.value == 55 and Frame(1).power.value == 30 and #mock.errors == 0)
    Heal(mock, "party1", "UNIT_HEALTH", { dead = true })
    assert(Frame(1).status.text == "Dead" and Frame(1).health.value == 0)
end

-- Without the shield's calls the heals work and no shield is drawn.
for index, remove in ipairs({
    function() Enum.UnitDamageAbsorbClampMode = nil end,
    function(mock) mock.Calculator.GetDamageAbsorbs = nil end,
    function(mock) mock.Calculator.SetDamageAbsorbClampMode = nil end,
}) do
    DeckPartyFramesDB = nil
    for i = 1, 4 do _G["DeckPartyFrame" .. i] = nil end
    local mock = assert(loadfile("tests/lib/party_frames_mock.lua"))()
    mock.Load({ before = function() remove(mock) end })
    mock.Join("party1", { health = 40, healMine = 20, absorb = 10 })
    mock.Roster()
    for _, frame in ipairs(mock.frames) do
        assert(not frame.events.UNIT_ABSORB_AMOUNT_CHANGED, "registered without shields " .. index)
    end
    assert(Frame(1).absorb == nil and Frame(1).absorbStripes == nil and Frame(1).overAbsorb == nil)
    assert(Frame(1).healAll.value == 20 and Frame(1).healMine.value == 20 and #mock.errors == 0)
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
assert(order[FADE] == order["Party frame incoming heals and absorbs"] + 1)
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

-- Status marks: one slot on the portrait and the aggro badge.
local WAITING, READY, DECLINED = "UI-LFG-PendingMark-Raid", "UI-LFG-ReadyMark-Raid", "UI-LFG-DeclineMark-Raid"
local REZ, PENDING = "RaidFrame-Icon-Rez", "RaidFrame-Icon-SummonPending"
-- What shows in the slot, if anything.
local function Slot(i)
    local slot = Frame(i).marks.slot
    return slot:IsVisible() and slot.atlas or nil
end
local function Badge(i) return Frame(i).marks.badge:IsVisible() end
local function Answer(M, unit, status)
    M.units[unit].readyCheck = status
    M.Event("READY_CHECK_CONFIRM", unit, true)
end
local function Check(M, ...)
    for i, status in ipairs({ ... }) do M.units["party" .. i].readyCheck = status end
    M.Event("READY_CHECK", "Ann", 30)
end
-- The game forgets the answers when the check ends.
local function Finish(M)
    for _, unit in pairs(M.units) do unit.readyCheck = nil end
    M.Event("READY_CHECK_FINISHED", false)
end

M = World()
Party(M, 3)
assert(Slot(1) == nil and not Badge(1))
Check(M, "waiting", "waiting", "waiting")
assert(Slot(1) == WAITING and Slot(2) == WAITING and Slot(3) == WAITING)
Answer(M, "party1", "ready")
assert(Slot(1) == READY and Slot(2) == WAITING)
Answer(M, "party3", "notready")
assert(Slot(3) == DECLINED)
Finish(M)
assert(Slot(1) == READY and Slot(2) == DECLINED and Slot(3) == DECLINED, "no answer is not ready")
M.Event("UNIT_HEALTH", "party1")
M.Elapse(9)
assert(Slot(1) == READY and Slot(2) == DECLINED, "they stay")
M.Elapse(1)
assert(Slot(1) == nil and Slot(2) == nil and Slot(3) == nil, "gone after ten seconds")
-- While finished marks are held, nothing asks again: the game has forgotten.
Check(M, "ready", "waiting", "notready")
Finish(M)
M.Elapse(3)
M.Roster()
M.Event("PLAYER_ENTERING_WORLD")
M.Event("READY_CHECK_CONFIRM", "party1", true)
assert(Slot(1) == READY and Slot(2) == DECLINED and Slot(3) == DECLINED, "a group change keeps them")
-- An emptied place drops its mark, so whoever takes it later has none.
M.units.party3 = nil
M.Roster()
M.Join("party3")
M.Roster()
assert(Slot(3) == nil and Slot(1) == READY)
-- Another member in a place never empty takes no mark with it.
M.Join("party2")
M.Roster()
assert(Slot(2) == nil and Slot(1) == READY)
M.Elapse(7)
assert(Slot(1) == nil, "still the full ten seconds")
-- The first member leaves and the others move down a place: nobody gets the
-- answer of the one who was there.
local function Shift(M)
    M.units.party1, M.units.party2, M.units.party3 = M.units.party2, M.units.party3, nil
    M.Roster()
end
Party(M, 3)
Check(M, "ready", "notready", "ready")
Finish(M)
Shift(M)
assert(Slot(1) == nil and Slot(2) == nil, "a moved member shows another's answer")
M.Elapse(10)
-- A secret GUID, then or now, tells nothing: the mark stays with the place.
Party(M, 3)
M.units.party1.guid = M.Secret("Player-a")
Check(M, "ready", "notready", "ready")
Finish(M)
M.units.party3.guid = M.Secret("Player-b")
Shift(M)
assert(Slot(1) == READY and Slot(2) == DECLINED and #M.errors == 0, "secret GUIDs keep the mark")
M.Elapse(10)
Party(M, 3)
-- Afterwards a group change asks again.
M.units.party1.readyCheck = "ready"
M.Roster()
assert(Slot(1) == READY)
M.units.party1.readyCheck = nil
M.Roster()
assert(Slot(1) == nil)
-- A new check during the wait keeps its own marks.
Check(M, "ready", "waiting", "waiting")
Finish(M)
M.Elapse(5)
Check(M, "waiting", "waiting", "waiting")
M.Elapse(6)
assert(Slot(1) == WAITING and Slot(2) == WAITING, "the earlier wait does not clear them")
-- A roster change asks again: another member, another answer.
M.Join("party2", { readyCheck = "ready" })
M.Roster()
assert(Slot(2) == READY and Slot(1) == WAITING)
M.units.party1.readyCheck = nil
M.Event("PLAYER_ENTERING_WORLD")
assert(Slot(1) == nil)
-- A secret answer counts as none, also when the check ends.
M.combat = true
Check(M, M.Secret("ready"), "ready", M.Secret("waiting"))
assert(Slot(1) == nil and Slot(2) == READY and Slot(3) == nil and #M.errors == 0)
Finish(M)
assert(Slot(1) == nil and Slot(3) == nil)
M.Elapse(10)
assert(Slot(2) == nil and #M.errors == 0)

-- Place and size: on the portrait, left of name and bars at 44, inside the
-- frame's height; above the status text, unfaded and without mouse.
for i = 1, 4 do
    local button = Frame(i)
    local marks, slot, badge = button.marks, button.marks.slot, button.marks.badge
    assert(marks.parent == button and marks.points[1][1] == "ALL" and marks.points[1][2] == button)
    assert(marks:IsIgnoringParentAlpha() and not marks.click and not marks.motion and not marks.protected)
    assert(marks:GetFrameLevel() == button.target.parent:GetFrameLevel() + 1)
    assert(slot.parent == marks and badge.parent == marks)
    assert(slot.width == 22 and slot.height == 22 and badge.width == 16 and badge.height == 16)
    local a, b = slot.points[1], badge.points[1]
    assert(a[1] == "CENTER" and a[2] == button.portrait and a[3] == "CENTER" and a[4] == 0 and a[5] == 0)
    assert(b[1] == "CENTER" and b[2] == button.portrait and b[3] == "BOTTOMLEFT" and b[4] == -1 and b[5] == 6)
    assert(badge.atlas == "UI-HUD-UnitFrame-Player-CombatIcon")
    local portrait = button.portrait.points[1]
    assert(portrait[4] + button.portrait.width / 2 + slot.width / 2 <= button.name.points[1][4])
    -- The badge, from the button's top left: left of the bars and the slot,
    -- and no lower than the art, which ends 45 down.
    local x, y = portrait[4] + b[4], button.portrait.height - portrait[5] - b[5]
    assert(x + badge.width / 2 <= button.power.points[1][4] and y + badge.height / 2 <= 45)
    assert(x + badge.width / 2 <= portrait[4] + (button.portrait.width - slot.width) / 2)
end

-- Summon and resurrection share the slot.
M = World()
Party(M, 2)
local function Summon(M, unit, status)
    M.units[unit].summon = status
    M.Event("INCOMING_SUMMON_CHANGED", unit)
end
local function Rez(M, unit, coming)
    M.units[unit].rez = coming
    M.Event("INCOMING_RESURRECT_CHANGED", unit)
end
for status, atlas in pairs({ PENDING, "RaidFrame-Icon-SummonAccepted", "RaidFrame-Icon-SummonDeclined" }) do
    Summon(M, "party1", status)
    assert(Slot(1) == atlas and Slot(2) == nil)
end
Summon(M, "party1", nil)
assert(Slot(1) == nil)
Heal(M, "party1", "UNIT_HEALTH", { dead = true })
Rez(M, "party1", true)
assert(Slot(1) == REZ and Frame(1).status.text == "Dead")
Rez(M, "party1", false)
assert(Slot(1) == nil and Frame(1).status.text == "Dead")
-- Ready check before summon before resurrection, the lower one returning.
Rez(M, "party1", true)
Summon(M, "party1", 1)
assert(Slot(1) == PENDING)
Check(M, "waiting")
assert(Slot(1) == WAITING)
Finish(M)
M.Elapse(10)
assert(Slot(1) == PENDING)
Summon(M, "party1", nil)
assert(Slot(1) == REZ)
M.combat = true
Rez(M, "party1", M.Secret(true))
assert(Slot(1) == nil, "secret resurrection")
Rez(M, "party1", true)
M.units.party1.hasSummon = M.Secret(true)
Summon(M, "party1", 1)
assert(Slot(1) == REZ, "secret summon")
M.units.party1.hasSummon = nil
Summon(M, "party1", M.Secret(1))
assert(Slot(1) == REZ and #M.errors == 0, "secret summon state")

-- Aggro: threat 2 and 3, on the event and on every refresh.
M = World()
Party(M, 2)
local function Threat(M, unit, state)
    M.units[unit].threat = state
    M.Event("UNIT_THREAT_SITUATION_UPDATE", unit)
end
M.target = "party1"
M.Event("PLAYER_TARGET_CHANGED")
for _, case in ipairs({ { 0, false }, { 1, false }, { 2, true }, { 3, true }, { nil, false } }) do
    Threat(M, "party1", case[1])
    assert(Badge(1) == case[2] and not Badge(2), tostring(case[1]))
    assert(Frame(1).target.shown and Frame(1).target.alpha == 1, "the target mark is its own")
end
M.combat = true
Threat(M, "party1", M.Secret(3))
assert(not Badge(1) and #M.errors == 0)
Threat(M, "party1", 3)
assert(Badge(1))
M.units.party2.threat = 3
M.Event("UNIT_THREAT_SITUATION_UPDATE", "party1")
assert(not Badge(2), "only its own event")
M.Event("UNIT_HEALTH", "party2")
assert(Badge(2))
Heal(M, "party1", "UNIT_HEALTH", { dead = true })
assert(not Badge(1))
Heal(M, "party1", "UNIT_HEALTH", { dead = false })
assert(Badge(1))
Heal(M, "party1", "UNIT_CONNECTION", { offline = true })
assert(not Badge(1) and #M.errors == 0)

-- Unfaded on a faded frame, and gone with the frame however it is hidden.
M = World()
Party(M, 2, { inRange = false, threat = 3, readyCheck = "ready" })
Check(M)
local function Marked(shown, why)
    for i = 1, 2 do
        assert((Slot(i) == READY) == shown and Badge(i) == shown, why)
    end
end
Marked(true, "out of range")
assert(M.Reveal(Frame(1).alpha) == 0.5 and Frame(1).marks:IsIgnoringParentAlpha())
M.gamepad = false
M.Event("INPUT_DEVICE_INTERFACE_TRANSITION")
Marked(false, "gamepad off")
M.gamepad = true
M.Event("INPUT_DEVICE_INTERFACE_TRANSITION")
Marked(true, "back")
M.EditMode(true)
Marked(false, "Edit Mode")
M.EditMode(false)
M.raid = true
M.Roster()
Marked(false, "raid")
M.raid = false
M.Roster()
M.combat, M.raid = true, true
M.Roster()
Marked(false, "raid in combat")
M.combat, M.raid = false, false
M.Roster()
Marked(true, "back")
assert(M.Activate(M.Row("Classic party frames")))
Marked(false, "switched off")

-- The marks' switch, after the range one.
local MARKS = "Party frame status marks"
M = World()
local marks = M.Row(MARKS)
assert(DeckPartyFramesDB.marks == true and marks.default == true and marks.parent == M.Row("Classic party frames"))
local order = {}
for index, control in ipairs(M.ns.providers[1].controls) do order[control.label] = index end
assert(order[MARKS] == order["Party frame range fading"] + 1)
Party(M, 2, { threat = 3 })
assert(Badge(1))
assert(M.Activate(M.Row(MARKS)) and DeckPartyFramesDB.marks == false)
assert(not Badge(1) and not Badge(2) and Count() == 2)
Check(M, "waiting", "waiting")
assert(Slot(1) == nil and not Badge(1), "off during a ready check")
assert(M.Activate(M.Row(MARKS)) and Slot(1) == WAITING and Badge(1), "the current ones return")
assert(M.Activate(M.Row(MARKS)))
M = World(nil, DeckPartyFramesDB)
Party(M, 2, { threat = 3 })
assert(DeckPartyFramesDB.marks == false and not Badge(1), "off after a reload")
M.combat = true
assert(M.Activate(M.Row(MARKS)) and Badge(1), "on in combat")
assert(M.Activate(M.Row(MARKS)) and not Badge(1), "off in combat")
M.combat = false
M.Sort({ "player", "party1", "party2" })
M.Targeting("player")
assert(M.Activate(M.Row(MARKS)) and Badge(1), "on under open targeting")
assert(M.Activate(M.Row(MARKS)) and not Badge(1), "off under open targeting")
M.Targeting(nil)
assert(M.Activate(M.Row("Classic party frames")) and not M.Row(MARKS).enabled())
assert(#M.errors == 0)

-- Each missing call drops only its own mark, and registers none of its events.
local READY_EVENTS = { "READY_CHECK", "READY_CHECK_CONFIRM", "READY_CHECK_FINISHED", "GROUP_ROSTER_UPDATE",
    "PLAYER_ENTERING_WORLD" }
local parts = {
    { "ready", function() GetReadyCheckStatus = nil end, READY_EVENTS },
    { "resurrect", function() UnitHasIncomingResurrection = nil end, { "INCOMING_RESURRECT_CHANGED" } },
    { "summon", function() C_IncomingSummon = nil end, { "INCOMING_SUMMON_CHANGED" } },
    { "summon", function() C_IncomingSummon.HasIncomingSummon = nil end, { "INCOMING_SUMMON_CHANGED" } },
    { "summon", function() C_IncomingSummon.IncomingSummonStatus = nil end, { "INCOMING_SUMMON_CHANGED" } },
    { "summon", function() Enum.SummonStatus = nil end, { "INCOMING_SUMMON_CHANGED" } },
    { "aggro", function() UnitThreatSituation = nil end, { "UNIT_THREAT_SITUATION_UPDATE" } },
}
for _, part in ipairs(parts) do
    local name, remove, events = part[1], part[2], part[3]
    local mock = Without(remove)
    for _, event in ipairs(events) do assert(not Frame(1).marks.events[event], name .. " " .. event) end
    local unit = mock.units.party1
    unit.threat = 3
    mock.Event("UNIT_HEALTH", "party1")
    assert(Badge(1) == (name ~= "aggro"), name)
    unit.rez = true
    mock.Event("UNIT_HEALTH", "party1")
    assert(Slot(1) == (name ~= "resurrect" and REZ or nil), name)
    unit.rez, unit.summon = false, 1
    mock.Event("UNIT_HEALTH", "party1")
    assert(Slot(1) == (name ~= "summon" and PENDING or nil), name)
    unit.summon, unit.readyCheck = nil, "ready"
    mock.Event("READY_CHECK", "Ann", 30)
    mock.Event("UNIT_HEALTH", "party1")
    assert(Slot(1) == (name ~= "ready" and READY or nil), name)
    assert(Frame(1).health.value == 80 and #mock.errors == 0, name)
end

-- A member the client does not see (another zone, continent or instance): the
-- game cannot tell who cast their buffs, so none show. Debuffs stay.
M = World()
Party(M, 2)
local function Auras(visible)
    M.units.party1.visible = visible
    M.Auras("party1", { Mine(1), Aura(2, { expires = 10 }), Debuff(3, true, "Magic"),
        Debuff(4, false, "Curse") })
end
Auras(false)
assert(Ids(M, 1) == "3", Ids(M, 1))
assert(M.Icons(Frame(1))[1].y == 270, "the debuffs stay above the frame")
Auras(true)
assert(Ids(M, 1) == "1,3", "own buffs are back")
-- Leaving and returning in combat without any event: a look while shown.
M.combat = true
M.units.party1.visible = false
M.Elapse(0.5)
assert(Ids(M, 1) == "3", "left")
M.units.party1.visible = true
M.Elapse(0.5)
assert(Ids(M, 1) == "1,3", "returned")
assert(M.Icons(Frame(1))[1].y == 206 and M.Icons(Frame(1))[2].y == 270, "buffs below again")
-- A removable debuff comes and goes on a distant member.
M.units.party1.visible = false
M.Auras("party1", { Aura(2), Debuff(5, true, "Poison") })
assert(Ids(M, 1) == "5")
M.Auras("party1", { Aura(2) })
assert(Ids(M, 1) == "")
-- Out of range but visible keeps them.
M.combat = false
M.units.party1.inRange = false
Auras(true)
assert(Ids(M, 1) == "1,3", "merely out of range")
-- A secret answer counts as not seen.
M.combat = true
Auras(M.Secret(true))
assert(Ids(M, 1) == "3", "secret visibility")
Auras(true)
assert(Ids(M, 1) == "1,3")
-- Someone else takes the place while distant.
M.Join("party1", { visible = false, auras = { Aura(6), Debuff(7, true, "Magic") } })
M.Roster()
assert(Ids(M, 1) == "7")
-- The aura switch still wins, whatever the member does.
assert(M.Activate(M.Row("Party frame buffs and debuffs")))
assert(Ids(M, 1) == "")
M.units.party1.visible = true
M.Elapse(0.5)
assert(Ids(M, 1) == "")
assert(M.Activate(M.Row("Party frame buffs and debuffs")))
assert(Ids(M, 1) == "7" and #M.errors == 0)

-- Nor can it tell then that a player cast a debuff: no short one shows.
M = World()
Party(M, 2)
M.units.party1.visible = false
M.Auras("party1", { Soul(30), Debuff(3, true, "Magic"), Aura(4, { harmful = true, duration = 10 }) })
assert(Ids(M, 1) == "3", Ids(M, 1))
M.combat = true
M.units.party1.visible = true
M.Elapse(0.5)
assert(Ids(M, 1) == "3,30", "back")
M.units.party1.visible = false
M.Elapse(0.5)
assert(Ids(M, 1) == "3", "gone")
M.units.party1.visible = M.Secret(true)
M.Elapse(0.5)
assert(Ids(M, 1) == "3" and #M.errors == 0, "secret visibility")

-- Weakened Soul stands among the debuffs, whoever cast it, and only once.
M = World()
Party(M, 2)
M.Auras("party1", { Soul(30) })
assert(Ids(M, 1) == "30" and Ids(M, 1, SHORT) == "30", Ids(M, 1))
M.Auras("party1", { Soul(30, { from = "player" }) })
assert(Ids(M, 1) == "30", "the player's own")
-- Not: longer or permanent ones (Forbearance, Recently Bandaged), ones no
-- player cast, crowd control and ones with a dispel type.
M.Auras("party1", { Soul(1, { duration = 60 }), Soul(2, { duration = 0 }), Soul(3, { byPlayer = false }),
    Soul(4, { cc = true }), Soul(5, { dispel = "Magic" }), Soul(6, { dispel = "Curse" }),
    Soul(7, { dispel = "Disease" }), Soul(8, { dispel = "Poison" }), Soul(9, { dispel = "Bleed" }) })
assert(Ids(M, 1) == "", Ids(M, 1))
-- A removable one shows in its own group only, however short.
M.Auras("party1", { Soul(3, { removable = true, dispel = "Magic" }) })
assert(Ids(M, 1) == "3" and Ids(M, 1, DEBUFFS) == "3")
-- The one lasting longest takes the single place.
M.Auras("party1", { Soul(31, { duration = 8, expires = 90 }), Soul(30), Soul(32, { expires = 95 }) })
assert(Ids(M, 1) == "30", Ids(M, 1))
-- Four removable ones at most, so that it always has its place.
local full = { Soul(30) }
for id = 1, 5 do full[#full + 1] = Debuff(id, true, "Magic") end
M.Auras("party1", full)
assert(Ids(M, 1) == "1,2,3,4,30", Ids(M, 1))
-- Applied and gone in combat, unread.
M.combat = true
M.Auras("party2", { Soul(30) })
assert(Ids(M, 2) == "30" and issecretvalue(M.Icons(Frame(2))[1].texture))
assert(not M.Icons(Frame(2))[1].dispel, "no border without a dispel type")
M.Auras("party2", {})
assert(Ids(M, 2) == "" and #M.errors == 0)
-- The aura switch covers it, and it takes no mouse.
local icon = M.Icons(Frame(1))[5]
assert(icon.id == 30 and icon.width == 20)
assert(not rawget(icon.frame, "click") and not rawget(icon.frame, "motion"), "no mouse")
assert(rawget(icon.frame, "cooldown").reverse)
assert(M.Activate(M.Row("Party frame buffs and debuffs")))
assert(Ids(M, 1) == "")
assert(M.Activate(M.Row("Party frame buffs and debuffs")))
assert(Ids(M, 1) == "1,2,3,4,30" and #M.errors == 0)

-- One centered line in the row and one line beside the column, removable ones
-- first and 2 apart, whichever kinds there are.
for _, vertical in ipairs({ false, true }) do
    M = World(nil, { vertical = vertical })
    Party(M, 1)
    local x, y = At(1)
    for _, case in ipairs({ { 1, 1 }, { 2, 1 }, { 4, 1 }, { 0, 1 }, { 2, 0 } }) do
        local auras = case[2] == 1 and { Soul(30) } or {}
        for id = 1, case[1] do auras[#auras + 1] = Debuff(id, true, "Magic") end
        M.Auras("party1", auras)
        local icons = M.Icons(Frame(1))
        assert(#icons == case[1] + case[2])
        local width = #icons * 22 - 2
        local left = vertical and x + 124 or x + 60 - width / 2
        for place, shown in ipairs(icons) do
            assert(shown.x == left + (place - 1) * 22 and shown.y == (vertical and y + 8 or y + 50),
                ("%d+%d icon %d at %s,%s"):format(case[1], case[2], place, shown.x, shown.y))
        end
        assert(case[2] == 0 or icons[#icons].id == 30)
    end
    assert(#M.errors == 0)
end

-- Without the game's container the frames work as before.
M = World({ before = function() AuraContainerSortMethod = nil end })
Party(M, 2)
M.Event("PARTY_MEMBER_ENABLE", "party1")
assert(M.Activate(M.Row("Party frame buffs and debuffs")))
assert(Count() == 2 and #M.containers == 0 and #M.errors == 0)

-- The game's words for a dead and an offline member, where it has them.
M = World()
Party(M, 2)
DEAD, PLAYER_OFFLINE = "Mort", "Hors ligne"
M.units.party1.dead = true
M.Event("UNIT_HEALTH", "party1")
assert(Frame(1).status.text == "Mort", Frame(1).status.text)
M.units.party1.dead, M.units.party1.offline = false, true
M.Event("UNIT_CONNECTION", "party1", false)
assert(Frame(1).status.text == "Hors ligne", Frame(1).status.text)
DEAD, PLAYER_OFFLINE = nil, nil

M = World({ before = function() function GetLocale() return "deDE" end end })
assert(M.Row("Party frame layout") == nil and #M.ns.providers[1].controls == 12)
assert(M.Row("Anordnung der Gruppenfenster").options[2].label == "Spalte")
assert(M.Row("Stärkungs- und Schwächungszauber der Gruppe"))
assert(M.Row("Eingehende Heilung und Absorption an Gruppenfenstern"))
assert(M.Row("Gruppenfenster außer Reichweite abdunkeln"))
assert(M.Row("Statussymbole an Gruppenfenstern"))
-- Class portraits, by the game's option for other players' portraits.
local CVAR = "ReplaceOtherPlayerPortraits"
local function Option(M, value)
    M.cvars[CVAR] = value
    M.Event("CVAR_UPDATE", CVAR, value and "1" or "0")
end
local function Face(i) return Frame(i).portrait.portraitOf end
local function Icon(i) return Frame(i).portrait.atlas end

M = World()
Party(M, 2)
M.units.party2.class = "MAGE"
M.Roster()
assert(Face(1) == "party1" and not Icon(1))
for i = 1, 4 do
    local portrait = Frame(i).portrait
    local mask = portrait.mask
    assert(mask and mask.atlas == "CircleMask" and mask.points[1][1] == "ALL" and mask.points[1][2] == portrait)
    assert(portrait.width == 37 and portrait.height == 37)
end
Option(M, true)
assert(Icon(1) == "classicon-WARRIOR" and Icon(2) == "classicon-MAGE" and not Face(1))
assert(Frame(1).portrait.width == 37, "at the portrait's size")
Option(M, false)
assert(Face(1) == "party1" and not Icon(1))
-- Also in combat and under open party targeting.
M.Sort({ "player", "party1", "party2" })
M.Targeting("player")
M.combat = true
Option(M, true)
assert(Icon(1) == "classicon-WARRIOR" and #M.errors == 0)
M.units.party1.class = "DRUID"
M.Event("UNIT_PORTRAIT_UPDATE", "party1")
assert(Icon(1) == "classicon-DRUID")
M.units.party1.class = "ROGUE"
M.Event("PORTRAITS_UPDATED")
assert(Icon(1) == "classicon-ROGUE")
M.combat = false
M.Targeting(nil)
-- Greyed like a portrait.
M.units.party1.dead = true
M.Event("UNIT_HEALTH", "party1")
assert(Icon(1) == "classicon-ROGUE" and Frame(1).portrait.desaturated)
M.units.party1.dead, M.units.party1.offline = false, true
M.Event("UNIT_CONNECTION", "party1", false)
assert(Icon(1) == "classicon-ROGUE" and Frame(1).portrait.desaturated)
M.units.party1.offline = false
-- No player, no class or a secret one: the portrait.
for _, fields in ipairs({ { npc = true }, { class = false }, { class = M.Secret("MAGE") } }) do
    M.Join("party1", fields)
    M.Roster()
    assert(Face(1) == "party1" and not Icon(1))
end
-- Set before login, and the option for your own portrait changes nothing.
M = World({ cvars = { [CVAR] = true } })
Party(M, 1)
assert(Icon(1) == "classicon-WARRIOR")
M = World({ cvars = { ReplaceMyPlayerPortrait = true } })
Party(M, 1)
assert(Face(1) == "party1")
for _, name in ipairs({ "GetClassAtlas", "UnitClass", "UnitIsHumanPlayer" }) do
    M = World({ cvars = { [CVAR] = true }, before = function() _G[name] = nil end })
    Party(M, 1)
    assert(Face(1) == "party1" and #M.errors == 0, name)
end

-- Leader and role icons.
local LEADER = "UI-HUD-UnitFrame-Player-Group-LeaderIcon"
local GUIDE = "UI-HUD-UnitFrame-Player-Group-GuideIcon"
local TANK, HEALER, DPS = "roleicon-tiny-tank", "roleicon-tiny-healer", "roleicon-tiny-dps"
local function Shown(i, key)
    local icon = Frame(i).roles[key]
    if icon:IsVisible() then return icon.atlas end
end

M = World()
Party(M, 2)
assert(not Shown(1, "leader") and not Shown(1, "role"), "nothing without leadership or role")
M.units.party1.leader = true
M.Event("PARTY_LEADER_CHANGED")
assert(Shown(1, "leader") == LEADER and not Shown(2, "leader"))
M.combat = true
M.units.party1.leader, M.units.party2.leader = false, true
M.Event("PARTY_LEADER_CHANGED")
assert(not Shown(1, "leader") and Shown(2, "leader") == LEADER and #M.errors == 0)
M.lfg = true
M.Event("PARTY_LEADER_CHANGED")
assert(Shown(2, "leader") == GUIDE and not Shown(1, "leader"))
M.lfg = false
for role, atlas in pairs({ [0] = TANK, [1] = HEALER, [2] = DPS }) do
    M.units.party1.role = role
    M.Event("PLAYER_ROLES_ASSIGNED")
    assert(Shown(1, "role") == atlas and not Shown(2, "role"), atlas)
end
M.units.party1.role = nil
M.Event("PLAYER_ROLES_ASSIGNED")
assert(not Shown(1, "role"))
M.units.party1.role = 1
M.Roster()
assert(Shown(1, "role") == HEALER, "a roster update reads it too")
-- Secret answers show nothing.
M.units.party1.role, M.units.party2.leader = M.Secret(1), M.Secret(true)
M.Event("PLAYER_ROLES_ASSIGNED")
assert(not Shown(1, "role") and not Shown(2, "leader") and #M.errors == 0)
M.combat = false
-- They stay on dead and offline members, fade with the frame and take no mouse.
M.Join("party1", { leader = true, role = 0, inRange = false })
M.Roster()
assert(M.Reveal(Frame(1).alpha) == 0.5 and not Frame(1).roles.ignoreParentAlpha)
assert(not Frame(1).roles.click and not Frame(1).roles.motion)
for _, state in ipairs({ "dead", "offline" }) do
    M.units.party1[state] = true
    M.Event("UNIT_HEALTH", "party1")
    assert(Shown(1, "leader") == LEADER and Shown(1, "role") == TANK, state)
    M.units.party1[state] = false
end

-- Their places cover no name, bar, aura icon, mark or badge. Rectangles from the
-- anchors, on the screen.
local function Anchored(i, region, width, height)
    local x, y = At(i)
    local point = region.points[1]
    assert(point[1] == (point[3] or point[1]) and point[2] == Frame(i), "anchor")
    local left = x + point[4] + (point[1] == "TOPRIGHT" and Frame(i).width - width or 0)
    return { x = left, y = y + Frame(i).height + point[5] - height, width = width, height = height }
end
for _, vertical in ipairs({ false, true }) do
    M = World(nil, { vertical = vertical })
    Party(M, 4, { leader = true, role = 0, threat = 3 })
    for i = 1, 4 do
        local auras = {}
        for id = 1, 5 do
            auras[#auras + 1] = Mine(id)
            auras[#auras + 1] = Debuff(10 + id, true, "Magic")
        end
        auras[#auras + 1] = Soul(30)
        M.Auras("party" .. i, auras)
    end
    for i = 1, 4 do
        local button = Frame(i)
        local x, y = At(i)
        local others = {
            Anchored(i, button.name, button.name.width, button.name.height),
            Anchored(i, button.health, button.health.width, button.health.height),
            Anchored(i, button.power, button.power.width, button.power.height),
            -- The mark's slot and the aggro badge, around their centers.
            { x = x + 7 + 18.5 - 11, y = y + 53 - 6 - 18.5 - 11, width = 22, height = 22 },
            { x = x + 7 - 1 - 8, y = y + 53 - 6 - 37 + 6 - 8, width = 16, height = 16 },
        }
        for j = 1, 4 do
            for _, other in ipairs(M.Icons(Frame(j))) do others[#others + 1] = other end
        end
        local leader, role = button.roles.leader, button.roles.role
        assert(leader.width == 16 and leader.height == 16 and role.width == 12 and role.height == 12)
        local mine = { Anchored(i, leader, 16, 16), Anchored(i, role, 12, 12) }
        assert(not Overlap(mine[1], mine[2]))
        for _, icon in ipairs(mine) do
            for _, other in ipairs(others) do assert(not Overlap(icon, other), "icon over something") end
            assert(icon.x + icon.width <= x + 120, "the column's right side stays free")
        end
    end
end

-- The status marks switch covers both, also in combat and under open targeting,
-- and leaves a class portrait alone.
M = World({ cvars = { [CVAR] = true } })
Party(M, 2)
M.units.party1.leader, M.units.party1.role = true, 2
M.Roster()
local marks = M.Row("Party frame status marks")
assert(marks.tooltip:find("leader") and marks.tooltip:find("role"))
assert(M.Activate(marks))
assert(not Shown(1, "leader") and not Shown(1, "role") and Icon(1) == "classicon-WARRIOR")
M = World(nil, DeckPartyFramesDB)
Party(M, 2, { leader = true, role = 2 })
assert(not Shown(1, "leader") and not Shown(1, "role"), "off after a reload")
M.combat = true
assert(M.Activate(M.Row("Party frame status marks")))
assert(Shown(1, "leader") == LEADER and Shown(1, "role") == DPS)
M.combat = false
M.Sort({ "player", "party1", "party2" })
M.Targeting("player")
assert(M.Activate(M.Row("Party frame status marks")))
assert(not Shown(1, "leader") and #M.errors == 0)
M.Targeting(nil)

-- Each missing call drops only its own icon.
for _, case in ipairs({
    { "UnitIsGroupLeader", nil, DPS },
    { "UnitGroupRolesAssignedEnum", LEADER, nil },
    { "HasLFGRestrictions", LEADER, DPS },
}) do
    M = World({ before = function() _G[case[1]] = nil end })
    Party(M, 1, { leader = true, role = 2 })
    assert(Shown(1, "leader") == case[2] and Shown(1, "role") == case[3] and #M.errors == 0, case[1])
end
M = World({ before = function() Enum.LFGRole = nil end })
Party(M, 1, { leader = true, role = 2 })
assert(Shown(1, "leader") == LEADER and not Shown(1, "role"))
-- The game's unit tooltip under the pointer. The stand-ins do what Forever's
-- UnitFrame functions do to the frame and the tooltip; "fail" makes the game's
-- function raise, also after it took the tooltip.
local restricted, opened, fail = {}, {}, nil
local function Tooltips()
    restricted, opened, fail = {}, {}, nil
    GameTooltip = { shown = false, faded = 0 }
    function GameTooltip:IsOwned(owner) return self.owner == owner end
    function GameTooltip:Hide() self.shown = false end
    function GameTooltip:FadeOut() self.faded = self.faded + 1 end
    function UnitFrame_UpdateTooltip(self)
        if fail == "early" then error("no tooltip") end
        GameTooltip.owner, GameTooltip.shown = self, true
        if fail then error("half a tooltip") end
        opened[#opened + 1] = self.unit
        self.UpdateTooltip = UnitFrame_UpdateTooltip
    end
    function UnitFrame_OnEnter(self) UnitFrame_UpdateTooltip(self) end
    function UnitFrame_OnLeave(self)
        self.UpdateTooltip = nil
        GameTooltip:FadeOut()
    end
    PartyMemberBuffTooltip = setmetatable({}, { __index = function() error("the buff list was opened") end })
    C_Secrets = { ShouldUnitIdentityBeSecret = function(unit) return restricted[unit] == true end }
end
local function Enter(i) Frame(i):GetScript("OnEnter")(Frame(i)) end
local function Leave(i) Frame(i):GetScript("OnLeave")(Frame(i)) end

M = World({ before = Tooltips })
Party(M, 2)
Enter(1)
assert(GameTooltip.shown and GameTooltip.owner == Frame(1) and table.concat(opened) == "party1")
local guard = Frame(1).UpdateTooltip
assert(guard and guard ~= UnitFrame_UpdateTooltip, "the next refresh passes the guard")
guard(Frame(1))
assert(#opened == 2 and Frame(1).UpdateTooltip == guard)
Leave(1)
assert(GameTooltip.faded == 1 and not Frame(1).UpdateTooltip)
assert(Frame(1):GetAttribute("*type1") == "target" and Frame(1):GetAttribute("*type2") == "togglemenu"
    and Frame(1).clicks[1] == "AnyUp", "clicks changed")

-- Restricted members get none: a secret name, or a restricted identity.
for _, case in ipairs({
    function() M.units.party1.name = M.Secret("Ann") end,
    function() restricted.party1 = true end,
}) do
    M = World({ before = Tooltips })
    Party(M, 2)
    case()
    Enter(1)
    assert(not GameTooltip.shown and #opened == 0 and not Frame(1).UpdateTooltip)
    Leave(1)
end

-- A restriction while the tooltip shows takes it away at the next refresh, and
-- only this frame's.
M = World({ before = Tooltips })
Party(M, 2)
Enter(1)
restricted.party1 = true
Frame(1).UpdateTooltip(Frame(1))
assert(not GameTooltip.shown and #opened == 1)
local other = {}
GameTooltip.owner, GameTooltip.shown = other, true
Enter(1)
assert(GameTooltip.shown and GameTooltip.owner == other, "another tooltip was hidden")

-- An error of the game's function is caught, and what it left is hidden.
M = World({ before = Tooltips })
Party(M, 2)
fail = "late"
Enter(1)
assert(not GameTooltip.shown and #M.errors == 0)
GameTooltip.owner, GameTooltip.shown, fail = other, true, "early"
Enter(1)
assert(GameTooltip.shown, "another tooltip was hidden")
fail = nil
Enter(1)
guard = Frame(1).UpdateTooltip
fail = "late"
guard(Frame(1))
assert(not GameTooltip.shown and Frame(1).UpdateTooltip == guard)

-- Without the client's restriction query a secret name still counts.
M = World({ before = function() Tooltips() C_Secrets = nil end })
Party(M, 1)
Enter(1)
assert(GameTooltip.shown)

-- A missing function leaves the frames without a tooltip, and without an error.
for _, name in ipairs({ "UnitFrame_OnEnter", "UnitFrame_OnLeave", "GameTooltip" }) do
    M = World({ before = function() Tooltips() _G[name] = nil end })
    Party(M, 1)
    assert(not Frame(1):GetScript("OnEnter") and not Frame(1):GetScript("OnLeave") and #M.errors == 0, name)
end
GameTooltip, UnitFrame_OnEnter, UnitFrame_OnLeave, UnitFrame_UpdateTooltip = nil, nil, nil, nil
PartyMemberBuffTooltip, C_Secrets = nil, nil
print("party frames: settings, contents, secret values and layout: ok")
