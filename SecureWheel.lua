-- Combat-safe wheels. A protected ring that restricted snippets open, page and
-- close, in and out of combat. Addon code writes its attributes outside combat
-- and mirrors its state to draw it.
-- Adapted from ImprovedForever_Wheel 0.13.7, Ring.lua (markg).
-- See IMPROVEDFOREVER-MIT.txt and DEVELOPMENT.md for source lineage.
local _, ns = ...

local KINDS = { activate = true, spell = true, item = true, macro = true, unit = true }
local SLOTS_PER_PAGE = 8
-- Makes the game send stick directions as keys, which snippets can bind.
local AXIS = "GamePadStickAxisButtons"

local wheels, order = {}, {}  -- by ID, and by the number the attributes use
local visual

local ring = CreateFrame("Frame", "DeckCenteredSecureRing", UIParent, "SecureHandlerBaseTemplate")
ring:SetSize(1, 1)
ring:SetPoint("CENTER")
ring:Hide()

-- Take B and, with more than one page, the shoulders. A button still held
-- stays with gameplay until a later run finds it released, so gameplay gets
-- its release too. The launcher's own keys keep their binding.
ring:SetAttribute("take", [[
    if not self:IsShown() then return end
    local state = GetGamePadState()
    local buttons = state and state.buttons
    local first, second = GetBindingKey(self:GetAttribute("command"))
    local pages = self:GetAttribute("w" .. self:GetAttribute("active") .. "-pages")
    local waiting
    for index = 1, 3 do
        local key = self:GetAttribute("key" .. index)
        if key ~= first and key ~= second and (index == 3 or pages > 1)
            and not self:GetAttribute("bound" .. index) then
            local button = self:GetAttribute("button" .. index)
            if buttons and button and buttons[button] then
                waiting = true
            else
                if index == 3 then
                    self:SetBindingClick(true, key, "DeckCenteredWheelClose", "LeftButton")
                else
                    self:SetBindingClick(true, key, "DeckCenteredWheelPage", index == 1 and "previous" or "next")
                end
                self:SetAttribute("bound" .. index, true)
            end
        end
    end
    self:SetAttribute("waiting", waiting)
]])

-- A launcher acts on a key's press, and on the one up click of a macro's
-- "/click <name> Macro".
local LAUNCH = [[
    if button == "Macro" then
        if down then return end
    elseif not down then
        return
    end
    local ring = self:GetFrameRef("ring")
    local wheel = self:GetAttribute("wheel")
    if ring:IsShown() and ring:GetAttribute("active") == wheel then
        ring:Hide()
        return
    end
    local state = IsGamePadEnabled() and GetGamePadState()
    local stick = ring:GetAttribute("stick")
    if not (stick and state and state.sticks and state.sticks[stick]) then return end
    ring:Hide()
    ring:SetAttribute("active", wheel)
    ring:SetAttribute("page", 1)
    ring:SetAttribute("command", self:GetAttribute("command"))
    ring:Show()
    -- With the UI hidden, never leave a wheel to appear later.
    if not ring:IsVisible() then ring:Hide() end
]]

local function SecureButton(name, snippet, ...)
    local button = CreateFrame("Button", name, UIParent, "SecureHandlerClickTemplate")
    button:SetSize(1, 1)
    button:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -20, 20)
    button:RegisterForClicks(...)
    button:SetAttribute("_onclick", snippet)
    SecureHandlerSetFrameRef(button, "ring", ring)
    return button
end

SecureButton("DeckCenteredWheelClose", [[
    self:GetFrameRef("ring"):Hide()
]], "AnyDown")

SecureButton("DeckCenteredWheelPage", [[
    local ring = self:GetFrameRef("ring")
    if not ring:IsShown() then return end
    ring:RunAttribute("take")
    local pages = ring:GetAttribute("w" .. ring:GetAttribute("active") .. "-pages")
    local step = button == "previous" and -1 or 1
    ring:SetAttribute("page", (ring:GetAttribute("page") - 1 + step) % pages + 1)
]], "AnyDown")

-- The previous value is saved before a change, so a reload or a crash with a
-- wheel open can be repaired at the next login.
local function SetAxis(value)
    pcall(C_CVar.SetCVar, AXIS, value)
    return C_CVar.GetCVar(AXIS) == value
end

local function SwitchAxis(value)
    local current = C_CVar.GetCVar(AXIS)
    if current == value then return end
    if DeckCenteredDB.stickSetting == nil then DeckCenteredDB.stickSetting = current end
    SetAxis(value)
    if C_CVar.GetCVar(AXIS) == DeckCenteredDB.stickSetting then DeckCenteredDB.stickSetting = nil end
end

local function RestoreAxis()
    local saved = DeckCenteredDB and DeckCenteredDB.stickSetting
    if saved and (C_CVar.GetCVar(AXIS) == saved or SetAxis(saved)) then
        DeckCenteredDB.stickSetting = nil
    end
end

local function Render()
    local wheel = order[ring:GetAttribute("active")]
    local function Prompt(index, fallback)
        return ring:GetAttribute("bound" .. index)
            and ns.WheelGlyph(ring:GetAttribute("key" .. index), fallback)
    end
    local close = Prompt(3, "B")
    if close then
        close = close .. ns.labels.close
    else
        close = GetBindingKey(wheel.command) and ns.labels.wheelLauncherClose or ""
    end
    visual.render(wheel.data, ring:GetAttribute("page"), Prompt(1, "LB"), Prompt(2, "RB"), close)
end

