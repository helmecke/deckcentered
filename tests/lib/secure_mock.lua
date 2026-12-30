-- A small model of WoW's secure environment for tests; installs globals and
-- returns its controller. Snippets really run, in a restricted environment,
-- and insecure code cannot touch protected frames or bindings in combat.
-- Modelled on Forever's SecureHandlers.lua and RestrictedFrames.lua.

local M = {
    combat = false, secure = 0, pad = true, stick = { x = 0, y = 0 },
    held = {}, saved = {}, named = {}, frames = {}, drivers = {}, overrides = {},
    -- CVars, the writes made to them and names the game refuses to change.
    cvars = { GamePadStickAxisButtons = "0" }, writes = {}, refused = {},
    units = { player = true }, actions = {}, device = 1,
    -- For the party wheel: the group, the target's standing, action slots,
    -- values the game restricts and unit health.
    group = nil, target = {}, slots = {}, secrets = {}, health = {}, maxHealth = {}, dead = {},
    -- Class file names per unit, and how often a region was laid out.
    classes = {}, roles = {}, layouts = 0,
    -- The game's answers about other units, per unit. Unset is the usual answer
    -- (assistable, not attackable, connected, visible, same phase, in range),
    -- "none" stands for nil, and a restricted value stays restricted.
    assist = {}, attack = {}, connected = {}, visible = {}, phase = {}, range = {}, ghost = {},
    -- Casts on a unit which the game refuses; see ActionClick.
    refusals = {},
    -- The spell each unit's range was last asked for.
    asked = {},
}

-- A restricted value: addon code may only pass it on. Truth tests and == on
-- it cannot be trapped here; check issecretvalue first, as in the client.
local hidden = setmetatable({}, { __mode = "k" })
function M.Secret(value)
    local secret = newproxy(true)
    local meta = getmetatable(secret)
    for _, name in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__pow", "__unm", "__lt", "__le",
        "__concat", "__len", "__index", "__newindex", "__call", "__tostring" }) do
        meta[name] = function() error("restricted value used: " .. name) end
    end
    hidden[secret], M.secrets[secret] = value, true
    return secret
end
-- What the game sees behind a value.
function M.Reveal(value)
    if M.secrets[value] then return hidden[value] end
    return value
end

local function noOp() end

local function Answer(switch, unit, usual)
    local value = switch[unit]
    if value == nil then return usual end
    if value == "none" then return nil end
    return value
end

local function Blocked(frame, what)
    if M.combat and M.secure == 0 and (not frame or frame.protected) then
        error("ADDON_ACTION_BLOCKED: " .. what, 3)
    end
end

-- Runs fn with the security level set, restoring it even on an error.
local function At(level, fn, ...)
    local before = M.secure
    M.secure = level
    local results = { pcall(fn, ...) }
    M.secure = before
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2, table.maxn(results))
end

-- What the game itself does: allowed in combat.
function M.Engine(fn, ...) return At(1, fn, ...) end

-- Script handlers are addon code, so they run insecure.
local function Fire(frame, script, ...)
    local handler = frame.scripts[script]
    if handler then At(0, handler, frame, ...) end
end

local env, Handle
-- Compiled snippets by signature and body: tests run the same few thousands of times.
local snippets = {}
local function Compile(signature, body)
    assert(type(body) == "string", "Invalid snippet body")
    local compiled = snippets[signature] or {}
    snippets[signature] = compiled
    if not compiled[body] then
        assert(not body:match("function"), "The function keyword is not permitted")
        assert(not body:match("[{}]"), "Direct table creation is not permitted")
        local define = assert(loadstring("return function(" .. signature .. ") " .. body .. "\nend", body))
        compiled[body] = setfenv(define(), env)
    end
    return compiled[body]
end
local function Run(frame, signature, body, ...)
    return At(M.secure + 1, Compile(signature, body), Handle(frame), ...)
end

