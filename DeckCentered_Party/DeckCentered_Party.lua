-- A press of a party spell on Blizzard's gamepad bars, or on a paddle slot of
-- GamepadExtraButtons, opens DeckCentered's party wheel for it instead of casting.
local ADDON_NAME = ...
local ID = "DeckParty"

local de = GetLocale() == "deDE"
local text = {
    title = de and "Gruppe" or "Party",
    toggle = de and "Gruppenrad für Hilfszauber" or "Party wheel for friendly spells",
    toggleHelp = de and "Ein Hilfszauber auf Blizzards Controller-Leisten öffnet ein Rad zur Wahl des "
        .. "Gruppenmitglieds, statt sofort zu wirken."
        or "Pressing a friendly spell on Blizzard's gamepad bars opens a wheel to choose a party member "
        .. "instead of casting at once.",
}

-- Spells the range check on the player below cannot be trusted with. One ID
-- per spell: every rank shares its name. "both" may also go on an enemy.
-- IDs and texts: Wowhead Forever tooltips, checked 2026-12-24,
-- https://www.wowhead.com/forever/spell=<ID>
local NAMED = {
    -- Resurrections need a dead target, which the player is not.
    [2006] = "party",   -- Resurrection
    [7328] = "party",   -- Redemption
    [2008] = "party",   -- Ancestral Spirit
    [20484] = "party",  -- Rebirth
    [437138] = "party", -- Revive
    -- Dispels, whatever there is to remove.
    [527] = "both",     -- Dispel Magic
    [528] = "party",    -- Cure Disease (priest)
    [552] = "party",    -- Abolish Disease
    [1152] = "party",   -- Purify
    [4987] = "party",   -- Cleanse
    [2782] = "party",   -- Remove Curse
    [8946] = "party",   -- Cure Poison (druid)
    [2893] = "party",   -- Abolish Poison
    [475] = "party",    -- Remove Lesser Curse
    [526] = "party",    -- Cure Poison (shaman)
    [2870] = "party",   -- Cure Disease (shaman)
    -- For another party member only.
    [6940] = "party",   -- Blessing of Sacrifice
    [19752] = "party",  -- Divine Intervention
    [698] = "party",    -- Ritual of Summoning
    -- Heals or harms.
    [20473] = "both",   -- Holy Shock
}
-- What the wheel may refuse to pick is up to the spell: resurrections go on the
-- dead, and Ritual of Summoning on anyone, wherever they are.
local RESURRECT = { 2006, 7328, 2008, 20484, 437138 }
local ANYONE = 698
-- Helpful, but only for the caster's own pet.
local PET_ONLY = {
    [136] = true,       -- Mend Pet
    [755] = true,       -- Health Funnel
}

-- Leaves a press alone, or opens or closes the wheel for the spell in its slot
-- and goes on. %s is where the pressed button keeps its slot.
local TAKE = [[
    if not control:GetAttribute("enabled") then return end
    local slot = %s
    if not slot or slot == 0 then return end
    local kind, spell, subType = GetActionInfo(slot)
    if kind ~= "spell" or not spell or subType == "assistedcombat" then return end
    local wheel = control:GetFrameRef("wheel")
    if not wheel then return end
    if not wheel:RunAttribute("close", spell) then
        local flavor = control:GetAttribute("spell" .. spell)
        if not flavor then return end
        if PlayerInGroup() ~= "party" then return end
        if flavor == "both" and PlayerCanAttack("target") then return end
        if UnitPlayerOrPetInParty("target") then return end
        if not wheel:RunAttribute("cast", spell, control:GetAttribute("reach" .. spell)) then return end
        control:SetAttribute("opened", spell)
    end
]]
-- Runs before a wrapped button's click. A press the wheel takes is stopped by
-- returning false. Its release must still reach Blizzard's handler, which
-- resets the button's mouse state, so it runs under a button name whose action
-- attributes are empty: it does nothing. The mark sits on the pressed button, so
-- other buttons and page changes cannot lose it.
local HOOK = [[
    if not down then
        if self:GetAttribute("deckparty-taken") then
            self:SetAttribute("deckparty-taken", nil)
            return "deckparty"
        end
        return
    end
]] .. TAKE:format("self:GetID()") .. [[
    self:SetAttribute("*type-deckparty", "")
    self:SetAttribute("*typerelease-deckparty", "")
    self:SetAttribute("deckparty-taken", true)
    return false
]]
-- GamepadExtraButtons clicks a slot's hidden button once per press, without a
-- down state, so every click is a press and there is no release to let through.
local PADDLE = TAKE:format([[self:GetAttribute("type") == "action" and self:GetAttribute("action")]])
    .. "return false"
