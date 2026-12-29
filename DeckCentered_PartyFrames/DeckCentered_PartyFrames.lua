-- Classic party frames for the Gamepad UI, which forces Blizzard's compact ones.
local ADDON_NAME, ns = ...
local ID = "DeckPartyFrames"
local ART = "UI-HUD-UnitFrame-Party-PortraitOn"

local de = GetLocale() == "deDE"
local text = {
    enabled = de and "Klassische Gruppenfenster" or "Classic party frames",
    vertical = de and "Gruppenfenster untereinander" or "Party frames in a column",
    auras = de and "Stärkungs- und Schwächungszauber der Gruppe" or "Party frame buffs and debuffs",
    row = de and "Gruppenreihe" or "Party row",
    column = de and "Gruppenspalte" or "Party column",
    dead = de and "Tot" or "Dead",
    offline = "Offline",
}

-- From the bottom center for the row and the bottom left for the column.
local DEFAULTS = { row = { x = 0, y = 220 }, column = { x = 24, y = 220 } }
-- PartyMemberFrame's size, and the space between two of them.
local WIDTH, HEIGHT, GAP = 120, 53, 4

local db, container
local buttons = {}
local indexes = {}    -- "party1" -> 1
local scheduled, shown

local function Offset(layout)
    local saved = db[layout]
    saved = type(saved) == "table" and saved or {}
    local default = assert(DEFAULTS[layout])
    local function Finite(value)
        return type(value) == "number" and value > -math.huge and value < math.huge
    end
    return Finite(saved.x) and saved.x or default.x, Finite(saved.y) and saved.y or default.y
end

-- A secret or missing answer counts as no.
local function Is(value)
    return not issecretvalue(value) and value and true or false
end

local function UpdateTarget(button)
    local same = UnitIsUnit(button.unit, "target")
    local mark = button.target
    if issecretvalue(same) then
        mark:Show()
        mark:SetAlphaFromBoolean(same, 1, 0)
    else
        mark:SetAlpha(1)
        mark:SetShown(same and true or false)
    end
end

-- Health, power and names may be secret: they only pass into widgets.
local function Refresh(button)
    local unit = button.unit
    if not UnitExists(unit) then return end
    SetPortraitTexture(button.portrait, unit)
    local name = UnitName(unit)
    button.name:SetText(name)

    local dead = Is(UnitIsDeadOrGhost(unit))
    local online = UnitIsConnected(unit)
    local offline = not issecretvalue(online) and not online
    button.health:SetMinMaxValues(0, UnitHealthMax(unit))
    if dead or offline then
        button.health:SetValue(0)
    else
        button.health:SetValue(UnitHealth(unit))
    end

    local power, token = UnitPowerType(unit)
    local info = token and not issecretvalue(token) and PowerBarColor and PowerBarColor[token]
    local art = ART .. "-Bar-" .. (info and info.atlasElementName or "Mana")
    if button.powerArt ~= art then
        button.powerArt = art
        button.power:SetStatusBarTexture(art)
        local fill = button.power:GetStatusBarTexture()
        -- A texture takes a mask once; the client may keep or replace it.
        if button.masked ~= fill then
            button.masked = fill
            fill:AddMaskTexture(button.powerMask)
        end
    end
    button.power:SetMinMaxValues(0, UnitPowerMax(unit, power))
    if dead or offline then
        button.power:SetValue(0)
    else
        button.power:SetValue(UnitPower(unit, power))
    end

    button.portrait:SetDesaturated(dead or offline)
    button.status:SetText(offline and text.offline or dead and text.dead or "")
    UpdateTarget(button)
end

local function Bar(button, width, height, x, y)
    local bar = CreateFrame("StatusBar", nil, button)
    bar:SetSize(width, height)
    bar:SetPoint("TOPLEFT", button, "TOPLEFT", x, y)
    bar:EnableMouse(false)
    return bar
end

local function Mask(owner, atlas, relative, x, y)
    local mask = owner:CreateMaskTexture()
    mask:SetAtlas(atlas, true)
    mask:SetPoint("TOPLEFT", relative, "TOPLEFT", x, y)
    return mask
end

