-- DeckParty and DeckCentered together: from a press on a gamepad bar slot to
-- the pick's secure attributes. Simulation only: see tests/lib/secure_mock.lua.

-- ID, name, then what the game would answer. "range" nil means the spell has a
-- range but the check on the player has no answer; false means no range.
local BOOK = {
    { 2061, "Flash Heal", helpful = true, range = true },
    { 2054, "Heal", helpful = true, range = true },
    { 6063, "Heal", helpful = true, range = true }, -- a higher rank
    { 1243, "Fortitude", helpful = true, range = true },
    { 2006, "Resurrection", helpful = true },
    { 2010, "Resurrection", helpful = true },
    { 7328, "Redemption", helpful = true },
    { 2008, "Ancestral Spirit", helpful = true },
    { 20484, "Rebirth", helpful = true },
    { 437138, "Revive", helpful = true },
    { 527, "Dispel Magic", helpful = true },
    { 988, "Dispel Magic", helpful = true },
    { 528, "Cure Disease", helpful = true },
    { 552, "Abolish Disease" },
    { 1152, "Purify" },
    { 4987, "Cleanse" },
    { 2782, "Remove Curse" },
    { 8946, "Cure Poison" },
    { 2893, "Abolish Poison" },
    { 475, "Remove Lesser Curse" },
    { 526, "Cure Poison" },
    { 2870, "Cure Disease" },
    { 6940, "Blessing of Sacrifice", helpful = true },
    { 19752, "Divine Intervention", helpful = true },
    { 698, "Ritual of Summoning" },
    { 20473, "Holy Shock" },
    { 70001, "Either Way", helpful = true, harmful = true, range = true },
    { 588, "Inner Fire", helpful = true, range = false },
    { 136, "Mend Pet", helpful = true, range = true },
    { 3111, "Mend Pet", helpful = true, range = true },
    { 755, "Health Funnel", helpful = true, range = true },
    { 8071, "Stoneskin Totem", helpful = true },
    { 585, "Smite", harmful = true, range = true },
    { 70002, "A passive", helpful = true, range = true, passive = true },
    { 70003, "Another spec", helpful = true, range = true, offspec = true },
    { 70004, "Not yet learned", helpful = true, range = true, future = true },
    { 70006, "Overridden", helpful = true, range = true, base = 70005 },
}
local RECOGNIZED = {
    party = { 2061, 2054, 6063, 1243, 2006, 2010, 7328, 2008, 20484, 437138, 528, 552, 1152, 4987,
        2782, 8946, 2893, 475, 526, 2870, 6940, 19752, 698, 70005, 70006 },
    both = { 527, 988, 20473, 70001 },
    none = { 588, 136, 3111, 755, 8071, 585, 70002, 70003, 70004 },
}

local H, mock, ns, ring, book
local presses, wraps  -- what reached Blizzard's click, and wraps per button
local buttons, others

