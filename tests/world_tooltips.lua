-- Run from the repository root with Lua 5.1.
local secret = {}
function issecretvalue(value) return value == secret end
function GetLocale() return "enUS" end
LEVEL = "Niveau"
Enum = {
    TooltipDataType = { Unit = 2, Object = 4, Spell = 1 },
    TooltipDataLineType = { None = 0, Blank = 1, NestedBlock = 19, Separator = 23,
        ErrorLine = 41, DisabledLine = 42, UsageRequirement = 43, UnitLevel = 47 },
}

local frames, timers, rejectTarget, lastAnimation
local Frame = {}
local function New(parent, template)
    local f = setmetatable({ parent = parent, template = template, shown = true, scripts = {}, parts = {} },
        { __index = Frame })
    if parent then parent.parts[#parent.parts + 1] = f end
    return f
end
for _, method in ipairs({ "SetFrameStrata", "SetAllPoints", "SetColorTexture", "SetRotation", "AddMaskTexture",
    "SetJustifyH", "SetWordWrap", "SetNonSpaceWrap", "SetShadowColor", "SetShadowOffset", "SetTexCoord",
    "SetDrawLayer", "RegisterEvent" }) do
    Frame[method] = function() end
end
function Frame:SetAtlas(atlas) self.atlas = atlas end
function Frame:GetSize() return self.width, self.height end
function Frame:GetEffectiveScale() return 1 end
function Frame:SetSize(w, h) self.width, self.height = w, h end
function Frame:SetWidth(w) self.width = w end
function Frame:SetHeight(h) self.height = h end
function Frame:SetPoint(...) self.point = { ... } end
function Frame:ClearAllPoints() self.point = nil end
function Frame:EnableMouse(enabled) self.mouse = enabled end
function Frame:IsShown() return self.shown end
function Frame:IsForbidden() return false end
function Frame:SetShown(shown) self.shown = shown end
function Frame:Show() self.shown = true end
function Frame:Hide()
    self.shown = false
    if self.scripts.OnHide then self.scripts.OnHide(self) end
end
function Frame:SetScript(event, handler) self.scripts[event] = handler end
function Frame:HookScript(event, handler)
    local original = self.scripts[event]
    self.scripts[event] = function(...)
        if original then original(...) end
        handler(...)
    end
end
function Frame:SetTexture(texture) self.texture = texture end
function Frame:GetTexture() return self.texture end
function Frame:CreateTexture() return New(self) end
function Frame:CreateMaskTexture() return New(self) end
function Frame:CreateFontString(_, _, template) return New(self, template) end
function Frame:SetText(text) self.text = text end
function Frame:GetText() return self.text end
function Frame:SetTextColor(...) self.color = { ... } end
function Frame:GetTextColor() return unpack(self.color or { 1, 1, 1 }) end
function Frame:GetUnboundedStringWidth() return #self.text * 7 end
function Frame:GetStringHeight() return 15 * math.max(1, math.ceil(#self.text * 7 / self.width)) end
function Frame:IsTruncated() return self.width < 7 end
function Frame:CreateAnimationGroup()
    local group = { owner = self, playing = false }
    lastAnimation = group
    function group:IsPlaying() return self.playing end
    function group:Play() self.playing = not self.rejectPlay end
    function group:Stop() self.playing = false end
    function group:SetLooping(loop) assert(loop == "REPEAT") end
    function group:CreateAnimation(kind)
        assert(kind == "Alpha")
        return {
            SetTarget = function(_, target)
                assert(target == GameTooltip and group.owner ~= target)
                return not rejectTarget
            end,
            SetFromAlpha = function(_, alpha) assert(alpha == 0) end,
            SetToAlpha = function(_, alpha) assert(alpha == 0) end,
            SetDuration = function() end,
        }
    end
    return group
end
function CreateFrame(_, _, parent)
    local f = New(parent)
    frames[#frames + 1] = f
    return f
end
function hooksecurefunc(object, method, handler)
    local original = assert(object[method], method)
    object[method] = function(...)
        original(...)
        handler(...)
    end
end
C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
local function FlushTimers()
    for _, callback in ipairs(timers) do callback() end
    timers = {}
end
function UnitTokenFromGUID(guid) return guid == "bear" and "target" or nil end
function UnitExists(token) return token == "target" end
function UnitLevel() return 5 end
function SetPortraitTexture(texture, token) texture:SetTexture(token) end

local function Boot(saved, host, reject)
    frames, timers, rejectTarget = {}, {}, reject
    DeckTooltipDB, DeckCentered = saved, host
    UIParent = New()
    UIParent:SetSize(1280, 800)
    GameTooltip = New(UIParent)
    function GameTooltip:SetOwner(owner) self.owner = owner end
    function GameTooltip:NumLines() return self.count end
    function GameTooltip:GetPrimaryTooltipInfo() return self.info end
    function GameTooltip:ClearHandlerInfo() self.info = nil end
    function GameTooltip:ClearLines()
        self.count = 0
        if self.scripts.OnTooltipCleared then self.scripts.OnTooltipCleared(self) end
    end
    function GameTooltip:ProcessInfo(info)
        self:ClearLines()
        self.info = info
        for i, line in ipairs(info.tooltipData.lines) do
            local left, right = New(), New()
            left:SetText(line.text)
            right:SetText(line.right)
            _G["GameTooltipTextLeft" .. i], _G["GameTooltipTextRight" .. i] = left, right
            self.count = i
        end
        self:Show()
    end
    local native = {}
    Settings = {
        RegisterVerticalLayoutCategory = function(name) assert(name == "DeckTooltip"); return name end,
        RegisterAddOnSetting = function(category, variable, key, db, kind, _, default)
            assert(category == "DeckTooltip" and variable == "DeckTooltipEnabled" and kind == "boolean" and default)
            assert(key == "enabled" and db == DeckTooltipDB)
            native.get = function() return db[key] end
            native.set = function(value)
                db[key] = value
                native.changed()
            end
            function native:SetValue(value) self.set(value) end
            function native:SetValueChangedCallback(callback) self.changed = callback end
            return native
        end,
        CreateCheckbox = function(_, setting) assert(setting == native) end,
        RegisterAddOnCategory = function() native.registered = true end,
    }
    local ns = {}
    for line in io.lines("DeckCentered_Tooltip/DeckCentered_Tooltip.toc") do
        if line:match("%.lua$") then assert(loadfile("DeckCentered_Tooltip/" .. line))("DeckCentered_Tooltip", ns) end
    end
    local loader = assert(frames[1])
    local function Event(...) loader.scripts.OnEvent(loader, ...) end
    Event("ADDON_LOADED", "DeckCentered_Tooltip")
    return Event, frames[3], native
end

local function Unit()
    return { type = 2, guid = "bear", lines = {
        { type = 0, text = "Bear" },
        { type = 47, lineIndex = 2, text = "Niveau 5 Bête" },
    } }
end
local function Object(name)
    return { type = 4, lines = { { type = 0, text = name }, { type = 0, text = "Detail", right = "10" } } }
end
local function Inspect(data)
    GameTooltip:SetOwner(UIParent)
    GameTooltip:ProcessInfo({ getterName = "GetWorldCursor", tooltipData = data })
end
local function Find(region, key, value)
    if region[key] == value then return region end
    for _, part in ipairs(region.parts) do
        local found = Find(part, key, value)
        if found then return found end
    end
end
local function Presented(panel)
    assert(panel:IsShown() and lastAnimation:IsPlaying(), "show card and suppress native")
end
local function Native(panel)
    assert(not panel:IsShown() and not lastAnimation:IsPlaying(), "clear card and release native")
end

local event, panel, native = Boot()
assert(native.registered and native.get() and not DeckCentered and not ImprovedForever and not Spoken)
Inspect(Unit())
Presented(panel)
assert(panel.mouse == false and panel.point[1] == "TOP" and panel.point[5] == -80)
assert(Find(panel, "text", "Bear").template == "GameFontNormalLarge")
assert(Find(panel, "text", "Bête") and Find(panel, "text", "5") and Find(panel, "texture", "target"))
Inspect(Object("Chest"))
Presented(panel)
assert(Find(panel, "text", "Chest") and Find(panel, "text", "10"))
assert(not Find(panel, "text", "5") and not Find(panel, "texture", "target"))
-- Native data rebuild uses ProcessInfo without setting the owner again.
GameTooltip:ProcessInfo({ getterName = "GetWorldCursor", tooltipData = Unit() })
Presented(panel)
GameTooltip:ClearHandlerInfo()
Native(panel)
assert(GameTooltip:IsShown() and UnitExists("target"), "native fade may continue with target selected")
Inspect(Unit())
GameTooltip:Hide()
Native(panel)
Inspect(Unit())
GameTooltip:ProcessInfo({ getterName = "GetUnit", tooltipData = Unit() })
Native(panel)
assert(GameTooltip.owner == UIParent and GameTooltip:IsShown())
Inspect(Unit())
GameTooltip:SetOwner(UIParent)
Native(panel)
Inspect(Unit())
Inspect(Object(secret))
Native(panel)
Inspect(Unit())
local prompt = Object("Chest")
prompt.worldLootObjectInventoryType = 1
Inspect(prompt)
Native(panel)
Inspect(Object("|A:interact:20:20|a Chest"))
Native(panel)
Inspect(Object(string.rep("Öffnen ", 10)))
Presented(panel)
Inspect(Object(string.rep("Öffnen ", 1000)))
Native(panel)
lastAnimation.rejectPlay = true
Inspect(Unit())
Native(panel)
lastAnimation.rejectPlay = false
Inspect(Unit())
native.set(false)
Native(panel)
Inspect(Object("Chest"))
Native(panel)
event, panel, native = Boot(DeckTooltipDB)
Inspect(Object("Chest"))
assert(not native.get())
Native(panel)
native.set(true)
Presented(panel)
Boot(nil, nil, true)
Inspect(Unit())
assert(GameTooltip:IsShown() and not lastAnimation:IsPlaying())

local function Host(placement)
    local host = { supportsPlacement = placement, count = 0 }
    function host:RegisterSettings(spec)
        self.count = self.count + 1
        self.spec = spec
        return true
    end
    return host
end
local host = Host(true)
event, panel, native = Boot(nil, host)
assert(host.count == 1 and #host.spec.settings == 2)
local toggle, placement = unpack(host.spec.settings)
assert(host.spec.id == "DeckTooltip" and host.spec.name == "DeckCentered: Tooltip")
assert(placement.label == host.spec.name)
assert(toggle.category == "display" and placement.category == "display")
Inspect(Unit())
placement.set({ anchor = "TOPRIGHT", x = 70, y = 55 })
assert(panel.point[1] == "TOPRIGHT" and panel.point[4] == -70 and panel.point[5] == -55)
UIParent:SetSize(201, 140)
event("DISPLAY_SIZE_CHANGED")
FlushTimers()
Presented(panel)
assert(panel.point[4] > -70 and placement.get().x == 70)
UIParent:SetSize(1280, 800)
event("UI_SCALE_CHANGED")
FlushTimers()
assert(panel.point[4] == -70)
toggle.set(false)
Native(panel)
assert(not native.get())
native.set(true)
assert(toggle.get())
Presented(panel)
event, panel = Boot(DeckTooltipDB)
Inspect(Unit())
assert(panel.point[1] == "TOPRIGHT" and panel.point[4] == -70)
DeckCentered = Host(true)
event("ADDON_LOADED", "DeckCentered")
assert(not DeckCentered.spec)
FlushTimers()
event("ADDON_LOADED", "DeckCentered")
FlushTimers()
assert(DeckCentered.count == 1 and #DeckCentered.spec.settings == 2)
DeckCentered.spec.settings[2].set(nil)
assert(not DeckTooltipDB.placement and panel.point[1] == "TOP" and panel.point[5] == -80)
host = Host(false)
Boot(nil, host)
assert(host.count == 1 and #host.spec.settings == 1)
print("world tooltip card, native fallback and optional settings: ok")