function Handle(frame)
    if rawget(frame, "handle") then return frame.handle end
    local function F()
        assert(not M.combat or frame.protected, "Invalid frame handle")
        return frame
    end
    local function Name(name)
        assert(type(name) == "string" and not name:match("^_"), "Invalid attribute name")
        return name
    end
    frame.handle = {
        IsShown = function() return F().shown end,
        IsVisible = function() return F():IsVisible() end,
        Show = function() F():Show() end,
        Hide = function() F():Hide() end,
        GetName = function() return F().name end,
        GetID = function() return F().id end,
        GetAttribute = function(_, name) return F():GetAttribute(Name(name)) end,
        SetAttribute = function(_, name, value)
            local kind = type(value)
            assert(kind == "string" or kind == "number" or kind == "boolean" or kind == "nil",
                "Invalid attribute value")
            F():SetAttribute(Name(name), value)
        end,
        GetFrameRef = function(_, label) return F().refs[label] end,
        SetBindingClick = function(_, priority, key, name, button)
            assert(type(name) == "string" and not name:match(":"), "Invalid click target name")
            SetOverrideBindingClick(F(), priority, key, name, button)
        end,
        ClearBindings = function() ClearOverrideBindings(F()) end,
        ClearBinding = function(_, key)
            local owner = F()
            Blocked(nil, "ClearBinding")
            for index = #M.overrides, 1, -1 do
                local override = M.overrides[index]
                if override.owner == owner and override.key == key then table.remove(M.overrides, index) end
            end
        end,
        RunAttribute = function(_, name, ...) return Run(F(), "self,...", F():GetAttribute(name), ...) end,
    }
    return frame.handle
end

