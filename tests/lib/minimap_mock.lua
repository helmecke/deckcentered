-- A small client for DeckCentered_Minimap: frames that keep what was set on
-- them and pass visibility on to their children, the minimap, the game's two
-- tracking bar containers (Blizzard_StatusTrackingBar, Forever 71619), events
-- and a combat lockdown. An unknown method is an error. Simulation only.
local M = { combat = false, level = 10, maxLevel = 60, xp = 250, max = 1000, rested = nil,
    xpDisabled = false, reputation = false, frames = {}, errors = {}, callbacks = {}, mouseChanges = 0 }

local hidden = setmetatable({}, { __mode = "k" })
function M.Secret(value)
    local secret = newproxy(true)
    local meta = getmetatable(secret)
    for _, name in ipairs({ "__add", "__sub", "__mul", "__div", "__lt", "__le", "__concat", "__len",
        "__index", "__newindex", "__call", "__tostring" }) do
        meta[name] = function() error("secret value used: " .. name) end
    end
    hidden[secret] = true
    return secret
end

local options = {}

local Region = {}
Region.__index = Region

local function New(kind, parent)
    local region = setmetatable({ kind = kind, parent = parent, shown = true, alpha = 1, width = 0,
        height = 0, level = 0, click = false, motion = false, events = {}, scripts = {}, children = {} }, Region)
    if parent then parent.children[#parent.children + 1] = region end
    M.frames[#M.frames + 1] = region
    return region
end

function Region:IsShown() return self.shown end
function Region:IsVisible()
    local region = self
    while region do
        if not region.shown then return false end
        region = region.parent
    end
    return true
end
-- OnShow and OnHide reach the shown children of what changed, as in the game.
local function Announce(region, name)
    if region.scripts[name] then region.scripts[name](region) end
    for _, child in ipairs(region.children) do
        if child.shown then Announce(child, name) end
    end
end
local function Visibility(self)
    if M.combat and self.protected then error("ADDON_ACTION_BLOCKED: visibility", 3) end
end
function Region:Show()
    Visibility(self)
    if self.shown then return end
    self.shown = true
    if self:IsVisible() then Announce(self, "OnShow") end
end
function Region:Hide()
    Visibility(self)
    if not self.shown then return end
    local was = self:IsVisible()
    self.shown = false
    if was then Announce(self, "OnHide") end
end
function Region:SetShown(value) if value then Region.Show(self) else Region.Hide(self) end end
function Region:SetParent(parent)
    local was = self:IsVisible()
    for index, child in ipairs(self.parent and self.parent.children or {}) do
        if child == self then table.remove(self.parent.children, index) break end
    end
    self.parent = parent
    parent.children[#parent.children + 1] = self
    if was ~= self:IsVisible() then Announce(self, was and "OnHide" or "OnShow") end
end
function Region:GetName() return self.name end
function Region:GetObjectType() return self.kind end
function Region:IsForbidden() return false end
function Region:GetChildren() return unpack(self.children) end
function Region:GetNumChildren() return #self.children end
function Region:SetWidth(width) self.width = width end
function Region:SetScale(scale) self.scale = scale end
function Region:GetEffectiveScale() return 1 end
function Region:SetText(text) self.text = text end
function Region:SetTextColor(...) self.textColor = { ... } end
function Region:SetDesaturated(value) self.desaturated = value and true or false end
function Region:CreateFontString() return New("FontString", self) end
-- Of a secure handler: only the snippet that hides the frame it refers to.
function Region:SetFrameRef(_, frame) self.ref = frame end
function Region:Execute(body)
    if M.combat then
        M.blocked = (M.blocked or 0) + 1
        error("ADDON_ACTION_BLOCKED: secure snippet")
    end
    assert(body:find(":Hide(true)", 1, true))
    self.ref:Hide()
end
function Region:SetScript(name, fn) self.scripts[name] = fn end
function Region:HookScript(name, fn)
    local before = self.scripts[name]
    self.scripts[name] = function(...)
        if before then before(...) end
        fn(...)
    end
end
function Region:RegisterEvent(event) self.events[event] = true end
function Region:UnregisterEvent(event) self.events[event] = nil end
function Region:RegisterUnitEvent(event, unit) self.events[event] = unit end

function Region:SetPoint(...) self.point = { ... } end
function Region:ClearAllPoints() self.point = nil end
function Region:SetAllPoints(other) self.point = { "ALL", other } end
function Region:SetSize(w, h) self.width, self.height = w, h end
function Region:GetWidth() return self.width end
function Region:SetFrameStrata(strata) self.strata = strata end
function Region:SetFrameLevel(level) self.level = level end
function Region:SetAlpha(value)
    assert(type(value) == "number", "alpha")
    self.alpha = value
end
function Region:GetAlpha() return self.alpha end
function Region:EnableMouse(value) self.click, self.motion = value and true or false, value and true or false end
local function Mouse(self)
    if M.combat and self.protected then error("ADDON_ACTION_BLOCKED: mouse input", 3) end
    M.mouseChanges = M.mouseChanges + 1
end
function Region:SetMouseClickEnabled(value) Mouse(self) self.click = value end
function Region:SetMouseMotionEnabled(value) Mouse(self) self.motion = value end
function Region:IsMouseClickEnabled() return self.click end
function Region:IsMouseMotionEnabled() return self.motion end
function Region:IsProtected() return self.protected or false end

function Region:CreateTexture(_, layer)
    local texture = New("Texture", self)
    texture.layer = layer
    return texture
end
function Region:SetRotation(radians) self.rotation = radians end
-- Whether the file could be loaded.
function Region:SetTexture(file) self.texture = file return not options.noArt end
function Region:SetVertexColor(...) self.color = { ... } end
function Region:SetBlendMode(mode) self.blend = mode end

local StatusBar = setmetatable({}, { __index = Region })
StatusBar.__index = StatusBar
function StatusBar:SetStatusBarTexture(file)
    self.fill = self.fill or New("Texture", self)
    if not options.noRadialOffset then
        self.fill.SetRadialProgressBarStartOffset = function(texture, offset) texture.radialStart = offset end
    end
    return self.fill:SetTexture(file)
end
function StatusBar:GetStatusBarTexture() return self.fill end
function StatusBar:SetStatusBarColor(...) self.color = { ... } end
function StatusBar:SetMinMaxValues(low, high) self.min, self.max = low, high end
function StatusBar:SetValue(value)
    assert(type(value) == "number", "value")
    self.value = math.max(self.min or value, math.min(self.max or value, value))
end

function M.CreateFrame(kind, parent)
    if kind == "StatusBar" then
        local bar = setmetatable(New(kind, parent), StatusBar)
        if not options.noRenderMode then bar.SetRenderMode = function(self, mode) self.renderMode = mode end end
        return bar
    end
    local frame = New(kind, parent)
    if kind == "Button" then frame.click, frame.motion = true, true end
    return frame
end

function M.Fire(event, ...)
    for _, frame in ipairs(M.frames) do
        if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
    end
end
-- One rendered frame after "seconds".
function M.Tick(seconds)
    for _, frame in ipairs(M.frames) do
        if frame.scripts.OnUpdate and frame:IsVisible() then frame.scripts.OnUpdate(frame, seconds) end
    end
end
function M.Updating()
    for _, frame in ipairs(M.frames) do
        if frame.scripts.OnUpdate then return true end
    end
    return false
end

-- The tracking bars -------------------------------------------------------

local EXPERIENCE, REPUTATION, NONE = 4, 1, -1
M.EXPERIENCE, M.REPUTATION = EXPERIENCE, REPUTATION

-- A container's alpha animation: only what GameBar hooks.
local function Fade()
    local group = { scripts = {} }
    function group:HookScript(name, fn)
        self.scripts[name] = self.scripts[name] or {}
        table.insert(self.scripts[name], fn)
    end
    return group
end

local function SetFinalAlpha(region, alpha)
    region.alpha = alpha
    for _, child in ipairs(region.children) do SetFinalAlpha(child, alpha) end
end

-- The end of a fade. With setToFinalAlpha the client writes the final alpha on
-- the container and on everything in it, past SetAlpha, then runs OnFinished.
-- Inferred from the client, not from its source.
local function EndFade(container, key, alpha)
    local group = container[key]
    if not group then return end
    SetFinalAlpha(container, alpha)
    for _, fn in ipairs(group.scripts.OnFinished or {}) do fn(group) end
end

local function Container(name)
    local container = M.CreateFrame("Frame", UIParent)
    container:Hide()
    container.shownBarIndex = NONE
    container.BarFrameTexture = container:CreateTexture()
    container.FadeInAnimation, container.FadeOutAnimation = Fade(), Fade()
    local experience = M.CreateFrame("Frame", container)
    experience:Hide()
    experience.click, experience.motion = true, true
    experience.ExhaustionTick = M.CreateFrame("Button", experience)
    local reputation = M.CreateFrame("Frame", container)
    reputation:Hide()
    reputation.click, reputation.motion = true, true
    container.bars = { [EXPERIENCE] = experience, [REPUTATION] = reputation }

    local active, spare = {}, {}
    container.HorizontalDividersPool = {
        EnumerateActive = function() return pairs(active) end,
    }
    -- Releases every tick mark and takes them again; a released one keeps its
    -- alpha, and the pool may give them out in another order.
    function container:UpdateDividers(segments)
        for divider in pairs(active) do
            divider:Hide()
            spare[#spare + 1] = divider
        end
        for divider in pairs(active) do active[divider] = nil end
        for _ = 1, segments - 1 do
            local divider = table.remove(spare, 1) or M.CreateFrame("Frame", self)
            divider:Show()
            active[divider] = true
        end
    end
    function container:ApplyPendingBarToShow()
        local index = self.pending
        if not index then return end
        self.pending = nil
        local bars = self.bars or {}
        local old, new = bars[self.shownBarIndex], bars[index]
        if old and old ~= new then old:Hide() end
        if new then new:Show() end
        self.shownBarIndex = index
    end
    container:UpdateDividers(10)
    _G[name] = container
    return container
end

-- What the game's manager does: the higher priority takes the main container,
-- and each container fades its old bar out, switches, and fades the new one in.
function M.UpdateBars(segments)
    local shown = {}
    if M.reputation then shown[#shown + 1] = REPUTATION end
    if GameRulesUtil and GameRulesUtil.CanShowExperienceBar and GameRulesUtil.CanShowExperienceBar() then
        shown[#shown + 1] = EXPERIENCE
    end
    local arriving = {}
    for i, container in ipairs(M.containers) do
        local index = shown[i] or NONE
        local changed = (container.shownBarIndex or NONE) ~= index
        if changed and (container.shownBarIndex or NONE) ~= NONE then EndFade(container, "FadeOutAnimation", 0) end
        container.pending = index
        if container.ApplyPendingBarToShow then container:ApplyPendingBarToShow() end
        container:SetShown(container.shownBarIndex ~= NONE or M.editing or false)
        if container.UpdateDividers then container:UpdateDividers(segments or 10) end
        if changed and index ~= NONE then arriving[#arriving + 1] = container end
    end
    -- A fade in ends half a second after everything above.
    for _, container in ipairs(arriving) do EndFade(container, "FadeInAnimation", 1) end
end

-- The player sees this bar: its container and itself shown, with some alpha.
function M.BarSeen(index)
    for _, container in ipairs(M.containers) do
        local bar = container.shownBarIndex == index and container.bars and container.bars[index]
        if bar and bar:IsVisible() and bar.alpha > 0 then return true end
    end
    return false
end

function M.EditMode(open)
    M.editing = open
    M.UpdateBars()
    for _, callback in ipairs(M.callbacks[open and "EditMode.Enter" or "EditMode.Exit"] or {}) do
        callback.fn(callback.owner)
    end
end

function M.Combat(on)
    M.combat = on
    M.Fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end

-- Loading ------------------------------------------------------------------

-- Loads the core's registry and the module for a player who is in the world,
-- unless "options.loading".
function M.Load(with, saved)
    options = with or {}
    DeckMinimapDB = saved
    issecretvalue = function(value) return hidden[value] ~= nil end
    CreateFrame = function(kind, _, parent) return M.CreateFrame(kind, parent) end
    hooksecurefunc = function(object, method, handler)
        local original = assert(object[method], method)
        object[method] = function(...)
            original(...)
            handler(...)
        end
    end
    InCombatLockdown = function() return M.combat end
    geterrorhandler = function() return function(message) M.errors[#M.errors + 1] = message end end
    GetLocale = function() return options.locale or "enUS" end
    Enum = { StatusBarRenderMode = { Linear = 0, Radial = 1 } }
    UnitXP = function() return M.xp end
    UnitXPMax = function() return M.max end
    GetXPExhaustion = function() return M.rested end
    UnitLevel = function() return M.level end
    GameRulesUtil = {
        CanShowExperienceBar = function() return M.level < M.maxLevel and not M.xpDisabled end,
        GetEffectiveMaxLevelForPlayer = function() return M.maxLevel end,
    }
    GameLimitedMode_IsBankedXPActive = function() return M.banked or false end
    GameLimitedMode_GetLevelLimit = function() return M.limit end
    EventRegistry = { RegisterCallback = function(_, event, fn, owner)
        assert(owner ~= nil, "owner")
        M.callbacks[event] = M.callbacks[event] or {}
        table.insert(M.callbacks[event], { fn = fn, owner = owner })
    end }
    StatusTrackingBarInfo = { BarsEnum = { None = NONE, Reputation = REPUTATION, Experience = EXPERIENCE } }

    UIParent = New("Frame")
    local holder = M.CreateFrame("Frame", UIParent)
    Minimap = M.CreateFrame("Minimap", holder)
    Minimap:SetSize(198, 198)
    Minimap.level, Minimap.click, Minimap.motion = 4, true, true
    MinimapBackdrop = M.CreateFrame("Frame", Minimap)
    M.minimap = Minimap
    M.holder = holder
    M.containers = { Container("MainStatusTrackingBarContainer"), Container("SecondaryStatusTrackingBarContainer") }
    -- At a login or reload the bars fade in only after the addons have loaded.
    if not options.login then M.UpdateBars() end

    if options.setup then options.setup(M) end
    -- Takes one thing away for the missing-part cases.
    if options.remove then options.remove(M) end

    M.core = {}
    if options.core then
        options.core(M.core)
    else
        assert(loadfile("DeckCentered/SettingsRegistry.lua"))("DeckCentered", M.core)
    end
    M.ns = {}
    for line in io.lines("DeckCentered_Minimap/DeckCentered_Minimap.toc") do
        if line:match("%.lua$") then
            assert(loadfile("DeckCentered_Minimap/" .. line))("DeckCentered_Minimap", M.ns)
        end
    end
    M.created = #M.frames
    M.Fire("ADDON_LOADED", "DeckCentered_Minimap")
    if not options.loading then M.Fire("PLAYER_ENTERING_WORLD", true, false) end
    if options.login then M.UpdateBars() end
    return M
end

-- The ring's parts, found by what they are.
function M.Ring()
    for _, frame in ipairs(Minimap.children) do
        if frame.strata == "BACKGROUND" then
            local ring = { frame = frame, bars = {} }
            for _, child in ipairs(frame.children) do
                if child.kind == "Texture" then ring.track = child
                elseif child.kind == "StatusBar" then ring.bars[#ring.bars + 1] = child
                else ring.glow = child.children[1] end
            end
            ring.rested, ring.fill, ring.sweep = ring.bars[1], ring.bars[2], ring.bars[3]
            return ring
        end
    end
end

-- The settings control of the module's switch.
function M.Switch()
    return assert(loadfile("tests/lib/settings_rows.lua"))()(M.core).Find(nil, "Minimap")
end

return M