local function CreateVisual()
    visual = ns.CreateWheelRing()
    -- Only a snippet can take a released button in combat. Outside it, do not
    -- wait for the next press.
    local elapsed = 0
    visual.frame:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed < 0.016 then return end
        elapsed = 0
        if ring:GetAttribute("waiting") and not InCombatLockdown() then
            SecureHandlerExecute(ring, [[ self:RunAttribute("take") ]])
        end
    end)
end

SecureHandlerWrapScript(ring, "OnShow", ring, [[
    self:RunAttribute("take")
]])
SecureHandlerWrapScript(ring, "OnHide", ring, [[
    -- Hidden with its parent, the ring must not come back with it.
    self:Hide()
    self:ClearBindings()
    self:SetAttribute("waiting", nil)
    for index = 1, 3 do
        self:SetAttribute("bound" .. index, nil)
    end
]])

-- Draw from addon code, hooked after the wraps so both stay. In combat these
-- hooks cannot touch the protected ring.
ring:HookScript("OnShow", function()
    if ns.WheelInputTaken() then
        if not InCombatLockdown() then ring:Hide() end
        return
    end
    ns.ClaimInput("securewheel")
    SwitchAxis("1")
    visual.fit()
    Render()
    visual.frame:Show()
end)
ring:HookScript("OnHide", function()
    if visual then visual.frame:Hide() end
    RestoreAxis()
end)
ring:HookScript("OnAttributeChanged", function(_, name)
    if (name == "page" or name:match("^bound")) and visual and visual.frame:IsShown() and ring:IsShown() then
        Render()
    end
end)

ns.AddSurface("securewheel", function() return ring:IsShown() end, function()
    if not InCombatLockdown() then ring:Hide() end
end)

-- What the snippets cannot ask for: the buttons' and the right stick's indices.
local function RefreshPad()
    if InCombatLockdown() then return end
    for index, key in ipairs({ GAMEPAD_SHOULDER_LEFT, GAMEPAD_SHOULDER_RIGHT, GAMEPAD_FACE_RIGHT }) do
        local button = C_GamePad.ButtonBindingToIndex(key)
        ring:SetAttribute("key" .. index, key)
        ring:SetAttribute("button" .. index, button and button + 1)
    end
    local state = C_GamePad.GetDeviceMappedState(C_GamePad.GetActiveDeviceID())
    for index = 1, state and state.stickCount or 0 do
        if C_GamePad.StickIndexToConfigName(index - 1) == "Camera" then
            ring:SetAttribute("stick", index)
        end
    end
end

local function Action(entry)
    if entry.unit then return entry.spell and "spell" or "target", entry.spell, entry.unit end
    if entry.spell then return "spell", entry.spell end
    -- A bare number would name an inventory slot.
    if entry.item then
        return "item", type(entry.item) == "number" and "item:" .. entry.item or entry.item
    end
    if entry.macro then return "macro", entry.macro end
    return "activate"
end

-- Empty and disabled slots have no kind.
local function Write(wheel)
    local prefix, pages = "w" .. wheel.number, wheel.data.pages
    for page = 1, math.max(ring:GetAttribute(prefix .. "-pages") or 0, #pages) do
        for slot = 1, SLOTS_PER_PAGE do
            local entry = pages[page] and pages[page].entries[slot]
            local kind, value, unit
            if entry and not entry.disabled then kind, value, unit = Action(entry) end
            local name = prefix .. "-" .. page .. "-" .. slot
            ring:SetAttribute(name .. "-kind", kind)
            ring:SetAttribute(name .. "-value", value)
            ring:SetAttribute(name .. "-unit", unit)
        end
    end
    ring:SetAttribute(prefix .. "-pages", #pages)
end

local function MakeLauncher(wheel)
    local button = SecureButton("DeckCenteredWheel_" .. wheel.id, LAUNCH, "AnyDown", "AnyUp")
    button:SetAttribute("wheel", wheel.number)
    button:SetAttribute("command", wheel.command)
    wheel.launcher = button
end

local function Flush()
    if InCombatLockdown() then return end
    RefreshPad()
    for number, wheel in ipairs(order) do
        if wheel.pending then
            if ring:IsShown() and ring:GetAttribute("active") == number then ring:Hide() end
            wheel.data, wheel.pending = wheel.pending, nil
            if not visual then CreateVisual() end
            if not wheel.launcher then MakeLauncher(wheel) end
            Write(wheel)
        end
    end
end

local function Submit(spec, new)
    local data, reason = ns.BuildWheelPages(spec, KINDS)
    if not data then return false, reason end
    local id = spec.id
    if type(id) ~= "string" or not id:match("^[%w_%-]+$") then return false, "Invalid wheel ID" end
    local wheel = wheels[id]
    if new then
        if wheel then return false, "Duplicate wheel" end
        wheel = { id = id, number = #order + 1, command = "CLICK DeckCenteredWheel_" .. id .. ":LeftButton" }
        wheels[id], order[wheel.number] = wheel, wheel
    elseif not wheel then
        return false, "Unknown wheel"
    end
    wheel.pending = data
    Flush()
    return true
end

function DeckCentered:RegisterWheel(spec)
    return Submit(spec, true)
end

function DeckCentered:UpdateWheel(spec)
    return Submit(spec, false)
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_LOGOUT",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD",
    "GAME_PAD_CONNECTED", "GAME_PAD_ACTIVE_CHANGED", "GAME_PAD_CONFIGS_CHANGED",
    "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED" }) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event)
    -- Retry a refused restore, and recover one an exit interrupted.
    if event == "PLAYER_LOGOUT" or not ring:IsShown() then RestoreAxis() end
    if event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED" then
        if visual then visual.fit() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        Flush()
    else
        -- PLAYER_REGEN_DISABLED still precedes the lockdown.
        RefreshPad()
    end
end)
