-- Classic party frames for the Gamepad UI, which forces Blizzard's compact ones.
local ADDON_NAME, ns = ...
local ID = "DeckPartyFrames"
local ART = "UI-HUD-UnitFrame-Party-PortraitOn"
local CLASS_CVAR = "ReplaceOtherPlayerPortraits"

local de = GetLocale() == "deDE"
local text = {
    enabled = de and "Klassische Gruppenfenster" or "Classic party frames",
    vertical = de and "Gruppenfenster untereinander" or "Party frames in a column",
    auras = de and "Stärkungs- und Schwächungszauber der Gruppe" or "Party frame buffs and debuffs",
    heals = de and "Eingehende Heilung und Absorption an Gruppenfenstern"
        or "Party frame incoming heals and absorbs",
    range = de and "Gruppenfenster außer Reichweite abdunkeln" or "Party frame range fading",
    marks = de and "Statussymbole an Gruppenfenstern" or "Party frame status marks",
    layout = de and "Anordnung der Gruppenfenster" or "Party frame layout",
    asRow = de and "Reihe" or "Row",
    asColumn = de and "Spalte" or "Column",
    enabledHelp = de and "Klassische Fenster mit Porträt für deine Gruppe, solange die Controller-Oberfläche "
        .. "aktiv ist, anstelle von Blizzards Kompaktfenstern."
        or "Classic portrait frames for your party while the Gamepad UI is on, in place of Blizzard's "
        .. "compact ones.",
    verticalHelp = de and "Stellt die Fenster als Spalte unten links auf statt als Reihe unten in der Mitte."
        or "Stacks the frames in a column at the bottom left instead of a row at the bottom center.",
    layoutHelp = de and "Eine Reihe unten in der Mitte oder eine Spalte unten links."
        or "A row at the bottom center or a column at the bottom left.",
    aurasHelp = de and "Zeigt Symbole für Stärkungs- und Schwächungszauber an jedem Gruppenfenster."
        or "Shows buff and debuff icons at each party frame.",
    healsHelp = de and "Zeigt eingehende Heilung und Absorptionsschilde an den Lebensbalken der Gruppenfenster."
        or "Shows incoming heals and absorb shields on the party frames' health bars.",
    rangeHelp = de and "Dunkelt Fenster von Mitgliedern außer Reichweite oder in einer anderen Phase ab."
        or "Fades the frames of members out of range or in another phase.",
    marksHelp = de and "Zeigt Bereitschaftscheck, Wiederbelebung, Beschwörung, Aggro, Anführer und Rolle "
        .. "an den Gruppenfenstern."
        or "Shows ready checks, resurrections, summons, aggro, the leader and roles on the party frames.",
    rowHelp = de and "Verschiebt die Reihe von ihrem Platz unten in der Mitte."
        or "Moves the row from its place at the bottom center.",
    columnHelp = de and "Verschiebt die Spalte von ihrem Platz unten links."
        or "Moves the column from its place at the bottom left.",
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

-- The class icon in place of a portrait, when the game's option for other
-- players asks for it, as Blizzard's UnitFramePortrait_Update chooses it.
local function ClassAtlas(unit)
    if not (GetClassAtlas and UnitClass and UnitIsHumanPlayer and GetCVarBool(CLASS_CVAR)
        and Is(UnitIsHumanPlayer(unit))) then return end
    local _, class = UnitClass(unit)
    if not issecretvalue(class) and class then return GetClassAtlas(class) end
end

local function Portrait(button)
    local atlas = ClassAtlas(button.unit)
    if atlas then
        button.portrait:SetAtlas(atlas)
    else
        SetPortraitTexture(button.portrait, button.unit)
    end
end

-- Health, power and names may be secret: they only pass into widgets.
local function Refresh(button)
    local unit = button.unit
    if not UnitExists(unit) then return end
    Portrait(button)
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
    ns.Heals.Refresh(button, dead, offline)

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
    -- The game's words, where it has them.
    button.status:SetText(offline and (PLAYER_OFFLINE or text.offline) or dead and (DEAD or text.dead) or "")
    UpdateTarget(button)
    ns.Status.Refresh(button)
    ns.Roles.Refresh(button)
end

local function RefreshAll()
    for _, button in ipairs(buttons) do Refresh(button) end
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

-- The game's unit tooltip, as on Blizzard's party frames, without their buff
-- list. Addon code shows it, and an error there would reach the player, so a
-- member the game restricts gets none.
local function Restricted(unit)
    if issecretvalue((UnitName(unit))) then return true end
    local query = C_Secrets and C_Secrets.ShouldUnitIdentityBeSecret
    return query ~= nil and query(unit)
end

local function Tooltip(button)
    local shown = not Restricted(button.unit) and pcall(UnitFrame_OnEnter, button)
    if not shown and GameTooltip:IsOwned(button) then GameTooltip:Hide() end
    -- The game's function names itself for the refresh, which would then run
    -- without this guard.
    if button.UpdateTooltip then button.UpdateTooltip = Tooltip end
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
    if GameTooltip and UnitFrame_OnEnter and UnitFrame_OnLeave then
        button:SetScript("OnEnter", Tooltip)
        button:SetScript("OnLeave", UnitFrame_OnLeave)
    end

    button.portrait = button:CreateTexture(nil, "BACKGROUND")
    button.portrait:SetSize(37, 37)
    button.portrait:SetPoint("TOPLEFT", button, "TOPLEFT", 7, -6)
    -- Round, also for a class icon.
    local round = button:CreateMaskTexture()
    round:SetAtlas("CircleMask")
    round:SetAllPoints(button.portrait)
    button.portrait:AddMaskTexture(round)

    local art = button:CreateTexture(nil, "ARTWORK")
    art:SetAtlas(ART, true)
    art:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -2)

    button.name = button:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    button.name:SetSize(55, 12)
    button.name:SetJustifyH("LEFT")
    button.name:SetPoint("TOPLEFT", button, "TOPLEFT", 48, -7)

    button.health = Bar(button, 70, 10, 47, -20)
    button.health:SetStatusBarTexture(ART .. "-Bar-Health")
    button.healthMask = Mask(button.health, ART .. "-Bar-Health-Mask", button.health, -30, 3)
    button.health:GetStatusBarTexture():AddMaskTexture(button.healthMask)
    ns.Heals.Attach(button)
    button.power = Bar(button, 74, 7, 44, -31)
    button.powerMask = Mask(button.power, ART .. "-Bar-Mana-Mask", button, 16, -26)

    local over = CreateFrame("Frame", nil, button)
    over:SetAllPoints(button)
    over:SetFrameLevel(button.health:GetFrameLevel() + 5)
    over:EnableMouse(false)
    button.target = over:CreateTexture(nil, "ARTWORK")
    button.target:SetAtlas(ART .. "-Status", true)
    button.target:SetPoint("TOPLEFT", button, "TOPLEFT", -1, -1)
    button.target:SetVertexColor(1, 0.82, 0)
    button.target:Hide()
    button.status = over:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    button.status:SetPoint("CENTER", button.health, "CENTER", 0, 0)

    ns.Auras.Attach(button, unit)
    ns.Status.Attach(button, unit, over:GetFrameLevel() + 1)
    ns.Roles.Attach(button, over:GetFrameLevel() + 1)

    button:SetScript("OnShow", Refresh)
    RegisterUnitWatch(button)
    return button