-- A fresh client session: saved variables survive, everything else is new.
local function World(options)
    options = options or {}
    DeckPartyHeader, DeckCenteredWheel_DeckParty = nil, nil
    H = assert(loadfile("tests/lib/secure_host.lua"))()
    mock, ns = H.mock, H.ns
    H.Load()
    ring = H.ring

    book = {}
    for _, spell in ipairs(options.book or BOOK) do book[#book + 1] = spell end
    local function Spell(id)
        for _, spell in ipairs(book) do
            if spell[1] == id then return spell end
        end
    end
    -- Names are client data, known whether or not the spell is learned.
    local names = {}
    for _, spell in ipairs(BOOK) do names[spell[1]] = spell[2] end
    C_Spell = {
        GetSpellName = function(id) return names[id] end,
        IsSpellHelpful = function(id) return (Spell(id) or {}).helpful or false end,
        IsSpellHarmful = function(id) return (Spell(id) or {}).harmful or false end,
        SpellHasRange = function(id) return (Spell(id) or {}).range ~= false end,
        IsSpellInRange = function(id, unit)
            assert(unit == "player")
            return (Spell(id) or {}).range or nil
        end,
    }
    Enum.SpellBookSpellBank = { Player = 0 }
    Enum.SpellBookItemType = { Spell = 1, FutureSpell = 2 }
    C_SpellBook = {
        GetNumSpellBookSkillLines = function() return 1 end,
        GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #book } end,
        GetSpellBookItemInfo = function(index, bank)
            assert(bank == 0)
            local spell = book[index]
            return { spellID = spell[1], actionID = spell.base or spell[1], name = spell[2],
                itemType = spell.future and 2 or 1,
                isPassive = spell.passive or false, isOffSpec = spell.offspec or false }
        end,
    }

    -- MainActionBarFrame's four pageable bars, two clusters of four each.
    presses, wraps, buttons, others = {}, {}, {}, {}
    local function Button(name, id)
        local button = CreateFrame("CheckButton", name, UIParent, "SecureFrameTemplate")
        button:SetID(id)
        button:RegisterForClicks("AnyUp", "LeftButtonDown")
        button:SetScript("OnClick", function(_, _, down)
            presses[#presses + 1] = name .. (down and " down" or " up")
        end)
        return button
    end
    local unit, slot = {}, 0
    for bar, anchor in ipairs({ "TopCenteredAnchor", "LeftCenteredAnchor",
        "RightCenteredAnchor", "BottomCenteredAnchor" }) do
        unit[anchor] = { Bar = {} }
        for _, side in ipairs({ "Left", "Right" }) do
            local cluster = {}
            unit[anchor].Bar[side] = cluster
            for index = 1, 4 do
                slot = slot + 1
                local button = Button("Bar" .. bar .. side .. index, slot)
                cluster["ActionButton" .. index] = button
                if bar == 1 and side == "Right" then
                    others[#others + 1] = button
                else
                    buttons[#buttons + 1] = button
                end
            end
        end
    end
    GamepadMainActionBarFrame = { PageUnit = unit }
    others[#others + 1] = Button("KeyboardBarButton", 1)

    local wrap = SecureHandlerWrapScript
    function SecureHandlerWrapScript(frame, ...)
        if frame.name and presses then wraps[frame.name] = (wraps[frame.name] or 0) + 1 end
        return wrap(frame, ...)
    end

    mock.group = "party"
    mock.units = { player = true, party1 = true, party2 = true }
    H.names = { player = "Me", party1 = "Ann", party2 = "Bob" }
    if options.before then options.before() end
    assert(loadfile("addons/DeckParty/DeckParty.lua"))("DeckParty", {})
    mock.Event("ADDON_LOADED", "SomethingElse")
    mock.Event("ADDON_LOADED", "DeckParty")
    mock.Event("PLAYER_LOGIN")
    mock.Event("SPELLS_CHANGED")
    mock.Event("PLAYER_ENTERING_WORLD")
end

-- Puts a spell (or any action) on the first button's slot.
local function Put(number, kind, id, subType)
    mock.slots[buttons[number]:GetID()] = { kind, id, subType }
end
-- A gamepad press: PressActionButton clicks on the way down only. Returns true
-- if Blizzard's own click ran.
local function Press(number)
    local before = #presses
    mock.Click(buttons[number].name, "LeftButton", true)
    return #presses > before
end
local function Stick(x, y) mock.stick = { x = x, y = y } end
-- Aim down, at the second of three people's lower-right share, and let go.
local function Flick(x, y)
    Stick(x or 0.87, y or -0.5)
    mock.Press("PADRSTICKRIGHT")
    Stick((x or 0.87) * 0.3, (y or -0.5) * 0.3)
    mock.Release("PADRSTICKRIGHT")
    Stick(0, 0)
    local actions = mock.actions
    mock.actions = {}
    return actions
end
local function Close()
    if ring:IsShown() then mock.Tap("PAD2") end
    mock.held, mock.actions, presses = {}, {}, {}
    Stick(0, 0)
end
-- The press was taken: the wheel is up and Blizzard saw nothing.
local function Opens(number)
    assert(not Press(number), "the press also reached the game")
    assert(ring:IsShown() and H.Drawn() and #mock.actions == 0, "no wheel")
end
local function Direct(number)
    assert(Press(number), "the press was taken")
    assert(not ring:IsShown() and #mock.actions == 0, "a wheel opened")
end
local function Casts(spell, unit)
    local actions = Flick()
    assert(#actions == 1 and actions[1].kind == "spell" and actions[1].value == spell
        and actions[1].unit == (unit or "party1"),
        "cast " .. tostring(actions[1] and actions[1].value))
    local button = DeckCenteredWheelStickRight
    assert(button:GetAttribute("type") == "spell" and button:GetAttribute("spell") == spell
        and button:GetAttribute("unit") == (unit or "party1"))
    H.Closed()
end
local function Listed(id)
    return DeckPartyHeader:GetAttribute("spell" .. id)
end
local function Row()
    for _, row in ipairs(ns.categories.extensions) do
        if row.source == "DeckParty" then return row end
    end
end

-- 3.1 and 3.4: active by default, one switch, stored account-wide.
DeckPartyDB = nil
World()
assert(DeckPartyDB.enabled == true and Row() and ns.ReadToggle(Row()) == true)
assert(Row().label == "Party wheel for friendly spells")
for _, toc in ipairs({ "addons/DeckParty/DeckParty.toc" }) do
    local contents = assert(io.open(toc, "r")):read("*a")
    assert(contents:find("## SavedVariables: DeckPartyDB", 1, true))
    assert(contents:find("## Dependencies: DeckCentered", 1, true))
    assert(not contents:find("SavedVariablesPerCharacter", 1, true))
end

-- 3.2: the spell list.
for flavor, ids in pairs(RECOGNIZED) do
    for _, id in ipairs(ids) do
        local expected = flavor ~= "none" and flavor or nil
        assert(Listed(id) == expected, ("spell %d listed as %s, not %s"):format(
            id, tostring(Listed(id)), flavor))
    end
end

-- 3.3: each of the 28 pageable buttons is wrapped once, and no other button.
assert(#buttons == 28)
mock.Event("PLAYER_ENTERING_WORLD")
mock.Event("PLAYER_REGEN_ENABLED")
for _, button in ipairs(buttons) do assert(wraps[button.name] == 1, button.name) end
for _, button in ipairs(others) do assert(not wraps[button.name], button.name) end
for _, button in ipairs(others) do
    mock.slots[button:GetID()] = { "spell", 2061 }
    local before = #presses
    mock.Click(button.name, "LeftButton", true)
    assert(#presses == before + 1 and not ring:IsShown())
end
mock.slots = {}

Put(1, "spell", 2061)
Put(2, "spell", 6063)
Put(3, "spell", 20473)
Put(4, "spell", 588)
Put(5, "spell", 2006)
Put(9, "spell", 136)
Put(10, "spell", 8071)
Put(11, "spell", 585)
Put(12, "item", 6948)
Put(13, "macro", 1, "spell")
Put(14, "flyout", 1)
Put(15, "spell", 2061, "assistedcombat")
Put(16, "companion", 2061)

for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    mock.target = {}
    Close()

    -- A heal in a fight with an enemy targeted; the pick keeps the target.
    mock.target = { attackable = true }
    Opens(1)
    Casts(2061)
    -- The rank in the pressed slot.
    Opens(2)
    Casts(6063)
    -- Yourself.
    Opens(1)
    local actions = Flick(0, 1)
    assert(#actions == 1 and actions[1].unit == "player" and actions[1].value == 2061)

    -- A resurrection with nothing targeted; a dead member can be picked.
    mock.target = {}
    mock.dead.party1 = true
    Opens(5)
    Casts(2006)
    mock.dead = {}

    -- Cases that cast directly.
    mock.group = nil
    Direct(1)
    mock.group = "raid"
    Direct(1)
    mock.group = "party"
    mock.target = { inParty = true } -- yourself, a member or a pet of the party
    Direct(1)
    Direct(5)
    mock.target = {} -- a friendly player outside the party
    Opens(1)
    Close()

    -- Spells that heal or harm.
    mock.target = { attackable = true }
    Direct(3)
    mock.target = {}
    Opens(3)
    Casts(20473)

    -- Presses that never open the wheel, and an empty slot.
    for _, number in ipairs({ 4, 9, 10, 11, 12, 13, 14, 15, 16, 17 }) do
        Direct(number)
    end

    -- While open: the same spell closes, also once an enemy is targeted.
    Opens(1)
    assert(not Press(1), "the closing press cast")
    H.Closed()
    assert(#mock.actions == 0)
    Opens(3)
    mock.target = { attackable = true }
    assert(not Press(3))
    H.Closed()
    mock.target = {}

    -- Another party spell switches and drops the aim; only it is cast.
    Opens(1)
    Stick(0.87, -0.5)
    mock.Press("PADRSTICKRIGHT")
    Opens(2)
    assert(not ring:GetAttribute("aimed") and H.Shown("Spell 6063") == false and H.Shown("Heal"))
    Stick(0, 0)
    mock.Release("PADRSTICKRIGHT")
    assert(#mock.actions == 0 and ring:IsShown())
    Casts(6063)

    -- Another rank is another spell.
    Opens(1)
    Opens(2)
    Close()

    -- Anything else works and leaves the wheel open.
    Opens(1)
    for _, number in ipairs({ 4, 11, 12, 13, 17 }) do
        assert(Press(number) and ring:IsShown())
    end
    Casts(2061)

    -- The slot is read when it is pressed: a page change in a fight.
    local first = buttons[1]:GetID()
    mock.slots[first + 100] = { "spell", 1243 }
    mock.Engine(buttons[1].SetID, buttons[1], first + 100)
    Opens(1)
    Casts(1243)
    mock.Engine(buttons[1].SetID, buttons[1], first)

    -- A release never casts. A mouse click acts on release, so a taken press
    -- takes it too; an untouched press keeps it.
    local before = #presses
    mock.Click(buttons[1].name, "LeftButton", true)
    mock.Click(buttons[1].name, "LeftButton", false)
    assert(#presses == before and ring:IsShown() and #mock.actions == 0, "the release cast")
    mock.Click(buttons[1].name, "LeftButton", true)
    mock.Click(buttons[1].name, "LeftButton", false)
    assert(#presses == before and #mock.actions == 0, "the closing click's release cast")
    H.Closed()
    Close()
    mock.Click(buttons[4].name, "LeftButton", true)
    mock.Click(buttons[4].name, "LeftButton", false)
    assert(table.concat(presses, ", ") == buttons[4].name .. " down, " .. buttons[4].name .. " up")
    Close()

    -- No right stick: the press is left alone.
    mock.pad = false
    Direct(1)
    mock.pad = true
end

-- Nothing is written to Blizzard's buttons.
for _, button in ipairs(buttons) do
    assert(next(button.attributes) == nil, button.name .. " got an attribute")
end

mock.SetCombat(false)
mock.Engine(ring.SetAttribute, ring, "stick", nil)
Direct(1)
mock.Event("GAME_PAD_CONFIGS_CHANGED")
Opens(1)
Close()

-- Learned spells count at once outside combat, and after a fight.
book[#book + 1] = { 70010, "New Heal", helpful = true, range = true }
Put(6, "spell", 70010)
Direct(6)
mock.Event("SPELLS_CHANGED")
Opens(6)
Close()
mock.SetCombat(true)
book[#book + 1] = { 70011, "Newer Heal", helpful = true, range = true }
Put(7, "spell", 70011)
mock.Event("SPELLS_CHANGED")
Direct(7)
mock.SetCombat(false)
Opens(7)
Close()
-- A forgotten spell leaves the list.
table.remove(book)
mock.Event("SPELLS_CHANGED")
assert(Listed(70011) == nil)
Direct(7)

-- 3.4: off at once outside combat.
assert(ns.ActivateSetting(Row()))
assert(DeckPartyDB.enabled == false and ns.ReadToggle(Row()) == false)
Direct(1)
assert(ns.ActivateSetting(Row()))
Opens(1)
Close()
-- In a fight the switch shows off at once and applies when it ends.
mock.SetCombat(true)
assert(ns.ActivateSetting(Row()))
assert(ns.ReadToggle(Row()) == false)
Opens(1)
Casts(2061)
mock.SetCombat(false)
Direct(1)
-- After a reload, also on another character, it stays off; then on again.
World()
Put(1, "spell", 2061)
assert(DeckPartyDB.enabled == false and ns.ReadToggle(Row()) == false)
Direct(1)
mock.SetCombat(true)
assert(ns.ActivateSetting(Row()))
Direct(1)
mock.SetCombat(false)
Opens(1)
Casts(2061)

-- Loaded during a fight (a reload): everything is set up when it ends.
World({ before = function() mock.combat = true end })
Put(1, "spell", 2061)
assert(not DeckCenteredWheel_DeckParty and not wraps[buttons[1].name])
Direct(1)
mock.SetCombat(false)
assert(wraps[buttons[1].name] == 1)
Opens(1)
Casts(2061)

-- 3.1: a DeckCentered without party wheels leaves DeckParty inactive.
for _, older in ipairs({
    function() DeckCentered.RegisterWheel = nil end,
    -- The released RegisterWheel reads groups, which a party wheel has none of.
    function()
        function DeckCentered:RegisterWheel(spec)
            local data, reason = ns.BuildWheelPages(spec, { spell = true })
            return data ~= nil, reason
        end
    end,
    function() DeckCentered = nil end,
}) do
    World({ before = older })
    Put(1, "spell", 2061)
    assert(not DeckPartyHeader and next(wraps) == nil and not (DeckCentered and Row()))
    mock.Event("PLAYER_REGEN_ENABLED")
    Direct(1)
end

io.write("party casting: ok\n")