-- Sizes and offsets from Forever's PartyFrameTemplates.xml and
-- Camelot/PartyMemberFrame.lua.
local function CreateButton(index)
    local unit = "party" .. index
    local button = CreateFrame("Button", "DeckPartyFrame" .. index, container, "SecureUnitButtonTemplate")
    button.unit = unit
    button:SetSize(WIDTH, HEIGHT)
    button:SetAttribute("unit", unit)
    button:SetAttribute("*type1", "target")
    button:SetAttribute("*type2", "togglemenu")
    button:RegisterForClicks("AnyUp")

    button.portrait = button:CreateTexture(nil, "BACKGROUND")
    button.portrait:SetSize(37, 37)
    button.portrait:SetPoint("TOPLEFT", button, "TOPLEFT", 7, -6)

    local art = button:CreateTexture(nil, "ARTWORK")
    art:SetAtlas(ART, true)
    art:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -2)

    button.name = button:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    button.name:SetSize(55, 12)
    button.name:SetJustifyH("LEFT")
    button.name:SetPoint("TOPLEFT", button, "TOPLEFT", 48, -7)

    button.health = Bar(button, 70, 10, 47, -20)
    button.health:SetStatusBarTexture(ART .. "-Bar-Health")
    button.health:GetStatusBarTexture():AddMaskTexture(
        Mask(button.health, ART .. "-Bar-Health-Mask", button.health, -30, 3))
    button.power = Bar(button, 74, 7, 44, -31)
    button.powerMask = Mask(button.power, ART .. "-Bar-Mana-Mask", button, 16, -26)

    local over = CreateFrame("Frame", nil, button)
    over:SetAllPoints(button)
    over:SetFrameLevel(button.health:GetFrameLevel() + 2)
    over:EnableMouse(false)
    button.target = over:CreateTexture(nil, "ARTWORK")
    button.target:SetAtlas(ART .. "-Status", true)
    button.target:SetPoint("TOPLEFT", button, "TOPLEFT", -1, -1)
    button.target:SetVertexColor(1, 0.82, 0)
    button.target:Hide()
    button.status = over:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    button.status:SetPoint("CENTER", button.health, "CENTER", 0, 0)

    ns.Auras.Attach(button, unit)

    button:SetScript("OnShow", Refresh)
    RegisterUnitWatch(button)
    return button
end

