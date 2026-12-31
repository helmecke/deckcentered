-- A small client for DeckCentered_FiveSecondRule: a clock and its timers, the
-- game's player frame with its mana bar and vehicle art (Blizzard_UnitFrame,
-- Forever 71619), status bars driven by duration objects, spell costs, secret
-- values and unit events. An unknown method is an error. Simulation only.
local M = { now = 100, power = 0, frames = {}, timers = {}, spells = {} }

local hidden = setmetatable({}, { __mode = "k" })
function M.Secret()
    local secret = newproxy(true)
    local meta = getmetatable(secret)
    for _, name in ipairs({ "__add", "__sub", "__mul", "__div", "__lt", "__le", "__concat", "__len",
        "__index", "__newindex", "__call", "__tostring" }) do
        meta[name] = function() error("secret value used: " .. name) end
    end
    hidden[secret] = true
    return secret
end

M.MANA, M.RAGE, M.ENERGY = 0, 1, 3

local options = {}

local Region = {}
Region.__index = Region

local function New(kind, parent)
    local region = setmetatable({ kind = kind, parent = parent, shown = true, width = 0, height = 0,
        mouse = false, points = {}, events = {}, scripts = {}, children = {} }, Region)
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
function Region:Show() self.shown = true end
function Region:Hide() self.shown = false end
function Region:SetScript(name, fn) self.scripts[name] = fn end
function Region:RegisterEvent(event) self.events[event] = true end
function Region:RegisterUnitEvent(event, unit) self.events[event] = unit end
function Region:UnregisterEvent(event) self.events[event] = nil end
function Region:SetAllPoints(other) self.all = other end
function Region:SetPoint(point, to, toPoint) self.points[point] = { to = to, point = toPoint } end
function Region:SetWidth(width) self.width = width end
function Region:EnableMouse(value) self.mouse = value and true or false end
function Region:CreateTexture(_, layer)
    local texture = New("Texture", self)
    texture.layer = layer
    return texture
end
function Region:SetAtlas(atlas) self.atlas = atlas end

local StatusBar = setmetatable({}, { __index = Region })
StatusBar.__index = StatusBar
function StatusBar:SetStatusBarTexture(file)
    self.fill = self.fill or New("Texture", self)
    self.fill.texture = file
end
function StatusBar:GetStatusBarTexture() return self.fill end
function StatusBar:SetStatusBarColor(...) self.color = { ... } end

-- The share of the bar that is filled now, by the client's own animation.
function M.Filled(bar)
    local duration = assert(bar.duration, "no duration")
    local elapsed = math.max(0, math.min(1, (M.now - duration.start) / duration.length))
    return bar.direction == Enum.StatusBarTimerDirection.RemainingTime and 1 - elapsed or elapsed
end

local function CreateFrame(kind, _, parent)
    if kind == "StatusBar" then
        local bar = setmetatable(New(kind, parent), StatusBar)
        if not options.noTimerDuration then
            bar.SetTimerDuration = function(self, duration, interpolation, direction)
                assert(interpolation == Enum.StatusBarInterpolation.Immediate)
                self.duration, self.direction = duration, direction
            end
        end
        return bar
    end
    return New(kind, parent)
end

function M.Fire(event, unit, ...)
    for _, frame in ipairs(M.frames) do
        local wanted = frame.events[event]
        if wanted and (wanted == true or wanted == unit) and frame.scripts.OnEvent then
            frame.scripts.OnEvent(frame, event, unit, ...)
        end
    end
end

-- Lets time pass and runs the timers that come due, in their order.
function M.Advance(seconds)
    local target = M.now + seconds
    while true do
        local next
        for _, timer in ipairs(M.timers) do
            if not timer.done and timer.at <= target + 1e-9 and (not next or timer.at < next.at) then
                next = timer
            end
        end
        if not next then break end
        M.now = math.max(M.now, next.at)
        next.done = true
        next.fn()
    end
    M.now = target
end

-- A completed spell of "unit" with the given cost entries.
M.nextSpell = 100
function M.Cast(costs, unit)
    M.nextSpell = M.nextSpell + 1
    M.spells[M.nextSpell] = costs
    M.Fire("UNIT_SPELLCAST_SUCCEEDED", unit or "player", "Cast-1", M.nextSpell)
    return M.nextSpell
end
function M.Mana(cost) return { { type = M.MANA, cost = cost or 100 } } end

