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
local now, ownerClears, hideClears, cardFade = 0, false, false, nil
function GetTime() return now end
local Frame = {}
local function New(parent, template)
    local f = setmetatable({ parent = parent, template = template, shown = true, scripts = {}, parts = {} },
        { __index = Frame })
    if parent then parent.parts[#parent.parts + 1] = f end
    return f
end
-- Atlases the client lacks.
local missing = {}
C_Texture = { GetAtlasInfo = function(atlas) if not missing[atlas] then return {} end end }
function Frame:SetColorTexture(...) self.solid = { ... } end
function Frame:AddMaskTexture(mask) self.mask = mask end
function Frame:SetVertexColor(r, g, b)
    assert(type(r) == "number" and type(g) == "number" and type(b) == "number", "vertex color")
    self.vertex = { r, g, b }
end
for _, method in ipairs({ "SetFrameStrata", "SetAllPoints", "SetRotation",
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
    assert(self ~= GameTooltip)
    function group:IsPlaying() return self.playing end
    function group:Play() self.playing = not self.rejectPlay end
    function group:Stop() self.playing = false end
    function group:SetLooping(loop) assert(loop == "REPEAT") end
    function group:SetScript(event, handler)
        assert(event == "OnFinished")
        self.onFinished = handler
    end
    function group:Finish()
        assert(self.playing)
        self.playing = false
        self.onFinished(self)
    end
    -- A targeted group suppresses GameTooltip; an untargeted one fades its own frame.
    function group:CreateAnimation(kind)
        assert(kind == "Alpha")
        return {
            SetTarget = function(_, target)
                assert(target == GameTooltip and group.owner ~= target)
                group.suppresses, lastAnimation = true, group
                return not rejectTarget
            end,
            SetFromAlpha = function(_, alpha)
                if not group.suppresses then cardFade = group end
                assert(alpha == (group.suppresses and 0 or 1))
            end,
            SetToAlpha = function(_, alpha) assert(alpha == 0) end,
            SetDuration = function(_, seconds) group.duration = seconds end,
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

-- The core's real placement helper, which the module requires.
local core = {}
assert(loadfile("DeckCentered/ScreenPlacement.lua"))("DeckCentered", core)

local function Boot(saved, reject, noFadeOut)
    frames, timers, rejectTarget = {}, {}, reject
    DeckTooltipDB = saved
    local host = { supportsPlacement = true, ScreenPlacement = core.ScreenPlacement, count = 0 }
    function host:RegisterSettings(spec)
        self.count = self.count + 1
        self.spec = spec
        return true
    end
    DeckCentered = host
    -- The module has no settings page of its own: any use of Settings fails.
    Settings = setmetatable({}, { __index = function(_, key) error("the module used Settings." .. key) end })
    UIParent = New()
    UIParent:SetSize(1280, 800)
    GameTooltip = New(UIParent)
    -- The client may clear the tooltip inside SetOwner, before any post-hook on it.
    function GameTooltip:SetOwner(owner)
        self.owner = owner
        if ownerClears and self.scripts.OnTooltipCleared then self.scripts.OnTooltipCleared(self) end
    end
    if not noFadeOut then function GameTooltip:FadeOut() end end
    -- GameTooltip_OnHide, the frame's own handler, drops the handler info before any hook on OnHide.
    GameTooltip.scripts.OnHide = function(self) self:ClearHandlerInfo() end
    -- The client may also clear the tooltip once it is hidden.
    function GameTooltip:Hide()
        self.shown = false
        if hideClears and self.scripts.OnTooltipCleared then self.scripts.OnTooltipCleared(self) end
        self.scripts.OnHide(self)
    end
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
            if line.color then left:SetTextColor(unpack(line.color)) end
            right:SetText(line.right)
            _G["GameTooltipTextLeft" .. i], _G["GameTooltipTextRight" .. i] = left, right
            self.count = i
        end
        self:Show()
    end
    local ns = {}
    for line in io.lines("DeckCentered_Tooltip/DeckCentered_Tooltip.toc") do
        if line:match("%.lua$") then assert(loadfile("DeckCentered_Tooltip/" .. line))("DeckCentered_Tooltip", ns) end
    end
    local loader = assert(frames[1])
    local function Event(...) loader.scripts.OnEvent(loader, ...) end
    Event("ADDON_LOADED", "DeckCentered_Tooltip")
    assert(host.count == 1 and #host.spec.settings == 2)
    return Event, frames[3], unpack(host.spec.settings)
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
-- Forever's SetWorldCursor on leaving a subject under the default anchor. The
-- native Hide follows when its fade has run.
local function Dismiss()
    now = now + 1
    GameTooltip:SetOwner(UIParent)
    GameTooltip:ClearHandlerInfo()
    if GameTooltip.FadeOut then GameTooltip:FadeOut() end
end
local function Fading(panel, suppressed)
    assert(panel:IsShown() and cardFade:IsPlaying(), "fade the card")
    assert(lastAnimation:IsPlaying() == suppressed, "native suppression")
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

local toc = assert(io.open("DeckCentered_Tooltip/DeckCentered_Tooltip.toc", "r")):read("*a")
assert(toc:find("## Dependencies: DeckCentered", 1, true))
local event, panel, toggle, placement = Boot()
assert(toggle.get() and not ImprovedForever and not Spoken)
assert(DeckCentered.spec.id == "DeckTooltip" and DeckCentered.spec.name == "Tooltip")
assert(toggle.category == "display" and placement.category == "display")
assert(placement.label == DeckCentered.spec.name)
assert(toggle.default == true and toggle.tooltip:find("readable card", 1, true))
assert(placement.parent == "enabled" and placement.tooltip:find("card appears", 1, true))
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
-- Whether the client clears the tooltip inside SetOwner, and once it is hidden.
for _, client in ipairs({ { false, false }, { true, false }, { false, true }, { true, true } }) do
    ownerClears, hideClears = client[1], client[2]
    Inspect(Unit())
    Dismiss()
    assert(panel:IsShown() and lastAnimation:IsPlaying(), string.format(
        "fade the card and keep the native fade hidden (SetOwner clears: %s; card shown: %s, suppressed: %s)",
        tostring(ownerClears), tostring(panel:IsShown()), tostring(lastAnimation:IsPlaying())))
    assert(UnitExists("target"), "the card goes although the target stays selected")
    Fading(panel, true)
    assert(cardFade.duration > 0 and cardFade.duration < 1)

    -- The native fade ends first: the card still finishes.
    GameTooltip:Hide()
    Fading(panel, false)
    cardFade:Finish()
    Native(panel)

    -- The card's fade ends first: the native one stays hidden until its hide.
    Inspect(Unit())
    Dismiss()
    cardFade:Finish()
    assert(not panel:IsShown() and lastAnimation:IsPlaying())
    GameTooltip:Hide()
    Native(panel)

    -- The card still fading after the native hide stops at once on reuse or a settings change.
    local function HiddenFade()
        Inspect(Unit())
        Dismiss()
        GameTooltip:Hide()
        Fading(panel, false)
    end
    HiddenFade()
    GameTooltip:SetOwner(UIParent)
    Native(panel)
    assert(not cardFade:IsPlaying())
    HiddenFade()
    GameTooltip:ProcessInfo({ getterName = "GetUnit", tooltipData = Unit() })
    Native(panel)
    assert(not cardFade:IsPlaying())
    HiddenFade()
    toggle.set(false)
    Native(panel)
    assert(not cardFade:IsPlaying())
    toggle.set(true)

    -- Interruptions of a running fade.
    Inspect(Unit())
    Dismiss()
    Inspect(Object("Chest"))
    Presented(panel)
    assert(not cardFade:IsPlaying() and Find(panel, "text", "Chest"), "new subject at full opacity")
    Dismiss()
    GameTooltip:SetOwner(UIParent)
    Native(panel)
    assert(not cardFade:IsPlaying())
    Inspect(Unit())
    Dismiss()
    GameTooltip:ClearLines()
    Native(panel)
    assert(not cardFade:IsPlaying())
    Inspect(Unit())
    Dismiss()
    GameTooltip:ProcessInfo({ getterName = "GetUnit", tooltipData = Unit() })
    Native(panel)
    assert(not cardFade:IsPlaying())
    Inspect(Unit())
    Dismiss()
    toggle.set(false)
    Native(panel)
    assert(not cardFade:IsPlaying())
    toggle.set(true)
    Native(panel)

    -- Under the cursor and nameplate anchors the game hides without a fade.
    Inspect(Unit())
    now = now + 1
    GameTooltip:SetOwner(UIParent)
    GameTooltip:Hide()
    Native(panel)
    GameTooltip:ClearHandlerInfo()
    GameTooltip:FadeOut()
    Native(panel)

    -- A UI tooltip filled and faded in the same frame revives nothing.
    Inspect(Unit())
    now = now + 1
    GameTooltip:SetOwner(UIParent)
    GameTooltip:ProcessInfo({ getterName = "GetUnit", tooltipData = Unit() })
    GameTooltip:ClearHandlerInfo()
    GameTooltip:FadeOut()
    Native(panel)

    -- An ineligible subject keeps its native fade.
    local ineligible = Object("Chest")
    ineligible.worldLootObjectInventoryType = 1
    Inspect(ineligible)
    Dismiss()
    Native(panel)

    -- A unit frame's later FadeOut, with or without an intervening reuse.
    Inspect(Unit())
    now = now + 1
    GameTooltip:SetOwner(UIParent)
    GameTooltip:ClearHandlerInfo()
    now = now + 1
    GameTooltip:FadeOut()
    Native(panel)

    -- A tooltip that has info again is not a dismissal.
    Inspect(Unit())
    now = now + 1
    GameTooltip:SetOwner(UIParent)
    GameTooltip:FadeOut()
    Native(panel)

    -- A refused animation, either one, leaves neither card nor suppression.
    for _, group in ipairs({ cardFade, lastAnimation }) do
        Inspect(Unit())
        group.rejectPlay = true
        Dismiss()
        Native(panel)
        assert(not cardFade:IsPlaying())
        group.rejectPlay = false
    end
end
ownerClears, hideClears = false, false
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
toggle.set(false)
Native(panel)
Inspect(Object("Chest"))
Native(panel)
event, panel, toggle = Boot(DeckTooltipDB)
Inspect(Object("Chest"))
assert(not toggle.get())
Native(panel)
toggle.set(true)
Presented(panel)
Boot(nil, true)
Inspect(Unit())
assert(GameTooltip:IsShown() and not lastAnimation:IsPlaying())

-- Without FadeOut the card goes as soon as inspection ends.
event, panel = Boot(nil, nil, true)
Inspect(Unit())
Presented(panel)
Dismiss()
Native(panel)

event, panel, toggle, placement = Boot()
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
event, panel, toggle, placement = Boot(DeckTooltipDB)
Inspect(Unit())
assert(panel.point[1] == "TOPRIGHT" and panel.point[4] == -70)
placement.set(nil)
assert(not DeckTooltipDB.placement and panel.point[1] == "TOP" and panel.point[5] == -80)
-- The card's look: design A, "Controller plate", with a round portrait.
local PLATE, BORDER = "gamepad-footer-slot-bg", "gamepad-footer-slot-framefocused"
local RING, LINE = "UI-HUD-UnitFrame-SmallCircle", "UI-World-Quest-golden-line"
local STRIP = "UI-HUD-UnitFrame-Target-PortraitOn-Type"
local function All(region, match, found)
    found = found or {}
    if region.shown and match(region) then found[#found + 1] = region end
    for _, part in ipairs(region.parts) do All(part, match, found) end
    return found
end
local function Art(panel, atlas) return All(panel, function(r) return r.atlas == atlas end) end
local function Solid(panel) return All(panel, function(r) return r.solid end) end
local function Text(panel, value) return Find(panel, "text", value) end
local function Color(r) return table.concat(r.color or {}, ",") end
local WHITE, GOLD = "1,1,1", "1,0.82,0"

event, panel = Boot()
Inspect(Unit())
Presented(panel)
assert(#Art(panel, PLATE) == 1 and #Art(panel, BORDER) == 1 and #Art(panel, LINE) == 1, "plate and line")
assert(#Solid(panel) == 0, "a flat backdrop over the art")
local rings = Art(panel, RING)
table.sort(rings, function(a, b) return a.width > b.width end)
assert(#rings == 2 and rings[1].width == 68 and rings[2].width == 26, "the portrait's ring and the level's")
local portrait = assert(Find(panel, "texture", "target"))
assert(portrait.width == 48 and portrait.mask and portrait.mask.atlas == "CircleMask", "round portrait")
assert(#All(panel, function(r) return r.atlas and (r.atlas:find("squareslot") or r.atlas:find("diamond")) end) == 0)
assert(Text(panel, "Bear").template == "GameFontNormalLarge")
assert(Text(panel, "Bête").template == "GameFontHighlightMedium", "details at 14")
assert(Text(panel, "5").template == "GameFontNormal")
assert(Text(panel, "Bear").point[4] == 86 and panel.width == 230)

-- Objects have no portrait and no strip, only the gold line, and keep their
-- name's color.
local vein = Object("Copper Vein")
vein.lines[1].color = { 1, 0.82, 0 }
Inspect(vein)
Presented(panel)
assert(#Art(panel, RING) == 0 and #Art(panel, STRIP) == 0 and #Art(panel, LINE) == 1)
assert(Color(Text(panel, "Copper Vein")) == GOLD, "object name")
assert(Text(panel, "Copper Vein").point[4] == 22 and panel.width == 190)

-- A level without a portrait keeps the level's ring only.
local portraits = SetPortraitTexture
SetPortraitTexture = function() end
Inspect(Unit())
Presented(panel)
assert(Text(panel, "5").shown and #Art(panel, RING) == 1 and Art(panel, RING)[1].width == 26)
assert(not Find(panel, "texture", "target") and Text(panel, "Bear").point[4] == 86)
SetPortraitTexture = portraits

-- Each picture the client lacks is left out or flattened, and the card reads.
for _, lack in ipairs({ { PLATE }, { BORDER }, { RING }, { LINE }, { STRIP }, { "CircleMask" },
    { PLATE, BORDER, RING, LINE, STRIP, "CircleMask" } }) do
    missing = {}
    for _, atlas in ipairs(lack) do missing[atlas] = true end
    event, panel = Boot()
    Inspect(Unit())
    Presented(panel)
    for _, atlas in ipairs(lack) do assert(#Art(panel, atlas) == 0, atlas) end
    assert(Text(panel, "Bear").shown and Text(panel, "5").shown)
    -- Without the plate or the line a flat color takes its place.
    assert(#Solid(panel) == (missing[PLATE] and 1 or 0) + (missing[LINE] and 1 or 0), lack[1])
    assert(Find(panel, "texture", "target"), lack[1])
end
missing = {}

-- The reaction as the target frame tints it, and the level as that frame colors
-- it: by difficulty only for a unit the player can attack. Each answer may be
-- replaced: a value, the secret, or a function that raises.
local answers
local function Answers(changes)
    answers = { controlled = false, denied = false, reaction = { 0.8, 0.3, 0.22, 1 },
        attackable = true, difficulty = 3, color = { r = 1, g = 0.5, b = 0.25 } }
    for key, value in pairs(changes or {}) do answers[key] = value end
    function UnitPlayerControlled(unit) assert(unit == "target") return answers.controlled end
    function UnitIsTapDenied(unit) assert(unit == "target") return answers.denied end
    function UnitSelectionColor(unit)
        assert(unit == "target")
        return unpack(answers.reaction)
    end
    function UnitCanAttack(attacker, unit)
        assert(attacker == "player" and unit == "target")
        return answers.attackable
    end
    C_PlayerInfo = { GetContentDifficultyCreatureForPlayer = function(unit)
        assert(unit == "target")
        return answers.difficulty
    end }
    -- The game's function has a color for any value, also for none.
    function GetDifficultyColor(difficulty)
        assert(difficulty == answers.difficulty)
        return answers.color
    end
end
local function Shows(strip, level, step)
    local data = Unit()
    data.lines[1].color = { 1, 0.2, 0.2 }
    Inspect(data)
    Presented(panel)
    local strips = Art(panel, STRIP)
    assert(#strips == 2, step .. ": strip")
    for _, texture in ipairs(strips) do
        assert(table.concat(texture.vertex, ",") == strip, step .. ": " .. table.concat(texture.vertex, ","))
    end
    assert(Color(Text(panel, "Bear")) == WHITE, step .. ": name " .. Color(Text(panel, "Bear")))
    assert(Color(Text(panel, "5")) == level, step .. ": level " .. Color(Text(panel, "5")))
end
local HARD = "1,0.5,0.25"

event, panel = Boot()
Answers()
Shows("0.8,0.3,0.22", HARD, "hostile")
Answers({ reaction = { 1, 1, 0, 1 } })
Shows("1,1,0", HARD, "neutral, attackable")
Answers({ attackable = false, reaction = { 0, 1, 0, 1 } })
Shows("0,1,0", GOLD, "friendly")
Answers({ attackable = false, reaction = { 1, 1, 0, 1 } })
Shows("1,1,0", GOLD, "neutral, not attackable")
Answers({ controlled = true, attackable = false, reaction = { 0, 0, 1, 1 } })
Shows("0,0,1", GOLD, "friendly player")
Answers({ denied = true })
Shows("0.5,0.5,0.5", HARD, "tapped")
Answers({ controlled = true, denied = true })
Shows("0.8,0.3,0.22", HARD, "a player's unit is never tapped")
-- An object keeps no strip of the unit before it.
Inspect(Object("Chest"))
assert(#Art(panel, STRIP) == 0)

-- Secret answers leave the strip untinted and the level gold.
-- A real secret passes type(), so a number and a readable color are secret too.
local number, color = 0.125, { r = 1, g = 0.5, b = 0.25 }
local plain = issecretvalue
function issecretvalue(value) return plain(value) or value == number or value == color end
for step, changes in pairs({
    controlled = { controlled = secret }, denied = { denied = secret },
    reaction = { reaction = { secret, secret, secret, 1 } },
    ["a number"] = { reaction = { number, number, number, 1 } },
    ["no reaction"] = { reaction = {} },
}) do
    Answers(changes)
    Shows("1,1,1", HARD, "secret " .. step)
end
-- A secret or missing answer about the level leaves it gold. "false" stands for
-- no answer.
for step, changes in pairs({
    attackable = { attackable = secret }, difficulty = { difficulty = number },
    color = { color = color }, component = { color = { r = secret, g = 1, b = 1 } },
    ["no attackability"] = { attackable = false }, ["no difficulty"] = { difficulty = false },
    ["no color"] = { color = false },
}) do
    Answers(changes)
    if step == "no difficulty" then answers.difficulty = nil end
    Shows("0.8,0.3,0.22", GOLD, step)
end
-- So do functions the client lacks or that raise an error.
for _, name in ipairs({ "UnitSelectionColor", "UnitIsTapDenied", "UnitPlayerControlled",
    "UnitCanAttack", "C_PlayerInfo", "GetContentDifficultyCreatureForPlayer", "GetDifficultyColor" }) do
    local colors = name == "UnitCanAttack" or name:find("Difficulty") or name == "C_PlayerInfo"
    for _, stand in ipairs({ false, function() error("restricted") end }) do
        Answers()
        if name == "GetContentDifficultyCreatureForPlayer" then
            C_PlayerInfo[name] = stand or nil
        elseif name == "C_PlayerInfo" then
            C_PlayerInfo = stand and { GetContentDifficultyCreatureForPlayer = stand } or nil
        else
            _G[name] = stand or nil
        end
        Shows(colors and "0.8,0.3,0.22" or "1,1,1", colors and GOLD or HARD, name)
    end
end

-- A name that wraps takes a taller strip, and the details stay under it and the
-- line.
Answers()
local long = Unit()
long.lines[1].text = string.rep("Bear ", 12)
Inspect(long)
Presented(panel)
local strip = Art(panel, STRIP)[1]
assert(strip.height > 22 and Text(panel, "Bête").point[5] < strip.point[5] - strip.height - 3)
assert(panel.height >= -Text(panel, "Bête").point[5] + 15 + 12)

-- A unit the client gives no token for: an untinted strip and a white name.
local unknown = Unit()
unknown.guid = "nobody"
Inspect(unknown)
Presented(panel)
assert(table.concat(Art(panel, STRIP)[1].vertex, ",") == "1,1,1" and Color(Text(panel, "Bear")) == WHITE)

print("world tooltip card, native fallback and settings: ok")
