-- A small client for DeckCentered_PartyFrames: frames and regions that keep
-- what was set on them, units, events and a combat lockdown that stops addon
-- code from changing protected frames. Simulation only.
local M = {
    combat = false, secure = false, gamepad = true, raid = false, editMode = false,
    units = {}, frames = {}, timers = {}, drivers = {}, watched = {}, cvars = {},
    errors = {}, registrations = {},
}

-- A secret value: addon code may only hand it on.
local hidden = setmetatable({}, { __mode = "k" })
function M.Secret(value)
    local secret = newproxy(true)
    local meta = getmetatable(secret)
    for _, name in ipairs({ "__add", "__sub", "__mul", "__div", "__lt", "__le", "__concat", "__len",
        "__index", "__newindex", "__call", "__tostring" }) do
        meta[name] = function() error("secret value used: " .. name) end
    end
    hidden[secret] = { value = value }
    return secret
end
function M.Reveal(value)
    if hidden[value] then return hidden[value].value end
    return value
end
function issecretvalue(value) return hidden[value] ~= nil end

local Region = {}
Region.__index = Region

local function Guard(region, what)
    if M.combat and not M.secure and region.protected then
        error("ADDON_ACTION_BLOCKED: " .. what, 3)
    end
end

function M.New(kind, parent, protected)
    local region = setmetatable({
        kind = kind, parent = parent, protected = protected, shown = true, alpha = 1,
        width = 0, height = 0, points = {}, attributes = {}, events = {}, scripts = {},
        click = true, motion = true, ignoreParentAlpha = false, level = 1,
    }, Region)
    return region
end