-- The druid's forms and the vehicle's art.
function M.Power(power)
    M.power = power
    M.Fire("UNIT_DISPLAYPOWER", "player")
end
function M.Vehicle(on)
    if on then PlayerFrame_ToVehicleArt(PlayerFrame) else PlayerFrame_ToPlayerArt(PlayerFrame) end
end

-- Loading ------------------------------------------------------------------

-- Loads the core's registry and the module for a player who is in the world.
function M.Load(with, saved)
    options = with or {}
    DeckFiveSecondRuleDB = saved
    issecretvalue = function(value) return hidden[value] ~= nil end
    _G.CreateFrame = M.CreateFrame
    GetTime = function() return M.now end
    GetLocale = function() return options.locale or "enUS" end
    geterrorhandler = function() return function(message) error(message) end end
    hooksecurefunc = function(name, handler)
        local original = assert(_G[name], name)
        _G[name] = function(...)
            original(...)
            handler(...)
        end
    end
    Enum = { PowerType = { Mana = M.MANA, Rage = M.RAGE, Energy = M.ENERGY },
        StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 },
        StatusBarTimerDirection = { ElapsedTime = 0, RemainingTime = 1 } }
    UnitPowerType = function(unit)
        assert(unit == "player", unit)
        return M.power
    end
    C_Spell = { GetSpellPowerCost = function(spellID) return M.spells[spellID] end }
    C_Texture = { GetAtlasInfo = function(atlas)
        if atlas == "ui-castingbar-pip" and not options.noAtlas then return { width = 8, height = 20 } end
    end }
    C_DurationUtil = { CreateDuration = function()
        local duration = {}
        if not options.noSetTime then
            duration.SetTimeFromStart = function(self, start, length) self.start, self.length = start, length end
        end
        return duration
    end }
    C_Timer = {
        NewTimer = function(seconds, fn)
            local timer = { at = M.now + seconds, fn = fn }
            function timer:Cancel() self.done = true end
            M.timers[#M.timers + 1] = timer
            return timer
        end,
        After = function(seconds, fn) M.timers[#M.timers + 1] = { at = M.now + seconds, fn = fn } end,
    }

    UIParent = New("Frame")
    PlayerFrame = M.CreateFrame("Frame", nil, UIParent)
    PlayerFrame.unit = "player"
    local bar = M.CreateFrame("StatusBar", nil, PlayerFrame)
    bar.width, bar.height, bar.mouse = 124, 10, true
    bar.Spark, bar.ManaBarText = New("Texture", bar), New("FontString", bar)
    M.bar = bar
    PlayerFrame_GetManaBar = function() return bar end
    PlayerFrame_ToVehicleArt = function(frame) frame.unit = "vehicle" end
    PlayerFrame_ToPlayerArt = function(frame) frame.unit = "player" end

    -- Takes one thing away for the missing-part cases.
    if options.remove then options.remove(M) end

    M.core = {}
    if options.core then
        options.core(M.core)
    else
        assert(loadfile("DeckCentered/SettingsRegistry.lua"))("DeckCentered", M.core)
    end
    M.created = #M.frames
    for line in io.lines("DeckCentered_FiveSecondRule/DeckCentered_FiveSecondRule.toc") do
        if line:match("%.lua$") then
            assert(loadfile("DeckCentered_FiveSecondRule/" .. line))("DeckCentered_FiveSecondRule", {})
        end
    end
    M.Fire("ADDON_LOADED", "DeckCentered_FiveSecondRule")
    if not options.loading then M.Fire("PLAYER_ENTERING_WORLD", true, false) end
    return M
end
M.CreateFrame = CreateFrame

-- The module's bar over the mana bar and its marker, found by what they are.
function M.Overlay()
    for _, child in ipairs(M.bar.children) do
        if child.kind == "StatusBar" then
            for _, region in ipairs(child.children) do
                if region.atlas then return child, region end
            end
        end
    end
end

-- Where the marker is, as a share of the mana bar, or nil while none shows.
function M.Marker()
    local overlay = M.Overlay()
    if overlay and overlay:IsVisible() then return M.Filled(overlay) end
end

-- What a player could notice of the game's mana bar.
function M.BarState()
    local bar = M.bar
    return table.concat({ bar.width, bar.height, tostring(bar.shown), tostring(bar.mouse),
        tostring(bar.alpha), tostring(bar.fill), tostring(bar.Spark.shown), tostring(bar.Spark.atlas),
        tostring(bar.ManaBarText.shown), tostring(bar.duration) }, " ")
end

return M
