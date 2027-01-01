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
local casts, releases, wraps  -- what Blizzard's click did, and wraps per button
local buttons, others
local timers  -- what waits for the next frame
local mouse  -- the buttons' clickedUsingMouse, which only Blizzard touches

-- A fresh client session: saved variables survive, everything else is new.
local function World(options)
    options = options or {}
    DeckPartyHeader, DeckCenteredWheel_DeckParty = nil, nil
    H = assert(loadfile("tests/lib/secure_host.lua"))()
    mock, ns = H.mock, H.ns
    H.Load()
    ring = H.ring

    timers = {}
    C_Timer = { After = function(seconds, callback)
        assert(seconds == 0)
        timers[#timers + 1] = callback
    end }
    GamepadExtraButtonsDB = options.paddles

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
        GetSpellTexture = function(id) return names[id] and 100000 + id end,
        IsSpellHelpful = function(id) return (Spell(id) or {}).helpful or false end,
        IsSpellHarmful = function(id) return (Spell(id) or {}).harmful or false end,
        SpellHasRange = function(id) return (Spell(id) or {}).range ~= false end,
        -- For the player the spell's own answer, for others the mock's.
        IsSpellInRange = function(id, unit)
            if unit == "player" then return (Spell(id) or {}).range or nil end
            mock.asked[unit] = id
            local range = mock.range[unit]
            if range == nil then return true end
            return range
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
    casts, releases, wraps, buttons, others, mouse = {}, 0, {}, {}, {}, {}
    -- A button as Forever builds it. TriggerSecureClick and
    -- SecureActionButton_OnClick: a gamepad press acts on the way down, a mouse
    -- click, marked by OnMouseDown, on release. An attribute for the clicked
    -- button's name comes before the plain one, and "" means no action.
    local function Button(name, id)
        local button = CreateFrame("CheckButton", name, UIParent, "SecureFrameTemplate")
        button:SetID(id)
        button:RegisterForClicks("AnyUp", "LeftButtonDown", "RightButtonDown")
        button:SetAttribute("type", "action")
        button:SetAttribute("typerelease", "actionrelease")
        button:SetScript("OnClick", function(self, clicked, down)
            local keyPress = not mouse[name]
            if mouse[name] and not down then mouse[name] = false end
            local suffix = clicked == "LeftButton" and "1" or clicked == "RightButton" and "2" or "-" .. clicked
            local function Modified(attribute)
                local value = self.attributes[attribute .. suffix] or self.attributes["*" .. attribute .. suffix]
                    or self.attributes[attribute]
                return value ~= "" and value
            end
            if (down and keyPress) or (not down and not keyPress) then
                if Modified("type") then casts[#casts + 1] = name end
            elseif not down and Modified("typerelease") then
                releases = releases + 1  -- with ActionButtonUseKeyHeldSpell on
            end
        end)
        button:SetScript("OnDragStart", function() mouse[name] = false end)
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
    function SecureHandlerWrapScript(frame, script, ...)
        local key = frame.name and frame.name .. " " .. script
        if key and casts then wraps[key] = (wraps[key] or 0) + 1 end
        return wrap(frame, script, ...)
    end

    mock.group = "party"
    mock.units = { player = true, party1 = true, party2 = true }
    H.names = { player = "Me", party1 = "Ann", party2 = "Bob" }
    if options.before then options.before() end
    assert(loadfile("DeckCentered_Party/DeckCentered_Party.lua"))("DeckCentered_Party", {})
    mock.Event("ADDON_LOADED", "SomethingElse")
    mock.Event("ADDON_LOADED", "DeckCentered_Party")
    mock.Event("PLAYER_LOGIN")
    mock.Event("SPELLS_CHANGED")
    mock.Event("PLAYER_ENTERING_WORLD")
end

-- Puts a spell (or any action) on the first button's slot.
local function Put(number, kind, id, subType)
    mock.slots[buttons[number]:GetID()] = { kind, id, subType }
end
-- PressActionButton clicks the button on the way down and again on release.
-- True if Blizzard's click did the slot's action, which it may do once.
local function Press(number)
    local before, name = #casts, buttons[number].name
    mock.Click(name, "LeftButton", true)
    mock.Click(name, "LeftButton", false)
    assert(#casts <= before + 1, "cast twice")
    return #casts > before
end
local function MouseDown(number, clicked)
    mouse[buttons[number].name] = true
    mock.Click(buttons[number].name, clicked or "LeftButton", true)
end
local function MouseUp(number, clicked)
    mock.Click(buttons[number].name, clicked or "LeftButton", false)
end
-- The mouse leaves the button held down: a drag starts and no click follows.
local function Drag(number)
    local button = buttons[number]
    button:GetScript("OnDragStart")(button, "LeftButton")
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
    mock.held, mock.actions, casts = {}, {}, {}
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
local function Rows()
    return assert(loadfile("tests/lib/settings_rows.lua"))()(ns)
end
local function Row()
    return Rows().Find(nil, "Party")
end

-- 3.1 and 3.4: active by default, one switch, stored account-wide.
DeckPartyDB = nil
World()
assert(DeckPartyDB.enabled == true and Row() and Row().get() == true)
assert(Row().label == "Party wheel for friendly spells")
for _, toc in ipairs({ "DeckCentered_Party/DeckCentered_Party.toc" }) do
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
for _, button in ipairs(buttons) do
    assert(wraps[button.name .. " OnClick"] == 1 and wraps[button.name .. " OnDragStart"] == 1, button.name)
end
for _, button in ipairs(others) do assert(not wraps[button.name .. " OnClick"], button.name) end
for _, button in ipairs(others) do
    mock.slots[button:GetID()] = { "spell", 2061 }
    local before = #casts
    mock.Click(button.name, "LeftButton", true)
    mock.Click(button.name, "LeftButton", false)
    assert(#casts == before + 1 and not ring:IsShown())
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
    for _, who in ipairs({ "player", "party1", "partypet1" }) do
        mock.target = { unit = who }
        Direct(1)
        Direct(5)
    end
    -- A friendly player outside the party.
    mock.target = { unit = "outsider" }
    Opens(1)
    Casts(2061)
    mock.target = {}
    -- Alone in a party: nobody to share the wheel with.
    mock.units = { player = true }
    Direct(1)
    mock.units = { player = true, party1 = true, party2 = true }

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

    -- A mouse click acts on release. A taken press never does, and Blizzard's
    -- button is back to normal afterwards.
    Close()
    for _, clicked in ipairs({ "LeftButton", "RightButton" }) do
        MouseDown(1, clicked)
        MouseUp(1, clicked)
        assert(#casts == 0 and ring:IsShown(), "the release cast")
        assert(not mouse[buttons[1].name], "the button still thinks the mouse is down")
        Close()
    end
    -- So a later gamepad press acts on the way down again.
    MouseDown(1)
    MouseUp(1)
    Close()
    mock.group = nil
    mock.Click(buttons[1].name, "LeftButton", true)
    assert(#casts == 1, "the next press waits for its release")
    mock.Click(buttons[1].name, "LeftButton", false)
    assert(#casts == 1)
    mock.group = "party"
    Close()
    -- Also with the game releasing held spells on key up.
    releases = 0
    Opens(1)
    assert(releases == 0, "the release reached the action")
    Close()
    -- An untouched mouse click casts once.
    MouseDown(4)
    MouseUp(4)
    assert(#casts == 1 and casts[1] == buttons[4].name)
    Close()

    -- Other presses between the edges, on other buttons: they work, and the
    -- taken one still does not cast.
    for _, other in ipairs({ 2, 11 }) do
        MouseDown(1)
        Press(other)
        MouseUp(1)
        assert(#casts == (other == 11 and 1 or 0), "the taken press cast")
        assert(casts[1] ~= buttons[1].name, "the taken press cast")
        Close()
    end
    MouseDown(1)
    MouseDown(4)
    MouseUp(4)
    MouseUp(1)
    assert(#casts == 1 and casts[1] == buttons[4].name)
    Close()
    -- The same button again from the pad while the mouse is held.
    MouseDown(1)
    mock.group = nil
    Press(1)
    mock.group = "party"
    MouseUp(1)
    assert(#casts == 0, "the mouse press cast after the pad's")
    Close()
    MouseDown(1)
    assert(not Press(1)) -- the same spell closes
    MouseUp(1)
    assert(#casts == 0)
    H.Closed()
    -- A page change between the edges.
    local first = buttons[1]:GetID()
    MouseDown(1)
    mock.Engine(buttons[1].SetID, buttons[1], first + 50)
    MouseUp(1)
    mock.Engine(buttons[1].SetID, buttons[1], first)
    assert(#casts == 0, "a page change let the release cast")
    Close()
    -- Dragged off, so no release: the next press is an ordinary one.
    for _, later in ipairs({ "pad", "mouse" }) do
        MouseDown(1)
        Drag(1)
        Close()
        mock.group = nil
        if later == "pad" then
            assert(Press(1), "the press after a drag was lost")
        else
            MouseDown(1)
            MouseUp(1)
            assert(#casts == 1, "the click after a drag was lost")
        end
        mock.group = "party"
        Close()
    end
    -- And should a release follow a drag after all, it casts nothing.
    MouseDown(1)
    Drag(1)
    MouseUp(1)
    assert(#casts == 0)
    Close()

    -- No right stick: the press is left alone.
    mock.pad = false
    Direct(1)
    mock.pad = true
end

-- On Blizzard's buttons: only the hook's own attributes, none left pending.
local ADDED = { ["*type-deckparty"] = "", ["*typerelease-deckparty"] = "" }
for _, button in ipairs(buttons) do
    for name, value in pairs(button.attributes) do
        assert(name == "type" or name == "typerelease" or ADDED[name] == value,
            button.name .. " got " .. name)
    end
end
for _, number in ipairs({ 4, 11, 12, 13 }) do
    assert(not buttons[number].attributes["*type-deckparty"], "an untouched press wrote to its button")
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

-- 3.4: off means off, also with its wheel open.
Opens(1)
assert(Rows().Activate(Row()))
H.Closed()
assert(Press(1), "switched off, the spell did not cast")
assert(Rows().Activate(Row()))
Close()
mock.SetCombat(true)
Opens(1)
assert(Rows().Activate(Row()))
mock.SetCombat(false)
H.Closed()
assert(Press(1), "switched off in the fight, the spell did not cast")
assert(Rows().Activate(Row()))
Close()

-- 3.4: off at once outside combat.
assert(Rows().Activate(Row()))
assert(DeckPartyDB.enabled == false and Row().get() == false)
Direct(1)
assert(Rows().Activate(Row()))
Opens(1)
Close()
-- In a fight the switch shows off at once and applies when it ends.
mock.SetCombat(true)
assert(Rows().Activate(Row()))
assert(Row().get() == false)
Opens(1)
Casts(2061)
mock.SetCombat(false)
Direct(1)
-- After a reload, also on another character, it stays off; then on again.
World()
Put(1, "spell", 2061)
assert(DeckPartyDB.enabled == false and Row().get() == false)
Direct(1)
mock.SetCombat(true)
assert(Rows().Activate(Row()))
Direct(1)
mock.SetCombat(false)
Opens(1)
Casts(2061)

-- Loaded during a fight (a reload): everything is set up when it ends.
World({ before = function() mock.combat = true end })
Put(1, "spell", 2061)
assert(not DeckCenteredWheel_DeckParty and next(wraps) == nil)
Direct(1)
mock.SetCombat(false)
assert(wraps[buttons[1].name .. " OnClick"] == 1)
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
}) do
    World({ before = older })
    Put(1, "spell", 2061)
    assert(not DeckPartyHeader and next(wraps) == nil and not Row())
    mock.Event("PLAYER_REGEN_ENABLED")
    Direct(1)
end

-- The registered switch, in English and German.
World()
assert(Row().label == "Party wheel for friendly spells" and Row().default == true)
assert(Row().tooltip:find("choose a party member", 1, true))
-- The host sets the locale when it loads; the module reads it as it loads.
World({ before = function() function GetLocale() return "deDE" end end })
assert(Row().label == "Gruppenrad für Hilfszauber" and Row().tooltip:find("Gruppenmitglieds", 1, true))

-- A pick the spell has no target in casts nothing, on the player neither; what
-- the spell can target goes with its name to DeckCentered.
World()
local REACH = { [2006] = "dead", [2010] = "dead", [7328] = "dead", [2008] = "dead", [20484] = "dead",
    [437138] = "dead", [698] = "any", [527] = "harm", [988] = "harm", [20473] = "harm", [70001] = "harm" }
for flavor, ids in pairs(RECOGNIZED) do
    for _, id in ipairs(ids) do
        local got = DeckPartyHeader:GetAttribute("reach" .. id)
        assert(got == (flavor ~= "none" and REACH[id] or nil), ("reach %s for %d"):format(tostring(got), id))
    end
end
Put(1, "spell", 2061)
Put(2, "spell", 2006)
Put(3, "spell", 527)
Put(4, "spell", 698)
local function Standing(standing)
    mock.assist, mock.attack, mock.dead, mock.connected, mock.visible, mock.phase, mock.range
        = {}, {}, {}, {}, {}, {}, {}
    for switch, value in pairs(standing) do mock[switch].party1 = value end
end
local function Nobody(number, what)
    Opens(number)
    assert(#Flick() == 0 and #mock.refusals == 0 and ring:IsShown(), what)
    Close()
end
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    Close()
    Standing({ assist = false })
    Nobody(1, "a heal on an unassistable member")
    Standing({ dead = true })
    Nobody(1, "a heal on a dead member")
    Standing({ assist = false, dead = true })
    Opens(2)
    Casts(2006)
    Standing({ assist = false, attack = true })
    Opens(3)
    Casts(527)
    Standing({ assist = false, visible = false, phase = 1, range = false })
    Opens(4)
    Casts(698)
    assert(#mock.refusals == 0)
end
-- Only in combat: snippets cannot tell that a member is not drawn or offline.
for _, standing in ipairs({ { visible = false }, { connected = false } }) do
    standing.assist, standing.dead = false, true
    Standing(standing)
    Opens(2)
    Casts(2006)
end
-- Known and unprotected: should the game call an undrawn member assistable, a
-- heal picked on them goes to the game, which may put it on the player.
Standing({ visible = false })
Opens(1)
Casts(2061)
mock.SetCombat(false)
Standing({})

-- A rescan drops what a spell no longer reaches, and an overridden spell's
-- base ID carries the reach too.
World()
local either = { 70030, "Either Way", helpful = true, harmful = true, range = true, base = 70031 }
local function Reach(expected, listed, what)
    mock.Event("SPELLS_CHANGED")
    for _, id in ipairs({ 70030, 70031 }) do
        assert(DeckPartyHeader:GetAttribute("reach" .. id) == expected, what .. ": reach of " .. id)
        assert(Listed(id) == listed, what .. ": flavor of " .. id)
    end
end
book[#book + 1] = either
Reach("harm", "both", "learned")
Put(1, "spell", 70031)
mock.assist, mock.attack = { party1 = false }, { party1 = true }
Opens(1)
Casts(70031)
mock.assist, mock.attack = {}, {}
either.harmful = false
Reach(nil, "party", "no longer harms")
either.harmful = true
Reach("harm", "both", "harms again")
table.remove(book)
Reach(nil, nil, "forgotten")

-- GamepadExtraButtons: one hidden button per paddle and layer, clicked once per
-- press by its router, with the layer as the button name and no down state.
local function NextFrame()
    local due = timers
    timers = {}
    for _, callback in ipairs(due) do callback() end
end
local LAYERS = { Base = "geb", LT = "gebLT", RT = "gebRT", LTRT = "gebLTRT" }
local function Paddle(id)
    for layer in pairs(LAYERS) do
        local name = "GamepadExtraButtonsAction" .. id .. layer
        local button = CreateFrame("Button", name, nil, "SecureActionButtonTemplate")
        _G[name] = button
        button:SetScript("OnClick", function(self, clicked, down)
            assert(clicked == LAYERS[layer] and not down, "the click was changed")
            if self:GetAttribute("type") == "action" then casts[#casts + 1] = name end
        end)
        button:Hide()
    end
end
local function Assign(id, layer, slot, ...)
    local button = _G["GamepadExtraButtonsAction" .. id .. layer]
    button:SetAttribute("type", "action")
    button:SetAttribute("action", slot)
    mock.slots[slot] = { ... }
end
local function PressPaddle(id, layer)
    local before = #casts
    mock.Click("GamepadExtraButtonsAction" .. id .. layer, LAYERS[layer])
    assert(#casts <= before + 1, "cast twice")
    return #casts > before
end
local function PaddleOpens(id, layer)
    assert(not PressPaddle(id, layer), "the press also cast")
    assert(ring:IsShown() and H.Drawn() and #mock.actions == 0, "no wheel")
end
local function PaddleDirect(id, layer)
    assert(PressPaddle(id, layer), "the press was taken")
    assert(not ring:IsShown() and #mock.actions == 0, "a wheel opened")
end
local function Wraps(id, layer)
    return wraps["GamepadExtraButtonsAction" .. id .. layer .. " OnClick"]
end

-- Its buttons come after this module's turn at the same event.
World({ paddles = { buttons = { { id = "L1" }, { id = "R1" } } } })
Paddle("L1")
Paddle("R1")
NextFrame()
mock.Event("PLAYER_ENTERING_WORLD")
NextFrame()
for _, id in ipairs({ "L1", "R1" }) do
    for layer in pairs(LAYERS) do assert(Wraps(id, layer) == 1, id .. layer) end
end
Put(1, "spell", 2061)
Assign("L1", "Base", 60, "spell", 2061)
Assign("L1", "LT", 61, "spell", 527)
Assign("L1", "RT", 62, "spell", 585)
Assign("L1", "LTRT", 63, "item", 6948)
Assign("R1", "Base", 64, "spell", 6063)
Assign("R1", "LT", 65, "macro", 1, "spell")
Assign("R1", "RT", 66, "spell", 588)
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    Close()
    -- The pick keeps the enemy targeted and casts the pressed rank.
    mock.target = { attackable = true }
    PaddleOpens("L1", "Base")
    Casts(2061)
    PaddleOpens("R1", "Base")
    Casts(6063)
    -- Dispel goes to an enemy, else to the wheel.
    PaddleDirect("L1", "LT")
    mock.target = {}
    PaddleOpens("L1", "LT")
    Casts(527)
    for _, press in ipairs({ { "L1", "RT" }, { "L1", "LTRT" }, { "R1", "LT" }, { "R1", "RT" } }) do
        PaddleDirect(press[1], press[2])
    end
    -- The same spell closes, from the paddle or the bar; another one switches.
    PaddleOpens("L1", "Base")
    assert(not PressPaddle("L1", "Base"), "the closing press cast")
    H.Closed()
    PaddleOpens("L1", "Base")
    assert(not Press(1))
    H.Closed()
    Opens(1)
    PaddleOpens("R1", "Base")
    Casts(6063)
    -- Cases that cast directly.
    mock.group = nil
    PaddleDirect("L1", "Base")
    mock.group = "raid"
    PaddleDirect("L1", "Base")
    mock.group = "party"
    mock.target = { unit = "party1" }
    PaddleDirect("L1", "Base")
    mock.target = {}
    mock.pad = false
    PaddleDirect("L1", "Base")
    mock.pad = true
end
mock.SetCombat(false)
Close()
-- An emptied slot does nothing, and the switch covers paddles too.
GamepadExtraButtonsActionL1Base:SetAttribute("type", nil)
assert(not PressPaddle("L1", "Base") and not ring:IsShown())
GamepadExtraButtonsActionL1Base:SetAttribute("type", "action")
assert(Rows().Activate(Row()))
PaddleDirect("L1", "Base")
assert(Rows().Activate(Row()))
PaddleOpens("L1", "Base")
Close()
-- A paddle added later counts once a spell is dropped on it.
GamepadExtraButtonsDB.buttons[3] = { id = "L2" }
Paddle("L2")
Assign("L2", "Base", 67, "spell", 2061)
mock.Event("ACTIONBAR_SLOT_CHANGED", 67)
mock.Event("ACTIONBAR_SLOT_CHANGED", 67)
assert(Wraps("L2", "Base") == 1 and Wraps("L1", "Base") == 1)
PaddleOpens("L2", "Base")
Close()
-- During a fight nothing is hooked; its end catches up.
GamepadExtraButtonsDB.buttons[4] = { id = "R2" }
Paddle("R2")
mock.SetCombat(true)
mock.Event("ACTIONBAR_SLOT_CHANGED", 67)
NextFrame()
assert(not Wraps("R2", "Base"))
mock.SetCombat(false)
NextFrame()
assert(Wraps("R2", "Base") == 1)
-- Saved data of another shape, or renamed buttons: the bars still work.
for _, paddles in ipairs({ 1, { buttons = 1 }, { buttons = { { id = "X9" }, {} } } }) do
    World({ paddles = paddles })
    NextFrame()
    Put(1, "spell", 2061)
    Opens(1)
    Close()
end
GamepadExtraButtonsDB = nil

io.write("party casting: ok\n")
