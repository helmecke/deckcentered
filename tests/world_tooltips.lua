-- DeckCentered_Tooltip: where the game's own tooltip of a world unit or object
-- appears. The stand-ins do what Forever's SetWorldCursor and TooltipDataHandler
-- do to the tooltip's owner and anchors. Simulation only: the client's anchoring,
-- clamping and taint are not shown.
-- Run from the repository root with Lua 5.1.
local secret = {}
-- A real secret can be any type; further values are marked as one here.
local hidden = { [secret] = true }
function issecretvalue(value) return value ~= nil and hidden[value] == true end
local locale = "enUS"
function GetLocale() return locale end
local now = 0
function GetTime() return now end

local TYPES = { Unit = 2, Object = 4, Item = 0, Spell = 1 }

function hooksecurefunc(object, method, handler)
    local original = assert(object[method], method)
    object[method] = function(...)
        original(...)
        handler(...)
    end
end

local core = {}
assert(loadfile("DeckCentered/ScreenPlacement.lua"))("DeckCentered", core)

local container = { name = "GameTooltipDefaultContainer" }
local tip, loader, provider, scale, raises

local function Tooltip()
    local t = { points = {}, anchorType = "ANCHOR_NONE", shown = false, scale = 1, clamped = true }
    -- The stand-in is the worst case: SetOwner leaves the points of an
    -- ANCHOR_NONE tooltip, for the caller to add to.
    function t:SetOwner(owner, anchor)
        self.owner, self.anchorType, self.info, self.shown = owner, anchor, nil, false
        if anchor ~= "ANCHOR_NONE" then self.points = {} end
    end
    function t:GetAnchorType() return self.anchorType end
    function t:SetAnchorType(anchor) self.anchorType = anchor end
    function t:ClearAllPoints() self.points = {} end
    function t:SetPoint(point, relativeTo, relativePoint, x, y)
        if raises then raises = false error("restricted") end
        for i, set in ipairs(self.points) do
            if set[1] == point then table.remove(self.points, i) break end
        end
        self.points[#self.points + 1] = { point, relativeTo, relativePoint, x, y }
    end
    function t:GetNumPoints() return #self.points end
    function t:GetPoint(i) return unpack(self.points[i], 1, 5) end
    function t:SetClampedToScreen(clamped) self.clamped = clamped end
    function t:GetEffectiveScale() return self.scale end
    function t:IsForbidden() return self.forbidden == true end
    function t:IsShown() return self.shown end
    function t:Show() self.shown = true end
    function t:Hide() self.shown, self.info = false, nil end
    function t:ProcessInfo(info) self.info, self.shown = info, true end
    function t:GetPrimaryTooltipInfo() return self.info end
    function t:ClearHandlerInfo() self.info = nil end
    function t:FadeOut() self.fading = true end
    return t
end

-- "without" removes one of the tooltip's methods; "saved" is DeckTooltipDB.
local function Boot(saved, without)
    DeckTooltipDB, provider, raises, scale = saved, nil, false, 1
    tip = Tooltip()
    if without then tip[without] = nil end
    GameTooltip = tip
    Enum = { TooltipDataType = TYPES }
    UIParent = { name = "UIParent", GetEffectiveScale = function() return scale end }
    DeckCentered = { supportsPlacement = true, ScreenPlacement = core.ScreenPlacement,
        RegisterSettings = function(_, spec) provider = spec return true end }
    function CreateFrame()
        loader = { RegisterEvent = function() end, SetScript = function(self, _, handler) self.handler = handler end }
        return loader
    end
    local ns = {}
    for line in io.lines("DeckCentered_Tooltip/DeckCentered_Tooltip.toc") do
        line = line:gsub("\r", "")
        if line ~= "" and line:sub(1, 1) ~= "#" then
            assert(loadfile("DeckCentered_Tooltip/" .. line))("DeckCentered_Tooltip", ns)
        end
    end
    loader.handler(loader, "ADDON_LOADED", "SomeOtherAddon")
    assert(not provider, "waits for its own saved variables")
    loader.handler(loader, "ADDON_LOADED", "DeckCentered_Tooltip")
    local switch, placement = provider.settings[1], provider.settings[2]
    return switch, placement
end

local function Data(kind, extra)
    local data = { type = kind or TYPES.Unit, lines = {} }
    for key, value in pairs(extra or {}) do data[key] = value end
    return data
end

-- GameTooltip_SetDefaultAnchor.
local function DefaultAnchor(owner)
    tip:SetOwner(owner or UIParent, "ANCHOR_NONE")
    tip:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)