end

-- Existing members take the first places in party order, the others follow, so
-- someone joining during a fight appears past the end. The group is fitted to
-- the screen, the row with room for the icons above and below it; the saved
-- offsets stay as they are. Returns the line: its first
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
    local room = vertical and 0 or ns.Auras.ROOM
    local bottom = math.max(room, math.min(oy, screenHeight - height - room))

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
        RefreshAll()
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
-- What changes a portrait or an icon on any frame.
local ALL_EVENTS = { "PORTRAITS_UPDATED", "PARTY_LEADER_CHANGED", "PLAYER_ROLES_ASSIGNED" }
local all = {}
for _, event in ipairs(ALL_EVENTS) do all[event] = true end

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
        -- A portrait is not protected, so it changes at once, also in combat.
        if unit == CLASS_CVAR then RefreshAll() end
        if unit == "GamepadRaidTargetingHoverMode" then Schedule() end
    elseif all[event] then
        RefreshAll()
    elseif event ~= "UNIT_PET" and (event:find("^UNIT_") or event == "PARTY_MEMBER_ENABLE") then
        local index = unit and not issecretvalue(unit) and indexes[unit]
        if index then Refresh(buttons[index]) end
    else
        if event == "GROUP_ROSTER_UPDATE" then RefreshAll() end
        Schedule()
    end