-- A drag ends a mouse press without a release.
local DRAG = [[
    self:SetAttribute("deckparty-taken", nil)
]]
-- Closes the wheel a press opened.
local SHUT = [[
    local wheel, spell = self:GetFrameRef("wheel"), self:GetAttribute("opened")
    if wheel and spell then wheel:RunAttribute("close", spell) end
]]

local header
local wrapped = {}
local listed = {}  -- the spell attributes on the header
local reaches = {}  -- the reach attributes on the header
local linked

-- MainActionBarFrame.xml: the four pageable bars. The top bar's right cluster
-- is reserved for jump, interact and the like.
local function NativeButtons()
    local unit = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
    local found = {}
    if not unit then return found end
    for barIndex, anchor in ipairs({ "TopCenteredAnchor", "LeftCenteredAnchor",
        "RightCenteredAnchor", "BottomCenteredAnchor" }) do
        local bar = unit[anchor] and unit[anchor].Bar
        for _, side in ipairs({ "Left", "Right" }) do
            local cluster = bar and bar[side]
            if cluster and not (barIndex == 1 and side == "Right") then
                for index = 1, 4 do
                    local button = cluster["ActionButton" .. index]
                    if button then found[#found + 1] = button end
                end
            end
        end
    end
    return found
end

local function Wrap()
    for _, button in ipairs(NativeButtons()) do
        if not wrapped[button] then
            SecureHandlerWrapScript(button, "OnClick", header, HOOK)
            SecureHandlerWrapScript(button, "OnDragStart", header, DRAG)
            wrapped[button] = true
        end
    end
end

-- GamepadExtraButtons 0.6.2 (Core.lua, "secure") has one button per paddle and
-- trigger layer, known only by name. It makes them on entering the world and
-- when the player adds a paddle.
local function WrapPaddles()
    if not header or InCombatLockdown() then return end
    local saved = _G.GamepadExtraButtonsDB
    local paddles = type(saved) == "table" and saved.buttons
    if type(paddles) ~= "table" then return end
    for _, paddle in ipairs(paddles) do
        for _, layer in ipairs({ "Base", "LT", "RT", "LTRT" }) do
            local button = _G["GamepadExtraButtonsAction" .. tostring(paddle.id) .. layer]
            if button and not wrapped[button] then
                SecureHandlerWrapScript(button, "OnClick", header, PADDLE)
                wrapped[button] = true
            end
        end
    end
end

-- By spell name, which covers every rank.
local function Names(list)
    local names = {}
    for id, value in pairs(list) do
        local name = C_Spell.GetSpellName(id)
        if name then names[name] = value end
    end
    return names
end

-- "party", "both" (heals or harms) or nil for a spell the wheel leaves alone.
local function Classify(id, name, named, pets)
    if PET_ONLY[id] or pets[name] then return end
    local flavor = NAMED[id] or named[name]
    if not flavor then
        if not C_Spell.IsSpellHelpful(id) or not C_Spell.SpellHasRange(id) then return end
        -- No answer for the player: a totem, or no spell for another player.
        local answer = C_Spell.IsSpellInRange(id, "player")
        if not issecretvalue(answer) and answer == nil then return end
    end
    if flavor == "both" or C_Spell.IsSpellHarmful(id) then return "both" end
    return "party"
end

-- The members a spell of this flavor can target, as DeckCentered's "cast"
-- takes it; nil for living members the game lets the player help.
local function Reach(id, name, flavor, summon, raising)
    if id == ANYONE or name == summon then return "any" end
    if raising[name] then return "dead" end
    if flavor == "both" then return "harm" end
end

local function RefreshSpells()
    if InCombatLockdown() then return end
    local named, pets = Names(NAMED), Names(PET_ONLY)
    local summon, raising = C_Spell.GetSpellName(ANYONE), {}
    for _, id in ipairs(RESURRECT) do
        local name = C_Spell.GetSpellName(id)
        if name then raising[name] = true end
    end
    local found, reach = {}, {}
    local bank = Enum.SpellBookSpellBank.Player
    for line = 1, C_SpellBook.GetNumSpellBookSkillLines() or 0 do
        local skill = C_SpellBook.GetSpellBookSkillLineInfo(line)
        if skill then
            for slot = skill.itemIndexOffset + 1, skill.itemIndexOffset + skill.numSpellBookItems do
                local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
                if item and item.itemType == Enum.SpellBookItemType.Spell
                    and not item.isPassive and not item.isOffSpec then
                    -- A bar may hold either ID of an overridden spell.
                    local id = item.spellID or item.actionID
                    local flavor = Classify(id, item.name, named, pets)
                    local targets = flavor and Reach(id, item.name, flavor, summon, raising)
                    found[id], reach[id] = flavor, targets
                    if item.actionID then found[item.actionID], reach[item.actionID] = flavor, targets end
                end
            end
        end
    end
    for id in pairs(listed) do
        if not found[id] then header:SetAttribute("spell" .. id, nil) end
    end
    for id, flavor in pairs(found) do
        header:SetAttribute("spell" .. id, flavor)
    end
    for id in pairs(reaches) do
        if not reach[id] then header:SetAttribute("reach" .. id, nil) end
    end
    for id, targets in pairs(reach) do
        header:SetAttribute("reach" .. id, targets)
    end
    listed, reaches = found, reach
end

local function ApplySwitch()
    if InCombatLockdown() then return end
    header:SetAttribute("enabled", DeckPartyDB.enabled)
    if not DeckPartyDB.enabled then SecureHandlerExecute(header, SHUT) end
end

-- Everything that waits for the end of a fight. Safe to repeat.
local function Setup()
    if InCombatLockdown() then return end
    -- A wheel registered in combat gets its launcher when the fight ends.
    local launcher = _G["DeckCenteredWheel_" .. ID]
    if launcher and not linked then
        SecureHandlerSetFrameRef(header, "wheel", launcher)
        linked = true
    end
    ApplySwitch()
    Wrap()
    RefreshSpells()
end

local function Start()
    DeckPartyDB = type(DeckPartyDB) == "table" and DeckPartyDB or {}
    DeckPartyDB.enabled = DeckPartyDB.enabled ~= false
    -- An older DeckCentered refuses a party wheel: stay inactive.
    if not (DeckCentered.RegisterWheel and DeckCentered:RegisterWheel({
        version = 1, id = ID, title = text.title, layout = "party",
    })) then return end

    header = CreateFrame("Frame", "DeckPartyHeader", UIParent, "SecureHandlerBaseTemplate")
    local events = CreateFrame("Frame")
    for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
        "SPELLS_CHANGED", "ACTIONBAR_SLOT_CHANGED" }) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function(_, event)
        if event == "SPELLS_CHANGED" then
            RefreshSpells()
        elseif event == "ACTIONBAR_SLOT_CHANGED" then
            WrapPaddles() -- a spell dropped on a new paddle
        else
            Setup()
            -- GamepadExtraButtons may answer the same event after this.
            C_Timer.After(0, WrapPaddles)
        end
    end)
    Setup()

    DeckCentered:RegisterSettings({
        version = 1,
        id = ID,
        name = "Party",
        settings = { {
            id = "enabled",
            type = "toggle",
            category = "extensions",
            label = text.toggle,
            tooltip = text.toggleHelp,
            default = true,
            get = function() return DeckPartyDB.enabled end,
            set = function(value)
                DeckPartyDB.enabled = value
                ApplySwitch()
            end,
        } },
    })
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, name)
    if name ~= ADDON_NAME then return end
    loader:UnregisterEvent("ADDON_LOADED")
    Start()
end)