end
-- GameTooltipDataMixin:SetWorldCursor, by anchor type; no data is a mouse-off.
local function World(data, anchor)
    now = now + 1
    anchor = anchor or "Default"
    if anchor == "Default" then
        DefaultAnchor()
    elseif anchor == "Cursor" then
        tip:SetOwner(UIParent, "ANCHOR_CURSOR")
    else
        tip:SetOwner(UIParent, "ANCHOR_NONE")
        tip:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 300, 400) -- SetObjectTooltipPosition
    end
    if data then
        tip:ProcessInfo({ getterName = "GetWorldCursor", tooltipData = data, fadeOut = anchor == "Default" })
    elseif anchor == "Default" then
        tip:ClearHandlerInfo()
        tip:FadeOut()
    else
        tip:Hide()
    end
end

local function At(point, x, y, step)
    assert(#tip.points == 1, (step or point) .. ": " .. #tip.points .. " points")
    local p = tip.points[1]
    assert(p[1] == point and p[2] == UIParent and p[3] == point and p[4] == x and p[5] == y,
        (step or point) .. ": " .. p[1] .. " " .. tostring(p[4]) .. " " .. tostring(p[5]))
    assert(tip.anchorType == "ANCHOR_NONE" and tip.clamped, step)
end
local function Top(step) At("TOP", 0, -80, step) end
local function Game(step)
    assert(#tip.points == 1, (step or "game") .. ": " .. #tip.points .. " points")
    local p = tip.points[1]
    assert(p[1] == "BOTTOMRIGHT" and p[2] == container and p[4] == 0 and p[5] == 0, (step or "game") .. ": " .. p[1])
end

-- First use: on, at the top center; units and objects, with every anchor type.
local switch, placement = Boot()
assert(DeckTooltipDB.enabled == true and switch.get() == true and switch.default == true)
assert(provider.id == "DeckTooltip" and provider.name == "Tooltip")
assert(switch.kind == nil and switch.type == "toggle" and switch.label == "Place world tooltips")
assert(switch.tooltip:find("Edit Mode", 1, true))
assert(placement.type == "placement" and placement.parent == "enabled")
assert(placement.defaults.anchor == "TOP" and placement.defaults.x == 0 and placement.defaults.y == 80)
for _, anchor in ipairs({ "Default", "Cursor", "Nameplate" }) do
    for _, kind in ipairs({ TYPES.Unit, TYPES.Object }) do
        World(Data(kind), anchor)
        Top(anchor .. " " .. kind)
        assert(tip.shown)
    end
end

-- Changing lines: the game rebuilds the tooltip or anchors the same subject
-- again. It stays, and the game's place is still the one remembered.
World(Data())
tip:ProcessInfo(tip.info)
Top("rebuilt")
World(Data())
Top("anchored again")
tip:ProcessInfo(tip.info)
switch.set(false)
Game("the game's place, not ours, is remembered")
switch.set(true)
Top("on again")

-- Every other tooltip is at the game's place, also right after a world one.
local others = {
    { "unit frame", function() DefaultAnchor({}) tip:ProcessInfo({ getterName = "GetUnit", tooltipData = Data() }) end },
    { "item button", function() DefaultAnchor({}) tip:ProcessInfo({ getterName = "GetBagItem", tooltipData = Data(TYPES.Item) }) end },
    { "menu text", function() DefaultAnchor({}) tip:Show() end },
    { "world loot", function() World(Data(TYPES.Object, { worldLootObjectInventoryType = 1 })) end },
    { "another world kind", function() World(Data(TYPES.Spell)) end },
}
for _, other in ipairs(others) do
    World(Data())
    Top(other[1] .. ", before")
    now = now + 1
    other[2]()
    Game(other[1])
end
-- A side anchor is the game's own: no point of ours beside it.
World(Data())
tip:SetOwner({}, "ANCHOR_RIGHT")
assert(tip.anchorType == "ANCHOR_RIGHT" and #tip.points == 0)
-- Reused without a new owner: back to where the game had it.
World(Data(), "Cursor")
tip:ProcessInfo({ getterName = "GetHyperlink", tooltipData = Data(TYPES.Item) })
assert(tip.anchorType == "ANCHOR_CURSOR" and #tip.points == 0, "reused")

-- Mouse-off fades at the chosen place: the game anchors at its own place first.
World(Data())
World(nil)
assert(tip.fading)
Top("fading")
-- A unit frame's fade is left where the game has it.
now = now + 1
DefaultAnchor({})
tip:FadeOut()
Game("a unit frame's fade")
World(Data())
now = now + 1
DefaultAnchor({})
tip:ProcessInfo({ getterName = "GetUnit", tooltipData = Data() })
tip:FadeOut()
Game("a unit frame's fade with its tooltip")
World(Data())
now = now + 1
DefaultAnchor()
tip:ProcessInfo({ getterName = "GetHyperlink", tooltipData = Data(TYPES.Item) })
tip:FadeOut()
Game("the fade of another tooltip of UIParent's")
World(Data())
now = now + 1
tip:SetOwner({}, "ANCHOR_NONE")
now = now + 1
tip:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)
tip:FadeOut()
Game("a fade in a later frame")

-- The settings apply at once, and reset returns the top center.
World(Data())
placement.set({ anchor = "TOPRIGHT", x = 70, y = 55 })
At("TOPRIGHT", -70, -55)
assert(placement.get() == DeckTooltipDB.placement)
placement.set({ anchor = "LEFT", x = 30, y = 55 })
At("LEFT", 30, 0)
placement.set(nil)
Top("reset")
-- In UIParent's units also where the tooltip has a scale of its own.
tip.scale = 0.8
placement.set({ anchor = "BOTTOMLEFT", x = 40, y = 100 })
At("BOTTOMLEFT", 50, 125)
-- The health bar under the tooltip stays on the screen.
tip.scale = 1
placement.set({ anchor = "BOTTOM", x = 0, y = 0 })
At("BOTTOM", 0, 9)
-- Small screens: the saved place is kept and the game's clamping holds the
-- tooltip on the screen, also if something had turned it off.
tip.clamped = false
placement.set({ anchor = "TOPRIGHT", x = 5000, y = 5000 })
At("TOPRIGHT", -5000, -5000)
assert(DeckTooltipDB.placement.x == 5000)

-- Off leaves the place to the game, at once and after a reload; on places again.
switch, placement = Boot()
for _, anchor in ipairs({ "Default", "Cursor", "Nameplate" }) do
    World(Data(), anchor)
    switch.set(false)
    if anchor == "Default" then Game("off")
    elseif anchor == "Cursor" then assert(tip.anchorType == "ANCHOR_CURSOR" and #tip.points == 0)
    else assert(tip.points[1][4] == 300 and #tip.points == 1) end
    World(Data(), anchor)
    assert(anchor ~= "Default" or tip.points[1][2] == container)
    switch.set(true)
    Top("on while shown, " .. anchor)
end
switch.set(false)
tip.points = {}
World(Data())
World(nil)
Game("off, fading")
switch = Boot(DeckTooltipDB)
assert(switch.get() == false)
World(Data())
Game("off after a reload")

-- What the client keeps secret leaves the game's place, without an error.
Boot()
for step, data in pairs({
    type = Data(secret), loot = Data(TYPES.Object, { worldLootObjectInventoryType = secret }),
}) do
    World(data)
    Game("secret " .. step)
end
for step, info in pairs({
    info = secret, getter = { getterName = secret, tooltipData = Data() },
    ["no data"] = { getterName = "GetWorldCursor" },
}) do
    DefaultAnchor()
    tip:ProcessInfo(info)
    Game("secret " .. step)
end
local readable = { getterName = "GetWorldCursor", tooltipData = Data() }
hidden[readable], hidden[0.5] = true, true
DefaultAnchor()
tip:ProcessInfo(readable)
Game("secret info that reads")
scale = 0.5
World(Data())
Game("secret scale")
scale = 1
tip.scale = 0.5
World(Data())
Game("secret tooltip scale")
tip.scale = 1
hidden[readable], hidden[0.5] = nil, nil
-- A refused anchor leaves the game's.
DefaultAnchor()
raises = true
tip:ProcessInfo({ getterName = "GetWorldCursor", tooltipData = Data() })
Game("refused")
tip.forbidden = true
World(Data())
Game("forbidden")

-- A client that lacks a part keeps the game's tooltip where the game puts it.
for _, method in ipairs({ "GetPrimaryTooltipInfo", "GetAnchorType", "SetAnchorType", "ProcessInfo" }) do
    switch, placement = Boot(nil, method)
    if method ~= "ProcessInfo" then World(Data()) Game("without " .. method) end
    switch.set(false)
    placement.set({ anchor = "TOP", x = 0, y = 10 })
end
Boot(nil, "FadeOut")
World(Data())
Top("without FadeOut")
Boot()
Enum = {}
World(Data())
Game("without the tooltip types")
GameTooltip = nil
local ns = {}
assert(loadfile("DeckCentered_Tooltip/WorldTooltip.lua"))("DeckCentered_Tooltip", ns)
ns.StartWorldTooltip()

locale = "deDE"
switch, placement = Boot()
assert(switch.label == "Welt-Tooltips platzieren" and switch.tooltip:find("Bearbeitungsmodus", 1, true))
assert(placement.tooltip:find("Welt-Tooltip", 1, true))

print("world tooltip placement and settings: ok")
