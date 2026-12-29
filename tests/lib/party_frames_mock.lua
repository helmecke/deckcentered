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
function Region:SetAlpha(value) self.alpha = value end
function Region:GetAlpha() return self.alpha end
function Region:SetAlphaFromBoolean(value, yes, no) self.alpha = M.Reveal(value) and yes or no end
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
function Region:RegisterEvent(event) self.events[event] = true end
function Region:UnregisterEvent(event) self.events[event] = nil end
function Region:SetScript(name, fn) self.scripts[name] = fn end
function Region:GetScript(name) return self.scripts[name] end
function Region:SetFrameLevel(level) self.level = level end
function Region:GetFrameLevel() return self.level end

local function Child(self, kind)
    local child = M.New(kind, self)
    self.children = self.children or {}
    self.children[#self.children + 1] = child
    return child
end
function Region:CreateTexture() return Child(self, "Texture") end
function Region:CreateFontString() return Child(self, "FontString") end
function Region:CreateMaskTexture() return Child(self, "MaskTexture") end
function Region:SetAtlas(atlas) self.atlas = atlas end
function Region:AddMaskTexture(mask)
    assert(self.mask ~= mask, "mask added twice")
    self.mask = mask
end
function Region:SetText(value) self.text = value end
function Region:SetJustifyH() end
function Region:SetVertexColor(...) self.color = { ... } end
function Region:SetDesaturated(value) self.desaturated = value end
function Region:SetStatusBarTexture(atlas)
    self.fill = self.fill or M.New("Texture", self)
    self.fill.atlas = atlas
end
function Region:GetStatusBarTexture() return self.fill end
function Region:SetMinMaxValues(low, high) self.min, self.max = low, high end
function Region:SetValue(value) self.value = value end

function CreateFrame(kind, name, parent, template)
    local protected = template ~= nil and template:find("^Secure") ~= nil
    local frame = M.New(kind, parent, protected)
    frame.name, frame.template = name, template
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
        if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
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
C_Timer = { After = function(_, fn) M.timers[#M.timers + 1] = fn end }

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
function SetPortraitTexture(texture, token) texture.portraitOf = token end
function IsInRaid() return M.raid end
PowerBarColor = { MANA = { atlasElementName = "Mana" }, RAGE = { atlasElementName = "Rage" } }
InputUtil = { IsGamepadUIEnabled = function() return M.gamepad end }
EditModeManagerFrame = { IsEditModeActive = function() return M.editMode end }
function GetLocale() return M.locale or "enUS" end

function M.Join(token, fields)
    local unit = { name = token, health = 80, maxHealth = 100, power = 30, maxPower = 90 }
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
    if options.oldCore then DeckCentered.supportsOffset = nil end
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
    function GetCVarBool(name) return M.cvars[name] or false end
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

-- A setting row of the module by its label.
function M.Row(label)
    for _, row in ipairs(M.ns.categories.extensions) do
        if row.label == label then return row end
    end
end

return M