function Region:SetSize(w, h) Guard(self, "SetSize") self.width, self.height = w, h end
function Region:GetSize() return self.width, self.height end
function Region:SetPoint(...)
    Guard(self, "SetPoint")
    self.points[#self.points + 1] = { ... }
end
function Region:ClearAllPoints() Guard(self, "ClearAllPoints") self.points = {} end
function Region:SetAllPoints(other) Guard(self, "SetAllPoints") self.points = { { "ALL", other } } end
function Region:Show()
    Guard(self, "Show")
    local was = self.shown
    self.shown = true
    if not was and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function Region:Hide() Guard(self, "Hide") self.shown = false end
function Region:SetShown(value) if value then self:Show() else self:Hide() end end
function Region:IsShown() return self.shown end
function Region:IsVisible()
    local region = self
    while region do
        if not region.shown then return false end
        region = region.parent
    end
    return true
end
-- Takes a secret, which then stays secret to whoever reads it.
function Region:SetAlpha(value)
    assert(type(M.Reveal(value)) == "number", "alpha")
    self.alpha = value
end
function Region:GetAlpha() return self.alpha end
function Region:SetAlphaFromBoolean(value, yes, no)
    assert(type(M.Reveal(value)) == "boolean", "alpha from boolean")
    self.alpha = M.Reveal(value) and yes or no
end
function Region:SetIgnoreParentAlpha(value) self.ignoreParentAlpha = value end
function Region:IsIgnoringParentAlpha() return self.ignoreParentAlpha end
function Region:EnableMouse(value) Guard(self, "EnableMouse") self.click, self.motion = value, value end
function Region:IsMouseClickEnabled() return self.click end
function Region:IsMouseMotionEnabled() return self.motion end
function Region:SetMouseClickEnabled(value) Guard(self, "SetMouseClickEnabled") self.click = value end
function Region:SetMouseMotionEnabled(value) Guard(self, "SetMouseMotionEnabled") self.motion = value end
function Region:SetAttribute(name, value) Guard(self, "SetAttribute") self.attributes[name] = value end
function Region:GetAttribute(name) return self.attributes[name] end
function Region:RegisterForClicks(...) self.clicks = { ... } end
-- As in the game, an unknown event name is an error. Only the module's.
local EVENTS = {}
for name in ([[ADDON_LOADED PLAYER_LOGIN PLAYER_ENTERING_WORLD PLAYER_TARGET_CHANGED PLAYER_REGEN_ENABLED
    GROUP_ROSTER_UPDATE INPUT_DEVICE_INTERFACE_TRANSITION UI_SCALE_CHANGED DISPLAY_SIZE_CHANGED CVAR_UPDATE
    UNIT_PET UNIT_AURA UNIT_HEALTH UNIT_MAXHEALTH UNIT_POWER_UPDATE UNIT_MAXPOWER UNIT_DISPLAYPOWER UNIT_PORTRAIT_UPDATE
    UNIT_NAME_UPDATE UNIT_CONNECTION PARTY_MEMBER_ENABLE UNIT_HEAL_PREDICTION UNIT_HEAL_ABSORB_AMOUNT_CHANGED UNIT_ABSORB_AMOUNT_CHANGED UNIT_IN_RANGE_UPDATE
    UNIT_PHASE READY_CHECK READY_CHECK_CONFIRM READY_CHECK_FINISHED INCOMING_RESURRECT_CHANGED
    INCOMING_SUMMON_CHANGED UNIT_THREAT_SITUATION_UPDATE
    PORTRAITS_UPDATED PARTY_LEADER_CHANGED PLAYER_ROLES_ASSIGNED]]):gmatch("%S+") do
    EVENTS[name] = true
end
function Region:RegisterEvent(event)
    assert(EVENTS[event], "unknown event: " .. tostring(event))
    self.events[event] = true
end
-- The client filters by unit, also for events with a secret payload.
function Region:RegisterUnitEvent(event, unit)
    assert(EVENTS[event] and event:find("^UNIT_"), "not a unit event: " .. tostring(event))
    assert(type(unit) == "string" and not issecretvalue(unit), "unit")
    self.events[event] = unit
    return true
end
function Region:UnregisterEvent(event) self.events[event] = nil end
function Region:SetScript(name, fn) self.scripts[name] = fn end
function Region:GetScript(name) return self.scripts[name] end
function Region:SetFrameLevel(level) self.level = level end
function Region:GetFrameLevel() return self.level end

local NewAuraObject

local function Child(self, kind)
    local child = rawget(self, "button") and NewAuraObject(kind, self, rawget(self, "button"))
        or M.New(kind, self)
    local children = rawget(self, "children") or {}
    rawset(self, "children", children)
    children[#children + 1] = child
    return child
end
function Region:CreateTexture(_, layer)
    local texture = Child(self, "Texture")
    rawset(texture, "layer", layer)
    return texture
end
function Region:CreateFontString() return Child(self, "FontString") end
function Region:CreateMaskTexture() return Child(self, "MaskTexture") end
-- An atlas and a unit's portrait replace each other.
function Region:SetAtlas(atlas) self.atlas, self.portraitOf = atlas, nil end
function Region:AddMaskTexture(mask)
    assert(self.mask ~= mask, "mask added twice")
    self.mask = mask
end
function Region:SetText(value) self.text = value end
function Region:SetJustifyH() end
function Region:SetVertexColor(...) self.color = { ... } end
function Region:SetDesaturated(value) self.desaturated = value end
-- Wrap modes come with the file (SetTexture, SimpleTextureBaseAPIDocumentation.lua).
-- A new file drops the tiling here, so that tiling has to be set after it.
function Region:SetTexture(file, horizontal, vertical)
    assert((horizontal == nil or horizontal == "REPEAT") and (vertical == nil or vertical == "REPEAT"), "wrap mode")
    self.file, self.wrap = file, { horizontal, vertical }
    self.horizTile, self.vertTile = nil, nil
end
function Region:SetBlendMode(mode) self.blend = mode end
function Region:SetHorizTile(value) self.horizTile = value end
function Region:SetVertTile(value) self.vertTile = value end
function Region:SetStatusBarTexture(atlas)
    self.fill = self.fill or M.New("Texture", self)
    self.fill.atlas = atlas
end
function Region:GetStatusBarTexture() return self.fill end
function Region:SetMinMaxValues(low, high) self.min, self.max = low, high end
function Region:SetValue(value) self.value = value end
function Region:SetStatusBarColor(r, g, b, a)
    assert(type(r) == "number" and type(g) == "number" and type(b) == "number", "color")
    self.barColor = { r, g, b, a }
end

-- The game's aura container (Blizzard_AuraContainer, Forever 71619), only the
-- names the module may use: anything else is a nil method or an error. The
-- engine below selects and draws; addon code never gets aura data.
AuraContainerSortMethod = { Default = 0, BigDefensive = 1, UnitFrameDebuff = 2, ImportantOnly = 3,
    Expiration = 4, ExpirationOnly = 5, Name = 6, NameOnly = 7, AuraInstanceIDOnly = 8 }
AuraContainerSortDirection = { Normal = 0, Reverse = 1 }
AnchorUtil = { FlowDirection = { Left = -1, Right = 1, Up = 1, Down = -1 } }
Enum = Enum or {}
Enum.CustomAuraButtonDispelTypeTextureStyle =
    { Border = 0, BorderWithIcon = 1, Icon = 2, PreserveAsset = 3, CustomAsset = 4 }
C_UnitAuras = setmetatable({}, { __index = function(_, name)
    return function() error("addon code called C_UnitAuras." .. name) end
end })
M.containers = {}

local function Only(table_, allowed, what)
    for key in pairs(table_) do assert(allowed[key], "unknown " .. what .. ": " .. tostring(key)) end
end

-- An aura button and what hangs off it. Once set up, the game denies addon
-- code every access; the engine writes raw fields.
local AuraButton, Cooldown = {}, {}
function NewAuraObject(kind, parent, button, methods)
    local object = M.New(kind, parent)
    rawset(object, "button", button or object)
    local objects = rawget(rawget(object, "button"), "objects") or {}
    rawset(rawget(object, "button"), "objects", objects)
    objects[#objects + 1] = object
    return setmetatable(object, { __index = function(self, key)
        if rawget(self, "locked") then error("access to an aura button denied: " .. tostring(key), 2) end
        return methods and methods[key] or Region[key]
    end })
end

function Cooldown:SetReverse(value) self.reverse = value end
function Cooldown:SetHideCountdownNumbers(value) self.hideNumbers = value end

local function Adopt(button, object, kind)
    assert(object and rawget(object, "kind") == kind, "expected a " .. kind)
    local up = rawget(object, "parent")
    while up and up ~= button do up = rawget(up, "parent") end
    assert(up == button, "not a descendant of the aura button")
end
function AuraButton:SetIcon(texture)
    Adopt(self, texture, "Texture")
    rawset(self, "icon", texture)
end
function AuraButton:SetApplicationCount(fontString, options)
    Adopt(self, fontString, "FontString")
    Only(options or {}, { formatter = true }, "application count option")
    rawset(self, "count", fontString)
end
function AuraButton:SetDurationCooldown(cooldown)
    Adopt(self, cooldown, "Cooldown")
    rawset(self, "cooldown", cooldown)
end
function AuraButton:AddDispelTypeTexture(texture, options)
    Adopt(self, texture, "Texture")
    Only(options or {}, { style = true, showWhenHarmful = true, showWhenHelpful = true,
        showWithoutDispelType = true, showAlways = true }, "dispel type option")
    assert(options.style == Enum.CustomAuraButtonDispelTypeTextureStyle.Border, "style not simulated")
    rawset(self, "border", texture)
end

-- A member the client does not see sends auras without their caster, and then
-- every one passes (the reported bug; the engine's code is not visible). The
-- same is assumed for the flag for any player's cast, the worst case.
local function Unseen(unit) return unit.visible ~= nil and not M.Reveal(unit.visible) end

local FILTERS = {
    HELPFUL = function(aura) return not aura.harmful end,
    HARMFUL = function(aura) return aura.harmful end,
    PLAYER = function(aura, unit)
        if Unseen(unit) then return true end
        return aura.from == "player" or aura.from == "pet"
    end,
    CROWD_CONTROL = function(aura) return aura.cc == true end,
    RAID = function(aura)
        if aura.harmful then return aura.removable end
        return aura.canApply
    end,
}
local GROUP_OPTIONS = { maxFrameCount = true, initializeFrame = true, sortMethod = true, sortDirection = true,
    candidateFilters = true, layout = true }
-- DoesAuraPassCandidateFilters (Blizzard_AuraContainerUtil.lua), only those
-- that need no spell identity. An aura's byPlayer says any player cast it; its
-- duration is 0 for a permanent one.
local CANDIDATE_FILTERS = {
    isFromPlayerOrPlayerPet = function(want, aura, unit)
        local by = aura.byPlayer or aura.from == "player" or aura.from == "pet" or Unseen(unit)
        return (by and true or false) == want
    end,
    maxDuration = function(limit, aura)
        local duration = aura.duration or 0
        return duration > 0 and duration <= limit
    end,
    excludeDispelTypes = function(types, aura) return not types[aura.dispel or false] end,
}
local LAYOUT_OPTIONS = { elementSpacing = true, lineSpacing = true, groupLineSpacing = true,
    forceNewLine = true }

local Container = {}
function Container:SetUnit(unit)
    assert(type(unit) == "string")
    self.unit, self.dirty = unit, true
end
function Container:GetUnit() return self.unit end
function Container:UpdateAllAuras() self.dirty = true end
function Container:SetFlowLayoutAnchorPoint(point)
    assert(type(point) == "string")
    self.flowAnchor = point
end
function Container:SetFlowLayoutGrowthDirection(horizontal, vertical)
    assert(math.abs(horizontal) == 1 and math.abs(vertical) == 1)
    self.growth = { horizontal, vertical }
end
function Container:AddAuraGroup(key, filter, options)
    assert(type(key) == "string" and key ~= "" and not self.keys[key], "group key")
    self.keys[key] = true
    local parts = {}
    for part in filter:gmatch("[^| ]+") do
        -- A leading "!" negates a component.
        local negated, name = part:match("^(!?)(.*)$")
        local test = assert(FILTERS[name], "unknown filter: " .. part)
        parts[#parts + 1] = negated == "" and test or function(...) return not test(...) end
    end
    local candidates = options.candidateFilters or {}
    Only(candidates, CANDIDATE_FILTERS, "candidate filter")
    Only(options, GROUP_OPTIONS, "aura group option")
    local layout = options.layout or {}
    Only(layout, LAYOUT_OPTIONS, "layout option")
    local sort = options.sortMethod or AuraContainerSortMethod.Default
    assert(sort == AuraContainerSortMethod.Default or sort == AuraContainerSortMethod.ExpirationOnly,
        "sort not simulated")
    local direction = options.sortDirection or AuraContainerSortDirection.Normal
    assert(direction == AuraContainerSortDirection.Normal or direction == AuraContainerSortDirection.Reverse,
        "sort direction")
    local group = { filter = filter, parts = parts, sort = sort, direction = direction, candidates = candidates,
        limit = options.maxFrameCount or math.huge,
        -- The game's defaults are 0, not nil, for all of these.
        layout = { elementSpacing = layout.elementSpacing or 0, lineSpacing = layout.lineSpacing or 0,
            groupLineSpacing = layout.groupLineSpacing or 0, forceNewLine = layout.forceNewLine or false },
        key = key, enabled = true, frames = {} }
    self.groups[#self.groups + 1] = group
    -- A batch of ten, set up before access is restricted.
    for index = 1, 10 do
        local button = NewAuraObject("AuraButton", self, nil, AuraButton)
        button.shown = false
        group.frames[index] = button
        if options.initializeFrame then
            local ok, err = pcall(options.initializeFrame, button)
            if not ok then M.errors[#M.errors + 1] = err end
        end
        for _, object in ipairs(rawget(button, "objects")) do rawset(object, "locked", true) end
    end
    self.dirty = true
end

-- A disabled group holds nothing and takes no room; enabled again, the
-- container reads everything anew.
function Container:SetAuraGroupEnabled(key, enabled)
    assert(type(enabled) == "boolean", "enabled")
    for _, group in ipairs(self.groups) do
        if group.key == key then
            if group.enabled ~= enabled then group.enabled, self.dirty = enabled, true end
            return
        end
    end
    error("aura group not found: " .. tostring(key))
end

local function ByExpiration(a, b)
    local x, y = a.expires or math.huge, b.expires or math.huge
    if x ~= y then return x < y end
    return a.id < b.id
end
local function ById(a, b) return a.id < b.id end

local function Secret(value)
    if value == nil or not M.combat then return value end
    return M.Secret(value)
end

local function Draw(button, aura)
    rawset(button, "shown", aura ~= nil)
    rawset(button, "aura", aura and aura.id)
    local icon, count, cooldown, border = rawget(button, "icon"), rawget(button, "count"),
        rawget(button, "cooldown"), rawget(button, "border")
    if icon then rawset(icon, "texture", Secret(aura and aura.icon)) end
    if count then rawset(count, "text", Secret(aura and (aura.count or 1) > 1 and aura.count or "")) end
    if cooldown then rawset(cooldown, "expires", Secret(aura and aura.expires)) end
    if border then
        rawset(border, "shown", aura ~= nil and aura.dispel ~= nil)
        rawset(border, "dispel", Secret(aura and aura.dispel))
    end
end

-- One engine frame: a hidden container does nothing, a shown or dirty one
-- reads its unit's auras, then selects, sorts and lays out as the game does.
local function Render(container)
    if not container:IsVisible() then container.visible = false return end
    if not container.dirty and container.visible then return end
    container.visible, container.dirty = true, false
    local unit = M.units[container.unit]
    local auras = unit and unit.auras or {}
    assert(container.flowAnchor == "BOTTOMLEFT" and container.growth[1] == 1 and container.growth[2] == 1,
        "flow layout not simulated")
    local x, y, lineHeight, width, height, placed = 0, 0, 0, 0, 0, false
    for _, group in ipairs(container.groups) do
        local selected = {}
        for _, aura in ipairs(group.enabled and auras or {}) do
            local matches = true
            for _, part in ipairs(group.parts) do matches = matches and part(aura, unit) and true or false end
            for name, want in pairs(group.candidates) do
                matches = matches and CANDIDATE_FILTERS[name](want, aura, unit)
            end
            if matches then selected[#selected + 1] = aura end
        end
        local compare = group.sort == AuraContainerSortMethod.ExpirationOnly and ByExpiration or ById
        table.sort(selected, group.direction == AuraContainerSortDirection.Reverse
            and function(a, b) return compare(b, a) end or compare)
        local layout = group.layout
        for index, button in ipairs(group.frames) do
            local aura = index <= group.limit and selected[index] or nil
            Draw(button, aura)
            if aura then
                if index == 1 and placed and layout.forceNewLine then
                    x, y, lineHeight = 0, y + lineHeight + layout.groupLineSpacing, 0
                end
                local w, h = rawget(button, "width"), rawget(button, "height")
                rawset(button, "at", { x, y })
                width, height = math.max(width, x + w), math.max(height, y + h)
                x, lineHeight, placed = x + w + layout.elementSpacing, math.max(lineHeight, h), true
            end
        end
    end
    container.width, container.height = math.max(width, 1), math.max(height, 1)
end

-- UNIT_AURA: the unit's containers follow it. The payload is secret in combat.
function M.Auras(unit, auras)
    M.units[unit].auras = auras
    for _, container in ipairs(M.containers) do
        if container.unit == unit then container.dirty = true end
    end
    M.Event("UNIT_AURA", unit, M.combat and M.Secret({}) or {})
end

-- A button's containers, in the order the module made them.
function M.Containers(button)
    local found = {}
    for _, container in ipairs(M.containers) do
        if container.parent == button then found[#found + 1] = container end
    end
    return found
end

-- The heal calculator (UnitHealPredictionCalculatorAPIDocumentation.lua,
-- Forever 71619), only the five methods the module may use. A unit's absorb is
-- its damage absorb shield. A unit's healMine
-- is what the healer unit has on the way, healOthers what everyone else has,
-- healAbsorb what a heal absorb takes from the incoming amount.
-- Only the missing health clamps are simulated; the shield's counts incoming
-- heals first. In combat every result is secret.
Enum.UnitIncomingHealClampMode = { MissingHealth = 0, MaximumHealth = 1 }
Enum.UnitDamageAbsorbClampMode = { MissingHealth = 0, MissingHealthWithoutIncomingHeals = 1, MaximumHealth = 2 }
local calculators = setmetatable({}, { __mode = "k" })
M.Calculator = {}
local Calculator = M.Calculator
Calculator.__index = Calculator
-- SecretArguments = "NotAllowed".
function Calculator:SetIncomingHealClampMode(mode)
    assert(not issecretvalue(mode) and mode == Enum.UnitIncomingHealClampMode.MissingHealth, "clamp mode")
    calculators[self].clamp = mode
end
function Calculator:SetIncomingHealOverflowPercent(percent)
    assert(not issecretvalue(percent) and type(percent) == "number", "overflow percent")
    calculators[self].overflow = percent
end
function Calculator:SetDamageAbsorbClampMode(mode)
    assert(not issecretvalue(mode) and mode == Enum.UnitDamageAbsorbClampMode.MissingHealth, "absorb clamp mode")
    calculators[self].absorbClamp = mode
end
-- amount, clamped.
function Calculator:GetDamageAbsorbs()
    local state = calculators[self]
    assert(state.absorbClamp == Enum.UnitDamageAbsorbClampMode.MissingHealth, "clamp not simulated")
    local amount, clamped = state.result.absorb, state.result.absorbClamped
    if M.combat then return M.Secret(amount), M.Secret(clamped) end
    return amount, clamped
end
-- amount, amountFromHealer, amountFromOthers, clamped.
function Calculator:GetIncomingHeals()
    local result = calculators[self].result
    local values = { result.amount, result.mine, result.amount - result.mine, result.clamped }
    if M.combat then
        for i = 1, 4 do values[i] = M.Secret(values[i]) end
    end
    return values[1], values[2], values[3], values[4]
end
function CreateUnitHealPredictionCalculator()
    local calculator = setmetatable({}, Calculator)
    -- The game's defaults are not the module's: it has to set both.
    calculators[calculator] = { clamp = 1, overflow = 1.05, absorbClamp = 2,
        result = { amount = 0, mine = 0, clamped = false, absorb = 0, absorbClamped = false } }
    return calculator
end
function UnitGetDetailedHealPrediction(unit, healer, calculator)
    assert(type(unit) == "string" and (healer == nil or type(healer) == "string"), "plain unit tokens")
    local state = assert(calculators[calculator], "not a heal prediction calculator")
    assert(state.clamp == Enum.UnitIncomingHealClampMode.MissingHealth, "clamp not simulated")
    local data = M.units[unit] or {}
    local mine, others = data.healMine or 0, data.healOthers or 0
    local all = math.max(0, mine + others - (data.healAbsorb or 0))
    local limit = math.max(0, M.Reveal(data.maxHealth or 0) * state.overflow - M.Reveal(data.health or 0))
    local amount = math.min(all, limit)
    local missing = math.max(0, M.Reveal(data.maxHealth or 0) - M.Reveal(data.health or 0) - amount)
    local shield = data.absorb or 0
    state.result = { amount = amount, mine = healer == "player" and math.min(mine, amount) or 0,
        clamped = all > limit, absorb = math.min(shield, missing), absorbClamped = shield > missing }
end

function CreateColor(r, g, b, a)
    return { GetRGB = function() return r, g, b end, GetRGBA = function() return r, g, b, a or 1 end }
end
-- Made-up values: the game fills these globals from its color data.
HEALTHBAR_MY_HEAL_PREDICTION_COLOR = CreateColor(0, 0.6, 0.5)
HEALTHBAR_OTHER_HEAL_PREDICTION_COLOR = CreateColor(0, 0.4, 0.3)
HEALTHBAR_TOTAL_ABSORB_COLOR = CreateColor(0.9, 0.8, 0.7)

-- Range and phase. Both answers of UnitInRange are always secret
-- (SecretReturns, UnitDocumentation.lua); a unit's fields are inRange,
-- checkedRange and phase, the PhaseReason, which may be given secret.
function UnitInRange(unit)
    local data = M.units[unit] or {}
    return M.Secret(data.inRange ~= false), M.Secret(data.checkedRange ~= false)
end
-- A unit's visible field: true when left out, may be given secret.
function UnitIsVisible(unit)
    local data = M.units[unit]
    if not data then return false end
    if data.visible == nil then return true end
    return data.visible
end
function UnitPhaseReason(unit)
    return (M.units[unit] or {}).phase
end
C_CurveUtil = {
    EvaluateColorValueFromBoolean = function(boolean, yes, no)
        local result = yes
        if not M.Reveal(boolean) then result = no end
        assert(type(M.Reveal(boolean)) == "boolean" and type(M.Reveal(result)) == "number", "curve arguments")
        if issecretvalue(boolean) or issecretvalue(result) then return M.Secret(M.Reveal(result)) end
        return result
    end,
}

-- Status answers, each from a unit's field and each able to be secret:
-- readyCheck, rez, summon (the SummonStatus), hasSummon and threat.
Enum.SummonStatus = { None = 0, Pending = 1, Accepted = 2, Declined = 3 }
local function Data(unit)
    assert(type(unit) == "string", "unit")
    return M.units[unit] or {}
end
function GetReadyCheckStatus(unit) return Data(unit).readyCheck end
function UnitHasIncomingResurrection(unit) return Data(unit).rez or false end
C_IncomingSummon = {
    HasIncomingSummon = function(unit)
        local data = Data(unit)
        if data.hasSummon ~= nil then return data.hasSummon end
        return data.summon ~= nil
    end,
    IncomingSummonStatus = function(unit) return Data(unit).summon or Enum.SummonStatus.None end,
}
-- Only the query with a single unit token.
function UnitThreatSituation(unit, mob)
    assert(mob == nil, "no second unit")
    return Data(unit).threat
end

local FRACTIONS = { BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 },
    TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 } }

-- A container's bottom left corner on screen. It hangs on its button or on a
-- container that already has a group. Only a frame with the aspect such a group
-- adds may be anchored to it (the note in AddAuraGroup of
-- Blizzard_CustomAuraContainer.lua); of those the module makes only containers.
local function Corner(container, button)
    Render(container)
    local point = container.points[1]
    if not point then return end
    assert(#container.points == 1, "container anchor")
    local relative, left, bottom = point[2], nil, nil
    if relative == button then
        local at = button.points[1]
        left, bottom = at[4], at[5]
    else
        assert(relative.groups and relative.groups[1] and container.groups[1], "anchor to a container")
        left, bottom = Corner(relative, button)
    end
    local own, theirs = FRACTIONS[point[1]], FRACTIONS[point[3]]
    return left + theirs[1] * relative.width + point[4] - own[1] * container.width,
        bottom + theirs[2] * relative.height + point[5] - own[2] * container.height
end

--- The shown icons of a party frame, with screen rectangles from the anchors.
function M.Icons(button)
    local icons = {}
    for _, container in ipairs(M.Containers(button)) do
        local left, bottom = Corner(container, button)
        for _, group in ipairs(container:IsVisible() and container.groups or {}) do
            for _, frame in ipairs(group.frames) do
                if rawget(frame, "shown") then
                    local at = rawget(frame, "at")
                    local cooldown, border = rawget(frame, "cooldown"), rawget(frame, "border")
                    local count, icon = rawget(frame, "count"), rawget(frame, "icon")
                    icons[#icons + 1] = {
                        id = rawget(frame, "aura"), filter = group.filter, frame = frame,
                        x = left and left + at[1], y = bottom and bottom + at[2],
                        width = rawget(frame, "width"), height = rawget(frame, "height"),
                        texture = icon and rawget(icon, "texture"), count = count and rawget(count, "text"),
                        expires = cooldown and rawget(cooldown, "expires"),
                        dispel = border and rawget(border, "shown") and rawget(border, "dispel"),
                    }
                end
            end
        end
    end
    return icons
end

function CreateFrame(kind, name, parent, template)
    if parent and rawget(parent, "button") then
        assert(not rawget(parent, "locked"), "access to an aura button denied: CreateFrame")
        local child = NewAuraObject(kind, parent, rawget(parent, "button"), kind == "Cooldown" and Cooldown or nil)
        child.template = template
        -- CooldownFrameTemplate fills its parent.
        if template == "CooldownFrameTemplate" then child.points = { { "ALL", parent } } end
        return child
    end
    local protected = template ~= nil and template:find("^Secure") ~= nil
    local frame = M.New(kind, parent, protected)
    frame.name, frame.template = name, template
    if kind == "AuraContainer" then
        assert(template == "CustomAuraContainerTemplate" and AuraContainerSortMethod, "no such template")
        frame.groups, frame.keys, frame.unit = {}, {}, "none"
        frame.flowAnchor, frame.growth = "TOPLEFT", { 1, -1 }
        setmetatable(frame, { __index = function(_, key) return Container[key] or Region[key] end })
        M.containers[#M.containers + 1] = frame
    end
    M.frames[#M.frames + 1] = frame
    if name then _G[name] = frame end
    -- A protected frame's parent must itself be out of reach in combat.
    if protected and parent and parent ~= UIParent then parent.protected = true end
    return frame
end

UIParent = M.New("Frame")
UIParent.width, UIParent.height = 1280, 800

function M.Event(event, ...)
    for _, frame in ipairs(M.frames) do
        local filter = frame.events[event]
        if filter and frame.scripts.OnEvent and (filter == true or filter == M.Reveal((...))) then
            frame.scripts.OnEvent(frame, event, ...)
        end
    end
    -- GroupTargeting:RefreshTargeting, a frame later.
    if event == "GROUP_ROSTER_UPDATE" and GroupTargeting and GroupTargeting.isTargetingActive then
        M.timers[#M.timers + 1] = function() GroupTargeting:RefreshTargeting() end
    end
    M.Timers()
end
function M.Timers()
    while #M.timers > 0 do table.remove(M.timers, 1)() end
end
-- A zero delay runs a frame later; anything longer waits for M.Elapse.
local delayed, now = {}, 0
C_Timer = { After = function(seconds, fn)
    assert(type(seconds) == "number" and type(fn) == "function")
    if seconds == 0 then
        M.timers[#M.timers + 1] = fn
    else
        delayed[#delayed + 1] = { due = now + seconds, fn = fn }
    end
end }
function M.Elapse(seconds)
    now = now + seconds
    local waiting = delayed
    delayed = {}
    for _, timer in ipairs(waiting) do
        if timer.due <= now then timer.fn() else delayed[#delayed + 1] = timer end
    end
    -- OnUpdate runs only on visible frames. One call stands for the time passed.
    for _, frame in ipairs(M.frames) do
        if frame.scripts.OnUpdate and frame:IsVisible() then frame.scripts.OnUpdate(frame, seconds) end
    end
    M.Timers()
end

local callbacks = {}
EventRegistry = { RegisterCallback = function(_, event, fn, owner)
    callbacks[event] = callbacks[event] or {}
    table.insert(callbacks[event], { fn, owner })
end }
function M.EditMode(active)
    M.editMode = active
    for _, entry in ipairs(callbacks[active and "EditMode.Enter" or "EditMode.Exit"] or {}) do
        entry[1](entry[2])
    end
    M.Timers()
end

function InCombatLockdown() return M.combat end
-- The game's own watchers change protected frames, also in combat.
function M.Engine(fn)
    M.secure = true
    fn()
    M.secure = false
end
function M.UpdateWatches()
    M.Engine(function()
        for _, frame in ipairs(M.watched) do
            frame:SetShown(M.units[frame.attributes.unit] ~= nil)
        end
        for frame, values in pairs(M.drivers) do
            assert(values == "[group:raid] hide; show", values)
            frame:SetShown(not M.raid)
        end
    end)
end
function RegisterUnitWatch(frame)
    M.watched[#M.watched + 1] = frame
    M.Engine(function() frame:SetShown(M.units[frame.attributes.unit] ~= nil) end)
end
function RegisterStateDriver(frame, state, values)
    assert(not M.combat and state == "visibility")
    M.drivers[frame] = values
    M.UpdateWatches()
end
function UnregisterStateDriver(frame) assert(not M.combat) M.drivers[frame] = nil end

local function Unit(token) return M.units[token] end
function UnitExists(token) return Unit(token) ~= nil end
function UnitName(token) return Unit(token).name end
function UnitHealth(token) return Unit(token).health end
function UnitHealthMax(token) return Unit(token).maxHealth end
function UnitPowerType(token) return Unit(token).powerType or 0, Unit(token).powerToken or "MANA" end
function UnitPower(token, kind)
    assert(kind == (Unit(token).powerType or 0))
    return Unit(token).power
end
function UnitPowerMax(token) return Unit(token).maxPower end
function UnitIsDeadOrGhost(token) return Unit(token).dead or false end
function UnitIsConnected(token) return not Unit(token).offline end
function UnitIsUnit(token, other)
    assert(other == "target")
    local result = M.target == token
    if M.secretTarget then return M.Secret(result) end
    return result
end
function SetPortraitTexture(texture, token) texture.portraitOf, texture.atlas = token, nil end
-- A unit's class field is its class file name: WARRIOR when left out, false for
-- no answer at all, may be given secret. npc marks a member that is no player.
function UnitClass(token)
    local class = (M.units[token] or {}).class
    if class == false then return end
    class = class or "WARRIOR"
    return class, class, 1
end
function UnitIsHumanPlayer(token) return M.units[token] ~= nil and not M.units[token].npc end
function GetClassAtlas(class)
    assert(not issecretvalue(class) and type(class) == "string", "class")
    return "classicon-" .. class
end
-- A unit's leader and role fields, each may be given secret. 3 stands for the
-- game's answer for a member without a role.
Enum.LFGRole = { Tank = 0, Healer = 1, Damage = 2 }
function UnitIsGroupLeader(token) return (M.units[token] or {}).leader or false end
function UnitGroupRolesAssignedEnum(token) return (M.units[token] or {}).role or 3 end
function HasLFGRestrictions() return M.lfg or false end
function IsInRaid() return M.raid end
PowerBarColor = { MANA = { atlasElementName = "Mana" }, RAGE = { atlasElementName = "Rage" } }
InputUtil = { IsGamepadUIEnabled = function() return M.gamepad end }
EditModeManagerFrame = { IsEditModeActive = function() return M.editMode end }
function GetLocale() return M.locale or "enUS" end

-- Each joining character has a GUID of its own, which moves with its table.
local joined = 0
function UnitGUID(token) return (M.units[token] or {}).guid end
function M.Join(token, fields)
    joined = joined + 1
    local unit = { name = token, guid = "Player-" .. joined, health = 80, maxHealth = 100, power = 30,
        maxPower = 90 }
    for key, value in pairs(fields or {}) do unit[key] = value end
    M.units[token] = unit
    return unit
end
function M.Roster()
    M.UpdateWatches()
    M.Event("GROUP_ROSTER_UPDATE")
end

-- Loads DeckCentered's registry and the module, as at login.
function M.Load(options)
    options = options or {}
    local ns = {}
    M.Blizzard()
    assert(loadfile("DeckCentered/Locales.lua"))("DeckCentered", ns)
    assert(loadfile("DeckCentered/SettingsRegistry.lua"))("DeckCentered", ns)
    if options.oldCore then DeckCentered.supportsOffset, DeckCentered.supportsControls = nil, nil end
    -- The release before sliders and dropdowns.
    if options.noControls then DeckCentered.supportsControls = nil end
    function geterrorhandler() return function(err) M.errors[#M.errors + 1] = err end end
    M.ns = ns
    if options.before then options.before() end
    for name, value in pairs(options.cvars or {}) do M.cvars[name] = value end
    local private = {}
    local toc = assert(io.open("DeckCentered_PartyFrames/DeckCentered_PartyFrames.toc", "r")):read("*a")
    for file in toc:gmatch("\n([%w_]+%.lua)") do
        assert(loadfile("DeckCentered_PartyFrames/" .. file))("DeckCentered_PartyFrames", private)
    end
    M.Event("ADDON_LOADED", "Other")
    M.Event("ADDON_LOADED", "DeckCentered_PartyFrames")
    M.Event("PLAYER_LOGIN")
    return ns
end

-- Blizzard's side of party targeting, as far as the module touches it: the
-- compact frame, the smart navigation cursor and anchors, and its grid
-- navigation as in SmartNavigation.lua. As there, the grid is built and hover
-- targeting read when targeting opens, and the cursor is attached on selection.
function M.Blizzard()
    local function Region(parent, protected) return M.New("Frame", parent, protected) end
    local frame = Region(UIParent, true)
    frame.title = Region(frame, true)
    frame.memberUnitFrames, frame.petUnitFrames = {}, {}
    local function Button(list)
        local button = Region(frame, true)
        button.selectionHighlight = Region(button)
        button.selectionHighlight.ignoreParentAlpha = true
        button.readyCheckIcon = Region(button)
        button.readyCheckIcon.Icon = Region(button.readyCheckIcon)
        button.centerStatusIcon = Region(button, true)
        button.shown = false
        function button:IsRectValid() return true end
        -- Native positions: see M.Arrange.
        function button:GetCenter() return self.x, self.y end
        list[#list + 1] = button
        return button
    end
    for _ = 1, 5 do Button(frame.memberUnitFrames) end
    for _ = 1, 5 do Button(frame.petUnitFrames) end
    CompactPartyFrame = frame
    M.compact = frame

    function CompactUnitFrame_SetUnit(button, unit) button.unit = unit end
    function CompactUnitFrame_SetUpFrame(button)
        -- Setup shows the marks and takes the mouse again.
        button.click, button.motion = true, true
        button.selectionHighlight.alpha = 1
    end

    local nav = { Pointer = Region(UIParent) }
    SmartNavigation = nav
    function nav:SelectButton(button, force)
        if button == self.current and not force then return end
        self.current = button
        if button then
            local anchor = M.anchors[button]
            self.cursorOn = anchor and anchor.relativeTo or button
        end
        if GroupTargeting and GroupTargeting.OnPlayerSelected then GroupTargeting:OnPlayerSelected() end
    end
    function nav:GetCurrentButton() return self.current end
    local anchors = {}
    M.anchors = anchors
    function SmartNavigation_SetCustomCursorAnchorPointForFrame(button, anchor)
        assert(not M.combat, "secure value written in combat")
        anchors[button] = anchor
    end
    function SmartNavigation_GetCustomCursorAnchorPointForFrame(button) return anchors[button] end
    function CreateAnchor(point, relativeTo, relativePoint)
        return { point = point, relativeTo = relativeTo, relativePoint = relativePoint }
    end

    -- A footer's prompt legend on the compact frame: a frame with a background,
    -- a border and prompts with glyph and text. None of them takes the mouse or
    -- ignores the parent's alpha.
    local function Footer()
        local footer = {}
        local function Part(parent)
            local part = Region(parent)
            part.click, part.motion = false, false
            footer.parts[#footer.parts + 1] = part
            return part
        end
        -- Shows it again, here with a new prompt each time.
        function footer:RefreshInputLegend()
            if not self.inputLegend then
                self.parts = {}
                self.inputLegend = Part(frame)
                self.container = Part(self.inputLegend)
                Part(self.container)
                Part(self.container)
            end
            local prompt = Part(self.container)
            Part(prompt)
            Part(prompt)
            self.inputLegend.shown = true
        end
        function footer:Hide()
            if self.inputLegend then self.inputLegend.shown = false end
        end
        return footer
    end
    GroupTargeting = { targetingActiveDPadFooter = Footer() }
    GroupTargeting.isTargetingActive = false
    function GroupTargeting:IsActive() return self.isTargetingActive end
    function GroupTargeting:OnGroupTargetingChanged() end
    function GroupTargeting:OnPlayerSelected()
        local button = SmartNavigation:GetCurrentButton()
        -- Only without hovering is the selected button clicked.
        if self.isTargetingActive and button and not self.inHoverMode then M.target = button.unit end
    end
    function GroupTargeting:StartTargeting(unit)
        self.inHoverMode = GetCVarBool("GamepadRaidTargetingHoverMode")
        M.BuildGrid()
        SmartNavigation.current = nil
        for _, list in ipairs({ frame.memberUnitFrames, frame.petUnitFrames }) do
            for _, button in ipairs(list) do
                if button.unit == unit then SmartNavigation:SelectButton(button) end
            end
        end
        self.isTargetingActive = true
        self:OnGroupTargetingChanged(true)
        RaidTargetingFreeSelection.raidTargetingFooter:Hide()
        self.targetingActiveDPadFooter:RefreshInputLegend()
    end
    function GroupTargeting:StopTargeting()
        if not self.isTargetingActive then return end
        self.isTargetingActive = false
        self:OnGroupTargetingChanged(false)
        SmartNavigation:SelectButton(nil)
        self.targetingActiveDPadFooter:Hide()
        RaidTargetingFreeSelection.raidTargetingFooter:RefreshInputLegend()
    end
    -- The session stays open: your target's button, else the first one.
    function GroupTargeting:RefreshTargeting()
        M.BuildGrid()
        local found, first
        for _, list in ipairs({ frame.memberUnitFrames, frame.petUnitFrames }) do
            for _, button in ipairs(list) do
                if button:IsVisible() then
                    first = first or button
                    if button.unit == M.target then found = button end
                end
            end
        end
        SmartNavigation:SelectButton(found or first, true)
    end
    RaidTargetingFreeSelection = { raidTargetingFooter = Footer() }
    function GetCVarBool(name)
        assert(name == "GamepadRaidTargetingHoverMode" or name == "ReplaceOtherPlayerPortraits", "CVar: " .. name)
        return M.cvars[name] or false
    end
    function hooksecurefunc(object, name, fn)
        if type(object) == "string" then object, name, fn = _G, object, name end
        local original = object[name]
        assert(type(original) == "function", name)
        object[name] = function(...)
            original(...)
            fn(...)
        end
    end
end

-- CompactPartyFrame:RefreshMembers: the members in the given order, pets after.
function M.Sort(members, pets)
    for i, button in ipairs(M.compact.memberUnitFrames) do
        CompactUnitFrame_SetUnit(button, members[i])
        button.shown = members[i] ~= nil and (members[i] == "player" or M.units[members[i]] ~= nil)
    end
    for i, button in ipairs(M.compact.petUnitFrames) do
        CompactUnitFrame_SetUnit(button, (pets or {})[i])
        button.shown = (pets or {})[i] ~= nil
    end
end

-- Where Blizzard itself has its buttons: "column" (downward, pets below),
-- "row" (pets in a second row) or "up" (a column ascending in member order).
function M.Arrange(kind)
    local members, pets = M.compact.memberUnitFrames, M.compact.petUnitFrames
    for i, button in ipairs(members) do
        if kind == "row" then button.x, button.y = 100 * i, 500
        else button.x, button.y = 50, kind == "up" and 100 * i or 900 - 100 * i end
    end
    for i, button in ipairs(pets) do
        if kind == "row" then button.x, button.y = 100 * i, 400
        else button.x, button.y = 50, kind == "up" and 1000 + 100 * i or 300 - 100 * i end
    end
end

-- Blizzard's grid navigation over the shown buttons: GroupTargeting turns on
-- wrapping and grid use, and a press selects the next button.
local function Place(button)
    local anchor = M.anchors[button]
    if not anchor then return button:GetCenter() end
    local point = anchor.relativeTo.points[1]
    assert(point and point[1] == "BOTTOMLEFT" and point[2] == UIParent, "anchor without a rectangle")
    assert(anchor.point == "RIGHT" and anchor.relativePoint == "LEFT")
    return point[4], point[5] + anchor.relativeTo.height / 2
end
function M.BuildGrid()
    local sorted = {}
    for _, list in ipairs({ M.compact.memberUnitFrames, M.compact.petUnitFrames }) do
        for _, button in ipairs(list) do
            if button:IsVisible() then sorted[#sorted + 1] = button end
        end
    end
    table.sort(sorted, function(a, b)
        local ax, ay = Place(a)
        local bx, by = Place(b)
        if ax == bx then return ay > by end
        return ax < bx
    end)
    local grid, last = {}, nil
    for _, button in ipairs(sorted) do
        local x = Place(button)
        if x ~= last then grid[#grid + 1] = {} end
        table.insert(grid[#grid], button)
        last = x
    end
    M.grid = grid
end
function M.Press(direction)
    assert(GroupTargeting:IsActive(), "no targeting session")
    local grid = M.grid
    local current, column, row = SmartNavigation.current, 1, 1
    for i, list in ipairs(grid) do
        for j, button in ipairs(list) do
            if button == current then column, row = i, j end
        end
    end
    local step = ({ left = { -1, 0 }, right = { 1, 0 }, up = { 0, 1 }, down = { 0, -1 } })[direction]
    local nx, ny = column + step[1], row - step[2]
    local found = grid[nx] and grid[nx][ny]
    if not found then
        if direction == "up" then nx, ny = column, #grid[column]
        elseif direction == "down" then nx, ny = column, 1
        elseif direction == "right" then nx = column + 1 > #grid and 1 or column + 1
        else nx = column - 1 < 1 and #grid or column - 1 end
        ny = math.max(1, math.min(ny, #grid[nx]))
        found = grid[nx][ny]
    end
    SmartNavigation:SelectButton(found)
    return found.unit
end
-- Opens or closes party targeting, starting on the given unit.
function M.Targeting(unit)
    GroupTargeting:StopTargeting()
    if unit then GroupTargeting:StartTargeting(unit) end
    M.Timers()
end
-- The frame the cursor was last attached to.
function M.CursorOn() return SmartNavigation.cursorOn end
-- Whether the cursor shows, as the player sees it.
function M.CursorShown() return SmartNavigation.Pointer.alpha > 0 end

-- A setting control of the module by its label, and what a press on it does.
function M.Row(label)
    return assert(loadfile("tests/lib/settings_rows.lua"))()(M.ns).Find(label)
end
function M.Activate(control)
    return assert(loadfile("tests/lib/settings_rows.lua"))()(M.ns).Activate(control)
end

return M