-- Existing members take the first places in party order, the others follow, so
-- someone joining during a fight appears past the end. The group is fitted to
-- the screen; the saved offsets stay as they are. Returns the line: its first
-- place, the step to the next and which place each unit has.
local function Layout()
    local order, absent = {}, {}
    for index = 1, 4 do
        local list = UnitExists("party" .. index) and order or absent
        list[#list + 1] = index
    end
    local count = math.max(#order, 1)
    for _, index in ipairs(absent) do order[#order + 1] = index end

    local screenWidth, screenHeight = UIParent:GetSize()
    local vertical = db.vertical
    local ox, oy = Offset(vertical and "column" or "row")
    local width = vertical and WIDTH or count * (WIDTH + GAP) - GAP
    local height = vertical and count * (HEIGHT + GAP) - GAP or HEIGHT
    local left = vertical and ox or (screenWidth - width) / 2 + ox
    left = math.max(0, math.min(left, screenWidth - width))
    local bottom = math.max(0, math.min(oy, screenHeight - height))

    local line = { x = left, y = bottom, width = WIDTH, height = HEIGHT, places = {},
        dx = vertical and 0 or WIDTH + GAP, dy = vertical and HEIGHT + GAP or 0 }
    for place, index in ipairs(order) do
        line.places["party" .. index] = place
        local button = buttons[index]
        button:ClearAllPoints()
        button:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT",
            left + (place - 1) * line.dx, bottom + (place - 1) * line.dy)
        ns.Auras.Place(button, vertical)
    end
    return line
end

local function Wanted()
    return db.enabled
        and InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
        and not (EditModeManagerFrame and EditModeManagerFrame:IsEditModeActive())
        and not IsInRaid()
end

local Schedule

-- The one place that turns the feature on and off. Everything here may be
-- restricted in combat or must not change under open party targeting, so it
-- waits and then applies the latest state.
local function Update()
    -- PLAYER_REGEN_ENABLED or the end of targeting runs it again.
    if InCombatLockdown() or ns.Targeting.Busy(Schedule) then return end
    local mode = Wanted() and ns.Targeting.Check(db.vertical)
    if mode then
        ns.Targeting.Apply(mode, Layout())
        if not shown then
            shown = true
            RegisterStateDriver(container, "visibility", "[group:raid] hide; show")
            container:Show()
        end
        for _, button in ipairs(buttons) do Refresh(button) end
    else
        ns.Targeting.Restore()
        if shown then
            shown = false
            UnregisterStateDriver(container, "visibility")
            container:Hide()
        end
    end
end

-- After Blizzard's own handlers for the same change have run.
function Schedule()
    if scheduled then return end
    scheduled = true
    C_Timer.After(0, function()
        scheduled = false
        Update()
    end)
end

local UNIT_EVENTS = { "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER",
    "UNIT_DISPLAYPOWER", "UNIT_PORTRAIT_UPDATE", "UNIT_NAME_UPDATE", "UNIT_CONNECTION",
    "PARTY_MEMBER_ENABLE" }
local STATE_EVENTS = { "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE",
    "INPUT_DEVICE_INTERFACE_TRANSITION", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "UNIT_PET",
    "CVAR_UPDATE" }

local function OnEvent(_, event, unit)
    -- A unit token may now be someone else.
    if event == "GROUP_ROSTER_UPDATE" or event == "PARTY_MEMBER_ENABLE" then ns.Auras.Update() end
    if event == "PLAYER_TARGET_CHANGED" then
        for _, button in ipairs(buttons) do
            if UnitExists(button.unit) then UpdateTarget(button) end
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        Update()
    elseif event == "CVAR_UPDATE" then
        if unit == "GamepadRaidTargetingHoverMode" then Schedule() end
    elseif event ~= "UNIT_PET" and (event:find("^UNIT_") or event == "PARTY_MEMBER_ENABLE") then
        local index = unit and not issecretvalue(unit) and indexes[unit]
        if index then Refresh(buttons[index]) end
    else
        if event == "GROUP_ROSTER_UPDATE" then
            for _, button in ipairs(buttons) do Refresh(button) end
        end
        Schedule()
    end
end

local function Register()
    local function Toggle(id, label, key)
        return { id = id, type = "toggle", category = "extensions", label = label,
            get = function() return db[key] end,
            set = function(value)
                db[key] = value
                Update()
            end }
    end
    local settings = { Toggle("enabled", text.enabled, "enabled"), Toggle("vertical", text.vertical, "vertical"),
        -- Applies at once: nothing here waits for combat or targeting.
        { id = "auras", type = "toggle", category = "extensions", label = text.auras,
            get = function() return db.auras end,
            set = function(value)
                db.auras = value
                ns.Auras.SetShown(value)
            end } }
    -- An older DeckCentered rejects a whole registration with offsets in it.
    if DeckCentered.supportsOffset then
        for _, layout in ipairs({ "row", "column" }) do
            settings[#settings + 1] = { id = layout, type = "offset", category = "extensions",
                label = text[layout], defaults = DEFAULTS[layout],
                get = function() return db[layout] end,
                set = function(value)
                    db[layout] = value and { x = value.x, y = value.y }
                    Update()
                end }
        end
    end
    DeckCentered:RegisterSettings({
        version = 1, id = ID, name = "DeckCentered: Party Frames", settings = settings,
    })
end

local function Start()
    DeckPartyFramesDB = type(DeckPartyFramesDB) == "table" and DeckPartyFramesDB or {}
    db = DeckPartyFramesDB
    db.enabled = db.enabled ~= false
    db.vertical = db.vertical == true
    db.auras = db.auras ~= false

    container = CreateFrame("Frame", "DeckPartyFramesContainer", UIParent, "SecureHandlerStateTemplate")
    container:SetAllPoints(UIParent)
    container:Hide()
    for index = 1, 4 do
        indexes["party" .. index] = index
        buttons[index] = CreateButton(index)
    end
    ns.Auras.SetShown(db.auras)

    local events = CreateFrame("Frame")
    for _, list in ipairs({ UNIT_EVENTS, STATE_EVENTS }) do
        for _, event in ipairs(list) do events:RegisterEvent(event) end
    end
    events:RegisterEvent("PLAYER_TARGET_CHANGED")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:SetScript("OnEvent", OnEvent)
    EventRegistry:RegisterCallback("EditMode.Enter", Schedule, events)
    EventRegistry:RegisterCallback("EditMode.Exit", Schedule, events)

    Register()
    Update()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, name)
    if name ~= ADDON_NAME then return end
    loader:UnregisterEvent("ADDON_LOADED")
    Start()
end)