end

local function Register()
    -- An older DeckCentered ignores the new fields of a switch.
    local function Toggle(id, label, help, default, set)
        return { id = id, type = "toggle", category = "extensions", label = label, tooltip = help,
            default = default, get = function() return db[id] end, set = set }
    end
    local function Save(key, value)
        db[key] = value
        Update()
    end
    local settings = { Toggle("enabled", text.enabled, text.enabledHelp, true,
        function(value) Save("enabled", value) end) }

    local controls = DeckCentered.supportsControls
    if controls then
        -- The saved value stays the former switch's boolean.
        settings[#settings + 1] = { id = "layout", type = "dropdown", category = "extensions",
            label = text.layout, tooltip = text.layoutHelp, default = "row", parent = "enabled",
            options = { { value = "row", label = text.asRow }, { value = "column", label = text.asColumn } },
            get = function() return db.vertical and "column" or "row" end,
            set = function(value) Save("vertical", value == "column") end }
    else
        settings[#settings + 1] = Toggle("vertical", text.vertical, text.verticalHelp, false,
            function(value) Save("vertical", value) end)
    end

    -- Applies at once: nothing here waits for combat or targeting.
    local auras = Toggle("auras", text.auras, text.aurasHelp, true, function(value)
        db.auras = value
        ns.Auras.SetShown(value)
    end)
    auras.parent = "enabled"
    settings[#settings + 1] = auras
    local heals = Toggle("heals", text.heals, text.healsHelp, true, function(value)
        db.heals = value
        ns.Heals.SetShown(value)
    end)
    heals.parent = "enabled"
    settings[#settings + 1] = heals
    local range = Toggle("range", text.range, text.rangeHelp, true, function(value)
        db.range = value
        ns.Status.SetRange(value)
    end)
    range.parent = "enabled"
    settings[#settings + 1] = range
    local marks = Toggle("marks", text.marks, text.marksHelp, true, function(value)
        db.marks = value
        ns.Status.SetMarks(value)
        ns.Roles.SetShown(value)
    end)
    marks.parent = "enabled"
    settings[#settings + 1] = marks

    -- An older DeckCentered rejects a whole registration with offsets in it.
    if DeckCentered.supportsOffset then
        for _, layout in ipairs({ "row", "column" }) do
            settings[#settings + 1] = { id = layout, type = "offset", category = "extensions",
                label = text[layout], tooltip = text[layout .. "Help"], defaults = DEFAULTS[layout],
                parent = controls and "layout" or nil, parentValue = controls and layout or nil,
                get = function() return db[layout] end,
                set = function(value)
                    db[layout] = value and { x = value.x, y = value.y }
                    Update()
                end }
        end
    end
    DeckCentered:RegisterSettings({
        version = 1, id = ID, name = "Party Frames", settings = settings,
    })
end

local function Start()
    DeckPartyFramesDB = type(DeckPartyFramesDB) == "table" and DeckPartyFramesDB or {}
    db = DeckPartyFramesDB
    db.enabled = db.enabled ~= false
    db.vertical = db.vertical == true
    db.auras = db.auras ~= false
    db.heals = db.heals ~= false
    db.range = db.range ~= false
    db.marks = db.marks ~= false

    container = CreateFrame("Frame", "DeckPartyFramesContainer", UIParent, "SecureHandlerStateTemplate")
    container:SetAllPoints(UIParent)
    container:Hide()
    for index = 1, 4 do
        indexes["party" .. index] = index
        buttons[index] = CreateButton(index)
    end
    ns.Auras.SetShown(db.auras)
    ns.Heals.SetShown(db.heals)
    ns.Status.SetRange(db.range)
    ns.Status.SetMarks(db.marks)
    ns.Roles.SetShown(db.marks)

    local events = CreateFrame("Frame")
    for _, list in ipairs({ UNIT_EVENTS, STATE_EVENTS, ALL_EVENTS }) do
        for _, event in ipairs(list) do events:RegisterEvent(event) end
    end
    events:RegisterEvent("PLAYER_TARGET_CHANGED")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    for _, event in ipairs(ns.Heals.events or {}) do events:RegisterEvent(event) end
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