local function Region(frame)
    local region = setmetatable({
        frame = frame, shown = true, text = "",
        SetShown = function(self, shown) self.shown = shown and true or false end,
        Show = function(self) self.shown = true end,
        Hide = function(self) self.shown = false end,
        SetText = function(self, text) self.text = text end,
        SetSize = function(self, width, height)
            M.layouts = M.layouts + 1
            self.width, self.height = width, height
        end,
        SetPoint = function(self, ...)
            M.layouts = M.layouts + 1
            self.point = { ... }
            self.points = rawget(self, "points") or {}
            self.points[(...)] = { ... }
        end,
        SetAllPoints = function(self, other) self.allPoints = other end,
        -- M.textHeights[text] stands for the client's measure; one line is 12.
        GetStringHeight = function(self)
            local height = M.textHeights and M.textHeights[self.text]
            if height == nil then return 12 end
            return height
        end,
        SetWidth = function(self, width) self.width = width end,
        SetMaxLines = function(self, lines) self.maxLines = lines end,
        SetWordWrap = function(self, wrap) self.wordWrap = wrap end,
        GetFont = function(self) return "Fonts\FRIZQT__.TTF", 12, rawget(self, "flags") or "" end,
        SetFont = function(self, _, _, flags) self.flags = flags end,
        SetStartPoint = function(self, ...) self.from = { ... } end,
        SetEndPoint = function(self, ...) self.to = { ... } end,
        SetAtlas = function(self, atlas) self.atlas = atlas end,
        SetColorTexture = function(self, ...) self.color = { ... } end,
        SetTexCoord = function(self, ...) self.coords = { ... } end,
        SetVertexOffset = function(self, vertex, x, y)
            M.layouts = M.layouts + 1
            self.offsets = rawget(self, "offsets") or {}
            self.offsets[vertex] = { x, y }
        end,
        -- M.unloadable[asset] stands for a file the client cannot read: true,
        -- or a function asked at each load.
        SetTexture = function(self, texture)
            local failing = M.unloadable and M.unloadable[texture]
            if failing == true or type(failing) == "function" and failing() then return false end
            self.texture = texture
            return true
        end,
        SetRotation = function(self, radians)
            M.layouts = M.layouts + 1
            self.rotation = radians
        end,
        SetVertexColor = function(self, ...) self.vertexColor = { ... } end,
        AddMaskTexture = function(self, mask)
            self.masks = rawget(self, "masks") or {}
            self.masks[#self.masks + 1] = mask
        end,
        SetDesaturated = function(self, grey) self.desaturated = grey end,
        SetTextColor = function(self, ...) self.textColor = { ... } end,
    }, { __index = function() return noOp end })
    frame.regions[#frame.regions + 1] = region
    return region
end

local Frame = {}
function Frame:IsShown() return self.shown end
function Frame:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Frame:GetName() return self.name end
function Frame:GetID() return self.id end
function Frame:SetID(id) self.id = id end
function Frame:GetFrameLevel()
    return rawget(self, "level") or (self.parent and self.parent:GetFrameLevel() + 1) or 0
end
function Frame:SetFrameLevel(level)
    Blocked(self, "SetFrameLevel")
    self.level = level
end
-- Takes restricted values from addon code.
function Frame:SetAlpha(alpha) self.alpha = alpha end
function Frame:SetMinMaxValues(min, max) self.min, self.max = min, max end
function Frame:SetValue(value) self.value = value end
-- A status bar's fill, which other regions may be anchored to.
function Frame:SetStatusBarTexture(asset)
    self.barTexture = rawget(self, "barTexture") or Region(self)
    self.barTexture.texture = asset
    return true
end
function Frame:GetStatusBarTexture() return rawget(self, "barTexture") end
function Frame:SetOrientation(orientation) self.orientation = orientation end
function Frame:SetReverseFill(reverse) self.reverse = reverse end
function Frame:IsProtected() return self.protected, self.protected end

local function Propagate(frame, script)
    Fire(frame, script)
    for _, child in ipairs(frame.children) do
        if child.shown then Propagate(child, script) end
    end
end
function Frame:Show()
    Blocked(self, "Show")
    if self.shown then return end
    self.shown = true
    if self:IsVisible() then Propagate(self, "OnShow") end
end
function Frame:Hide()
    Blocked(self, "Hide")
    if not self.shown then return end
    local visible = self:IsVisible()
    self.shown = false
    if visible then Propagate(self, "OnHide") end
end
function Frame:SetShown(shown)
    if shown then self:Show() else self:Hide() end
end
function Frame:SetSize(width, height)
    Blocked(self, "SetSize")
    self.width, self.height = width, height
end
function Frame:GetWidth() return self.width end
function Frame:GetHeight() return self.height end
function Frame:SetPoint(...)
    Blocked(self, "SetPoint")
    self.point = { ... }
end
function Frame:ClearAllPoints() Blocked(self, "ClearAllPoints") end
function Frame:SetAllPoints(other)
    Blocked(self, "SetAllPoints")
    self.allPoints = other
end
-- A cooldown frame, which takes no restricted value from addon code.
function Frame:SetCooldown(start, duration)
    assert(not M.secrets[start] and not M.secrets[duration], "restricted cooldown")
    self.cooldown = { start, duration }
end
function Frame:Clear() self.cooldown = nil end
function Frame:SetScale(scale)
    Blocked(self, "SetScale")
    self.scale = scale
end
function Frame:RegisterForClicks(...)
    self.clicks = {}
    for _, click in ipairs({ ... }) do self.clicks[click] = true end
end
function Frame:GetAttribute(name) return self.attributes[name:lower()] end
function Frame:SetAttribute(name, value)
    Blocked(self, "SetAttribute")
    name = name:lower()
    self.attributes[name] = value
    local state = self.template:find("SecureHandlerStateTemplate") and name:match("^state%-(.+)")
    local body = state and self.attributes["_onstate-" .. state]
    if body then Run(self, "self,stateid,newstate", body, state, value) end
    Fire(self, "OnAttributeChanged", name, value)
end
function Frame:RegisterEvent(event) self.events[event] = true end
function Frame:UnregisterEvent(event) self.events[event] = nil end
function Frame:SetScript(script, handler) self.scripts[script] = handler end
function Frame:GetScript(script) return self.scripts[script] end
function Frame:HookScript(script, hook)
    local handler = self.scripts[script]
    self.scripts[script] = function(...)
        if handler then handler(...) end
        hook(...)
    end
end
function Frame:CreateFontString() return Region(self) end
function Frame:CreateTexture() return Region(self) end
function Frame:CreateMaskTexture() return Region(self) end
function Frame:CreateLine() return Region(self) end
function SetPortraitTexture(texture, unit) texture.portrait = unit end
function UnitExists(unit) return M.units[unit] or false end
function UnitHealth(unit) return M.health[unit] or 100 end
function UnitHealthMax(unit) return M.maxHealth[unit] or 100 end
function UnitIsDeadOrGhost(unit) return M.dead[unit] or M.ghost[unit] or false end
function UnitIsGhost(unit) return M.ghost[unit] or false end
function UnitCanAssist(player, unit)
    assert(player == "player")
    return Answer(M.assist, unit, true)
end
function UnitCanAttack(player, unit)
    assert(player == "player")
    return Answer(M.attack, unit, false)
end
function UnitIsConnected(unit) return Answer(M.connected, unit, true) end
function UnitIsVisible(unit) return Answer(M.visible, unit, true) end
function UnitPhaseReason(unit) return Answer(M.phase, unit, nil) end
-- M.untextured[id] stands for a spell the client has no texture for.
C_Spell = { GetSpellName = function(id)
        if not (M.unnamed and M.unnamed[id]) then return "Spell " .. id end
    end,
    GetSpellTexture = function(id)
        if not (M.untextured and M.untextured[id]) then return 100000 + id end
    end,
    IsSpellInRange = function(spell, unit)
        M.asked[unit] = spell
        return Answer(M.range, unit, true)
    end }
function issecretvalue(value) return M.secrets[value] == true end
-- A curve's result for the health percentage (0 to 1), restricted when the
-- health is. Only step curves: a point's value holds until the next point.
C_CurveUtil = { CreateCurve = function()
    local curve = { points = {} }
    function curve:SetType(kind) self.type = kind end
    function curve:AddPoint(x, y)
        assert(#self.points == 0 or x > self.points[#self.points][1], "points out of order")
        self.points[#self.points + 1] = { x, y }
    end
    return curve
end }
function UnitHealthPercent(unit, usePredicted, curve)
    assert(usePredicted ~= nil and curve.type == Enum.LuaCurveType.Step, "Unmodelled health percent")
    local health, max = M.health[unit] or 100, M.maxHealth[unit] or 100
    local percent = M.Reveal(health) / M.Reveal(max)
    local value = curve.points[1][2]
    for _, point in ipairs(curve.points) do
        if percent >= point[1] then value = point[2] end
    end
    if M.secrets[health] or M.secrets[max] then return M.Secret(value) end
    return value
end
-- May return nothing, or restricted values.
local CLASSES = { ROGUE = { "Rogue", 4, 1, 0.96, 0.41 }, DRUID = { "Druid", 11, 1, 0.49, 0.04 },
    MAGE = { "Mage", 8, 0.25, 0.78, 0.92 }, PRIEST = { "Priest", 5, 1, 1, 1 },
    WARRIOR = { "Warrior", 1, 0.78, 0.61, 0.43 } }
function UnitClass(unit)
    local class = M.classes[unit]
    if not class then return end
    if M.secrets[class] then return class, class, class end
    return CLASSES[class] and CLASSES[class][1] or class, class, CLASSES[class] and CLASSES[class][2] or 0
end
-- M.roles[unit] is an Enum.LFGRole or restricted; -1 is the game's "no role".
function UnitGroupRolesAssignedEnum(unit) return M.roles[unit] or -1 end
C_ClassColor = { GetClassColor = function(class)
    assert(not M.secrets[class], "restricted class looked up")
    local color = CLASSES[class]
    if color then return { r = color[3], g = color[4], b = color[5] } end
end }

-- Forever's SecureActionButton_OnClick for the action types the wheel uses,
-- acting on release as useOnKeyDown = false asks. Actions are recorded.
local function ActionClick(self, button, down)
    local get = function(name) return self:GetAttribute(name) end
    assert(get("useOnKeyDown") == false, "Unmodelled key-down action")
    if down then return end
    local kind, unit = get("type"), get("unit")
    if not kind or (unit and not M.units[unit]) then return end
    local value
    if kind == "spell" then value = get("spell")
    elseif kind == "item" then value = get("item")
    elseif kind == "macro" then value = get("macrotext")
    else assert(kind == "target", "Unmodelled action " .. kind) end
    -- Assumed, not observed: a spell on a drawn unit that is only out of range
    -- gets the game's out-of-range error and casts nothing, on nobody. Ritual
    -- of Summoning (698) needs no range.
    if kind == "spell" and value ~= 698 and unit and unit ~= "player"
        and M.Reveal(Answer(M.visible, unit, true)) and M.Reveal(Answer(M.range, unit, true)) == false then
        M.refusals[#M.refusals + 1] = { value = value, unit = unit }
        return
    end
    M.actions[#M.actions + 1] = { kind = kind, value = value, unit = unit }
end

function CreateFrame(_, name, parent, template)
    template = template or ""
    local frame = {
        name = name, parent = parent or false, template = template, shown = true,
        protected = template:find("Secure") ~= nil, clicks = { LeftButtonUp = true }, id = 0,
        scripts = {}, events = {}, attributes = {}, refs = {}, regions = {}, children = {},
    }
    for key, method in pairs(Frame) do frame[key] = method end
    if template:find("BasicFrameTemplate") then frame.TitleText = Region(frame) end
    setmetatable(frame, { __index = function() return noOp end })
    if parent then parent.children[#parent.children + 1] = frame end
    if template:find("SecureHandlerClickTemplate") then
        frame.scripts.OnClick = function(self, button, down)
            local body = self:GetAttribute("_onclick")
            if body then Run(self, "self,button,down", body, button, down) end
        end
    end
    if template:find("SecureActionButtonTemplate") then frame.scripts.OnClick = ActionClick end
    M.frames[#M.frames + 1] = frame
    if name then M.named[name], _G[name] = frame, frame end
    return frame
end

function SecureHandlerSetFrameRef(frame, label, target)
    Blocked(nil, "SecureHandlerSetFrameRef")
    frame.refs[label] = Handle(target)
end

function SecureHandlerExecute(frame, body)
    Blocked(nil, "SecureHandlerExecute")
    assert(frame.protected, "Header frame must be explicitly protected")
    Run(frame, "self", body)
end

local signatures = { OnClick = "self,button,down", OnShow = "self", OnHide = "self",
    OnDragStart = "self,button,kind,value,..." }
function SecureHandlerWrapScript(frame, script, header, body)
    Blocked(nil, "SecureHandlerWrapScript")
    assert(header.protected, "Header frame must be explicitly protected")
    local signature = assert(signatures[script], "Unmodelled wrap")
    local handler = frame.scripts[script]
    frame.scripts[script] = function(self, button, down, ...)
        if not M.combat or self.protected then
            local replaced
            -- A wrap's "control" is its header.
            local outer = env.control
            env.control = Handle(header)
            if script == "OnClick" then
                replaced = At(M.secure, Run, self, signature, body, button, down)
            else
                Run(self, signature, body)
            end
            env.control = outer
            if replaced == false then return end
            button = replaced or button
        end
        if handler then At(0, handler, self, button, down, ...) end
    end
end

-- Like SecureStateDriver.lua, a driver writes its value whenever the frame's
-- attribute differs from it: at once, and then five times a second.
local function Resolve(driver)
    local value = driver.rule
    if driver.rule == "[combat] combat; normal" then value = M.combat and "combat" or "normal" end
    if driver.frame:GetAttribute(driver.attribute) ~= value then
        M.Engine(driver.frame.SetAttribute, driver.frame, driver.attribute, value)
    end
end
function RegisterAttributeDriver(frame, attribute, rule)
    Blocked(nil, "RegisterAttributeDriver")
    assert(rule == "[combat] combat; normal" or not rule:find("[%[;]"), "Unmodelled driver")
    local driver = { frame = frame, attribute = attribute, rule = rule }
    M.drivers[#M.drivers + 1] = driver
    Resolve(driver)
end
function M.Tick()
    for _, driver in ipairs(M.drivers) do Resolve(driver) end
end

-- Bindings: a priority override stack per key, above the saved bindings.
function SetOverrideBindingClick(owner, _, key, name, button)
    Blocked(nil, "SetOverrideBindingClick")
    assert(M.named[name], "unknown click target " .. name)
    M.overrides[#M.overrides + 1] = { owner = owner, key = key,
        action = "CLICK " .. name .. ":" .. (button or "LeftButton") }
end
function ClearOverrideBindings(owner)
    Blocked(nil, "ClearOverrideBindings")
    for index = #M.overrides, 1, -1 do
        if M.overrides[index].owner == owner then table.remove(M.overrides, index) end
    end
end
function M.Override(key)
    for index = #M.overrides, 1, -1 do
        if M.overrides[index].key == key then return M.overrides[index].action end
    end
end
function GetBindingAction(key) return M.Override(key) or M.saved[key] or "" end
function GetBindingKey(command)
    local keys = {}
    for key, action in pairs(M.saved) do
        if action == command then keys[#keys + 1] = key end
    end
    table.sort(keys)
    return unpack(keys)
end

function M.Click(name, button, down)
    local frame = assert(M.named[name], name)
    Fire(frame, "OnClick", button or "LeftButton", down or false)
    Fire(frame, "PostClick", button or "LeftButton", down or false)
end
-- A crossbar macro's "/click name Macro": one synthetic up click.
function M.Macro(name) M.Click(name, "Macro", false) end

local function KeyClick(key, down)
    -- A shown frame that takes pad buttons and does not pass them on keeps
    -- them from everything below it; one that passes them on only sees them.
    local script = down and "OnGamePadButtonDown" or "OnGamePadButtonUp"
    local passing = {}
    for _, frame in ipairs(M.frames) do
        if frame:IsVisible() and frame.scripts[script] then
            if rawget(frame, "captures") then return Fire(frame, script, key) end
            passing[#passing + 1] = frame
        end
    end
    for _, frame in ipairs(passing) do Fire(frame, script, key) end
    local name, button = GetBindingAction(key):match("^CLICK (.-):(.+)$")
    local frame = name and M.named[name]
    if not frame then return end
    local edge = down and "Down" or "Up"
    if frame.clicks["Any" .. edge] or frame.clicks[button .. edge] then M.Click(name, button, down) end
end
-- Stick directions are keys only while the stick-as-buttons setting is on.
local function IsKey(key)
    return not key:match("^PADRSTICK%u%u") or M.cvars.GamePadStickAxisButtons == "1"
end
-- A key's release goes where its binding points by then.
function M.Press(key)
    M.held[key] = true
    if IsKey(key) then KeyClick(key, true) end
end
function M.Release(key)
    M.held[key] = nil
    if IsKey(key) then KeyClick(key, false) end
end
function M.Tap(key)
    M.Press(key)
    M.Release(key)
end

function M.Event(event, ...)
    for _, frame in ipairs(M.frames) do
        if frame.events[event] then Fire(frame, "OnEvent", event, ...) end
    end
end
function M.Update(elapsed)
    M.Tick()
    for _, frame in ipairs(M.frames) do
        if frame:IsVisible() then Fire(frame, "OnUpdate", elapsed or 0.02) end
    end
end
function M.SetCombat(combat)
    if combat then M.Event("PLAYER_REGEN_DISABLED") end
    M.combat = combat
    M.Tick()
    if not combat then M.Event("PLAYER_REGEN_ENABLED") end
end

local buttons = { PAD1 = 0, PAD2 = 1, PADBACK = 4, PADFORWARD = 6, PAD6 = 5, PADLSHOULDER = 8, PADRSHOULDER = 9 }
local sticks = { "Movement", "Camera" }
local function PadState(device)
    if not M.pad or (device and device ~= 1) then return end
    local pressed = {}
    for key, index in pairs(buttons) do pressed[index + 1] = M.held[key] and true or false end
    return { stickCount = 2, buttons = pressed,
        sticks = { { x = 0, y = 0 }, { x = M.stick.x, y = M.stick.y } } }
end

env = {
    ipairs = ipairs, pairs = pairs, select = select, tonumber = tonumber, tostring = tostring,
    math = math, string = string,
    newtable = function(...) return { ... } end,
    GetGamePadState = PadState,
    IsGamePadEnabled = function() return M.pad end,
    GetBindingKey = GetBindingKey,
    UnitExists = function(unit) return M.units[unit] or false end,
    -- The pet's fight counts here, but not for the [combat] condition.
    PlayerInCombat = function() return M.combat or M.petCombat or false end,
    SecureCmdOptionParse = function(options)
        assert(options == "[combat] 1", "Unmodelled condition " .. options)
        if M.combat then return "1" end
    end,
    PlayerInGroup = function() return M.group end,
    PlayerCanAttack = function(unit)
        if unit == "target" then return M.target.attackable or false end
        return M.Reveal(Answer(M.attack, unit, false)) or false
    end,
    -- Snippets run securely and see what restricted values stand for.
    PlayerCanAssist = function(unit) return M.Reveal(Answer(M.assist, unit, true)) or false end,
    UnitIsDead = function(unit) return M.Reveal(M.dead[unit]) or false end,
    UnitIsGhost = function(unit) return M.Reveal(M.ghost[unit]) or false end,
    -- The player, the party and their pets count; "target" is whoever the
    -- test says it is.
    UnitPlayerOrPetInParty = function(unit)
        if unit == "target" then unit = M.target.unit end
        return unit == "player" or (unit and unit:match("^party%a*%d$") and true) or false
    end,
    GetActionInfo = function(slot)
        local action = M.slots[slot]
        if action then return action[1], action[2], action[3] end
    end,
}

C_GamePad = {
    IsEnabled = function() return M.pad end,
    GetAllDeviceIDs = function() return M.pad and { 1 } or {} end,
    GetActiveDeviceID = function() return M.device end,
    GetDeviceMappedState = PadState,
    StickIndexToConfigName = function(index) return sticks[index + 1] end,
    ButtonBindingToIndex = function(key) return buttons[key] end,
}
C_CVar = {
    GetCVar = function(name) return M.cvars[name] end,
    SetCVar = function(name, value)
        if M.refused[name] then return end
        M.cvars[name] = value
        M.writes[#M.writes + 1] = name .. "=" .. value
        return true
    end,
}
Enum = { BindingContext = { GamepadModeInGameCore = 9 }, LuaCurveType = { Step = 1 },
    LFGRole = { Tank = 0, Healer = 1, Damage = 2 } }
function InCombatLockdown() return M.combat end
function IsKeyDown(key) return M.held[key] or false end

assert(loadfile("tests/lib/item_mock.lua"))()(M)

return M
