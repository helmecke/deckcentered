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
local offered, emptyText  -- what the drawing shows, to aim at
local party  -- whether those are a party's shares
local highlighted  -- the slot the drawing shows as aimed
local due  -- an aim started or was dropped since the last look
local lost  -- shown, but invisible: another UI or a disconnect took the input

local ring = CreateFrame("Frame", "DeckCenteredSecureRing", UIParent, "SecureHandlerStateTemplate")
ring:SetSize(1, 1)
ring:SetPoint("CENTER")
ring:Hide()

-- Take B and, with more than one page, the shoulders, and during combat the
-- Menu keys (4 and 5), so the first press closes the wheel. A button still
-- held stays with gameplay until a later run finds it released, so gameplay
-- gets its release too. The launcher's own keys keep their binding.
ring:SetAttribute("take", [[
    if not self:IsShown() then return end
    local state = GetGamePadState()
    local buttons = state and state.buttons
    local first, second = GetBindingKey(self:GetAttribute("command"))
    local pages = self:GetAttribute("w" .. self:GetAttribute("active") .. "-pages")
    local waiting
    local combat = self:GetAttribute("state-combat") == "combat"
    for index = 1, 5 do
        local key = self:GetAttribute("key" .. index)
        local wanted = index == 3 or (index < 3 and pages > 1) or (index > 3 and combat)
        if wanted and key and key ~= first and key ~= second
            and not self:GetAttribute("bound" .. index) then
            local button = self:GetAttribute("button" .. index)
            if buttons and button and buttons[button] then
                waiting = true
            else
                if index >= 3 then
                    self:SetBindingClick(true, key, "DeckCenteredWheelClose", "LeftButton")
                else
                    self:SetBindingClick(true, key, "DeckCenteredWheelPage", index == 1 and "previous" or "next")
                end
                self:SetAttribute("bound" .. index, true)
            end
        end
    end
    self:SetAttribute("waiting", waiting)
    -- The directions are bound at once: they only exist as keys while the
    -- wheel is open.
    if not self:GetAttribute("sticks") then
        self:SetBindingClick(true, "PADRSTICKUP", "DeckCenteredWheelStickUp", "LeftButton")
        self:SetBindingClick(true, "PADRSTICKRIGHT", "DeckCenteredWheelStickRight", "LeftButton")
        self:SetBindingClick(true, "PADRSTICKDOWN", "DeckCenteredWheelStickDown", "LeftButton")
        self:SetBindingClick(true, "PADRSTICKLEFT", "DeckCenteredWheelStickLeft", "LeftButton")
        self:SetAttribute("sticks", true)
    end
]])

-- Forget any aim. A stick already pushed counts only once it has been let go.
ring:SetAttribute("arm", [[
    self:SetAttribute("resting", nil)
    self:SetAttribute("aimed", nil)
    self:SetAttribute("sticky", nil)
    local state = GetGamePadState()
    local stick = state and state.sticks and state.sticks[self:GetAttribute("stick")]
    self:SetAttribute("ready", not stick or stick.x * stick.x + stick.y * stick.y < 0.25)
]])

-- The aim, "sticky", is the one share the drawing highlights and a let-go
-- picks, so the two cannot differ. It moves with the direction keys and with
-- the ring's tick. A spring back past center must not carry it across the
-- wheel: without a key press it turns at most 135 degrees from where the stick
-- last aimed, kept as "aimx" and "aimy".
ring:SetAttribute("steer", [[
    local threshold, x, y = ...
    if not x then
        local state = GetGamePadState()
        local stick = state and state.sticks and state.sticks[self:GetAttribute("stick")]
        if not stick then return end
        x, y = stick.x, stick.y
    end
    if x * x + y * y < (threshold or 0.04) then return end
    -- Share 1 is at the top, then clockwise; the nearest one to the stick.
    local count = self:GetAttribute("shares")
    local slot, best
    for index = 1, count do
        local angle = math.pi / 2 - (index - 1) * 2 * math.pi / count
        local dot = x * math.cos(angle) + y * math.sin(angle)
        if not best or dot > best then slot, best = index, dot end
    end
    return slot, x, y
]])
ring:SetAttribute("follow", [[
    local slot, x, y = self:RunAttribute("steer", ...)
    if not slot then return end
    if self:GetAttribute("sticky") then
        -- A cosine just under 135 degrees', so a diagonal to the far side, three
        -- eighths away, is refused.
        local ax, ay = self:GetAttribute("aimx"), self:GetAttribute("aimy")
        if x * ax + y * ay < -0.7071 * math.sqrt((x * x + y * y) * (ax * ax + ay * ay)) then return end
    end
    self:SetAttribute("sticky", slot)
    self:SetAttribute("aimx", x)
    self:SetAttribute("aimy", y)
]])

-- A secure clock for what no key event reports: a button released while it
-- still belonged to gameplay, and the stick turning under held directions.
-- The state driver writes "tick" back whenever the attribute differs, five
-- times a second, so clearing it asks for the next call.
ring:SetAttribute("_onstate-tick", [[
    if newstate ~= "tick" or not self:IsShown() then return end
    self:SetAttribute("state-tick", nil)
    if self:GetAttribute("waiting") then self:RunAttribute("take") end
    local state = GetGamePadState()
    local stick = state and state.sticks and state.sticks[self:GetAttribute("stick")]
    if self:GetAttribute("refusedx") then
        -- Two sightings: one can catch a spring back as it crosses the center.
        if not (stick and stick.x * stick.x + stick.y * stick.y < 0.04) then
            self:SetAttribute("calm", nil)
        elseif not self:GetAttribute("calm") then
            self:SetAttribute("calm", true)
        else
            self:SetAttribute("calm", nil)
            self:SetAttribute("refusedx", nil)
            self:SetAttribute("refusedy", nil)
        end
    end
    if not self:GetAttribute("aimed") then return end
    if stick and stick.x * stick.x + stick.y * stick.y >= 0.04 then
        self:SetAttribute("resting", nil)
        if self:GetAttribute("held1") or self:GetAttribute("held2")
            or self:GetAttribute("held3") or self:GetAttribute("held4") then
            -- Only a stick held out; one on its way back says nothing new.
            self:RunAttribute("follow", 0.25)
        end
        return
    end
    -- Centered for two ticks, or no stick to read: whatever release is still
    -- to come is too late to pick.
    if stick and not self:GetAttribute("resting") then
        self:SetAttribute("resting", true)
        return
    end
    self:SetAttribute("resting", nil)
    self:SetAttribute("aimed", nil)
    self:SetAttribute("sticky", nil)
    for index = 1, 4 do self:SetAttribute("held" .. index, nil) end
]])
RegisterAttributeDriver(ring, "state-tick", "tick")

-- One button per stick direction: one shared by all four lost releases.
-- Adapted from Ring.lua's aim snippet. A press reads the stick, as does one
-- release of two; letting go (no direction held, or the stick back near
-- center) picks the aim.
local AIM = [[
    local ring = self:GetFrameRef("ring")
    self:SetAttribute("type", nil)
    self:SetAttribute("spell", nil)
    self:SetAttribute("item", nil)
    self:SetAttribute("macrotext", nil)
    self:SetAttribute("unit", nil)
    if not ring:IsShown() then return false end
    ring:RunAttribute("take")

    local direction = self:GetAttribute("direction")
    if down then ring:SetAttribute("calm", nil) end
    ring:SetAttribute("held" .. direction, down or nil)
    -- Opposite directions cannot both be held: one release went missing.
    if down then ring:SetAttribute("held" .. (direction + 1) % 4 + 1, nil) end

    local state = GetGamePadState()
    local stick = state and state.sticks and state.sticks[ring:GetAttribute("stick")]
    if not stick then
        -- The controller is gone.
        ring:Hide()
        return false
    end
    local x, y = stick.x, stick.y
    local length = x * x + y * y
    local held = ring:GetAttribute("held1") or ring:GetAttribute("held2")
        or ring:GetAttribute("held3") or ring:GetAttribute("held4")
    local letGo = not down and (not held or length < 0.25)
    if not ring:GetAttribute("ready") then
        if letGo then
            ring:RunAttribute("arm")
            ring:SetAttribute("ready", true)
            for index = 1, 4 do ring:SetAttribute("held" .. index, nil) end
        end
        return false
    end

    if down then
        local slot, atx, aty = ring:RunAttribute("steer")
        -- A cosine just under 135 degrees', as in "follow".
        local limit = -0.7071
        if not slot then
            -- Too near the center to read: the pressed direction itself. A
            -- diagonal spring back presses either of two, down to 90 degrees
            -- from the refused aim. Just above 0, so that rounding cannot let
            -- an exact 90 through.
            limit = 0.01
            local angle = math.pi / 2 - (direction - 1) * math.pi / 2
            slot, atx, aty = ring:RunAttribute("steer", 0, math.cos(angle), math.sin(angle))
        end
        -- After a refused pick, the stick springing back must not aim across
        -- the wheel, where the player's own share may be.
        local rx, ry = ring:GetAttribute("refusedx"), ring:GetAttribute("refusedy")
        if rx and atx * rx + aty * ry
            < limit * math.sqrt((atx * atx + aty * aty) * (rx * rx + ry * ry)) then
            return false
        end
        ring:SetAttribute("resting", nil)
        ring:SetAttribute("aimed", true)
        ring:SetAttribute("aimx", atx)
        ring:SetAttribute("aimy", aty)
        ring:SetAttribute("sticky", slot)
        return false
    end
    if not letGo then
        -- Without an aim nothing would be picked, so nothing may light.
        if ring:GetAttribute("aimed") then ring:RunAttribute("follow") end
        return false
    end
    local aimed = ring:GetAttribute("aimed")
    local pick = ring:GetAttribute("sticky")
    ring:RunAttribute("arm")
    for index = 1, 4 do ring:SetAttribute("held" .. index, nil) end
    if not aimed then
        -- The release of a press ignored above must not disarm the ring.
        if ring:GetAttribute("refusedx") then ring:SetAttribute("ready", true) end
        return false
    end

    local active = ring:GetAttribute("active")
    local kind, value, unit
    if ring:GetAttribute("w" .. active .. "-party") then
        kind, value = "spell", ring:GetAttribute("spell")
        unit = ring:GetAttribute("share" .. pick)
        -- A spell the game finds no target for goes to the player by Auto Self
        -- Cast, so such a pick is refused and the wheel stays open.
        if unit ~= "player" and UnitExists(unit) then
            local reach = ring:GetAttribute("reach")
            local gone = UnitIsDead(unit) or UnitIsGhost(unit)
            local target
            -- Range and sight are addon code's marks, written outside combat.
            -- In a fight they are old and count for nothing; "[combat]" leaves
            -- out the pet's fight, and the state lags its end until the marks
            -- are fresh.
            local far = ring:GetAttribute("far-" .. unit) and not SecureCmdOptionParse("[combat] 1")
                and ring:GetAttribute("state-combat") ~= "combat"
            if reach == "any" then
                target = true
            elseif reach == "dead" then
                target = gone or PlayerCanAssist(unit)
            else
                target = not gone and (PlayerCanAssist(unit)
                    or reach == "harm" and PlayerCanAttack(unit))
            end
            if far or not target then
                ring:SetAttribute("ready", true)
                ring:SetAttribute("refusedx", ring:GetAttribute("aimx"))
                ring:SetAttribute("refusedy", ring:GetAttribute("aimy"))
                ring:SetAttribute("calm", nil)
                return false
            end
        end
    else
        local prefix = "w" .. active .. "-" .. ring:GetAttribute("page") .. "-" .. pick
        kind = ring:GetAttribute(prefix .. "-kind")
        -- An empty or disabled slot leaves the wheel open.
        if not kind then return false end
        value = ring:GetAttribute(prefix .. "-value")
        unit = ring:GetAttribute(prefix .. "-unit")
    end
    ring:Hide()
    -- An empty party position must not fall back to another target.
    if unit and not UnitExists(unit) then return false end
    if kind == "activate" then
        -- The callback is addon code; it follows the click.
        ring:SetAttribute("slot", pick)
        ring:SetAttribute("picks", (ring:GetAttribute("picks") or 0) + 1)
        return false
    end
    if kind == "spell" then
        self:SetAttribute("spell", value)
    elseif kind == "item" then
        self:SetAttribute("item", value)
    elseif kind == "macro" then
        self:SetAttribute("macrotext", value)
    end
    self:SetAttribute("unit", unit)
    self:SetAttribute("type", kind)
]]

-- A fight starting with the wheel open adds the Menu keys; its end returns
-- them.
ring:SetAttribute("_onstate-combat", [[
    if newstate == "combat" then
        self:RunAttribute("take")
        return
    end
    for index = 4, 5 do
        if self:GetAttribute("bound" .. index) then
            self:ClearBinding(self:GetAttribute("key" .. index))
            self:SetAttribute("bound" .. index, nil)
        end
    end
]])
RegisterAttributeDriver(ring, "state-combat", "[combat] combat; normal")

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
    -- A party wheel opens only for a spell, named by "cast".
    if ring:GetAttribute("w" .. wheel .. "-party") then return end
    -- A launcher with a "start" key is for that content's pages.
    local start = self:GetAttribute("start")
    local first, last
    if start then
        first = ring:GetAttribute("w" .. wheel .. "-" .. start .. "-first")
        last = ring:GetAttribute("w" .. wheel .. "-" .. start .. "-last")
        if not first then return end
    end
    if ring:IsShown() and ring:GetAttribute("active") == wheel then
        local page = ring:GetAttribute("page")
        if not start or page >= first and page <= last then
            ring:Hide()
        else
            -- The old aim first: the page is drawn as soon as it is written.
            ring:RunAttribute("arm")
            ring:SetAttribute("page", first)
        end
        return
    end
    self:RunAttribute("open")
]]

-- Shows the launcher's wheel, replacing an open one; true when it shows.
local OPEN = [[
    local ring = self:GetFrameRef("ring")
    local state = IsGamePadEnabled() and GetGamePadState()
    local stick = ring:GetAttribute("stick")
    if not (stick and state and state.sticks and state.sticks[stick]) then return end
    ring:Hide()
    local wheel = self:GetAttribute("wheel")
    local count = 8
    if ring:GetAttribute("w" .. wheel .. "-party") then
        -- The player, then each party member there is now, the tank last: left
        -- of the player.
        ring:SetAttribute("share1", "player")
        count = 1
        local tank = ring:GetAttribute("tank")
        for index = 1, 4 do
            local unit = "party" .. index
            if unit ~= tank and UnitExists(unit) then
                count = count + 1
                ring:SetAttribute("share" .. count, unit)
            end
        end
        if tank and UnitExists(tank) then
            count = count + 1
            ring:SetAttribute("share" .. count, tank)
        end
    end
    ring:SetAttribute("shares", count)
    ring:SetAttribute("active", wheel)
    local start = self:GetAttribute("start")
    -- That content's first page, else the wheel's start page.
    local first = start and "-" .. start .. "-first" or "-start"
    ring:SetAttribute("page", ring:GetAttribute("w" .. wheel .. first) or 1)
    ring:SetAttribute("command", self:GetAttribute("command"))
    ring:Show()
    -- With the UI hidden, never leave a wheel to appear later.
    if not ring:IsVisible() then
        ring:Hide()
        return
    end
    return true
]]

-- For other addons' secure code. launcher:RunAttribute("close", spell)
-- returns "closed" if it closed the party wheel open for that spell.
local CLOSE = [[
    local spell = ...
    local ring = self:GetFrameRef("ring")
    if ring:IsShown() and ring:GetAttribute("active") == self:GetAttribute("wheel")
        and ring:GetAttribute("spell") == spell then
        ring:Hide()
        return "closed"
    end
]]

-- launcher:RunAttribute("cast", spell, reach) opens the party wheel for a
-- spell, or switches the open one to it: "opened", "closed" or nil. "reach" is
-- the members the game can cast it on: nil for living ones it lets the player
-- help, "harm" also hostile ones, "dead" also dead ones, "any" all.
local CAST = [[
    local spell, reach = ...
    local ring = self:GetFrameRef("ring")
    local wheel = self:GetAttribute("wheel")
    if not spell or not ring:GetAttribute("w" .. wheel .. "-party") then return end
    if self:RunAttribute("close", spell) then return "closed" end
    local state = IsGamePadEnabled() and GetGamePadState()
    local stick = ring:GetAttribute("stick")
    if not (stick and state and state.sticks and state.sticks[stick]) then return end
    if ring:IsShown() and ring:GetAttribute("active") == wheel then
        -- The old aim first: the shares are drawn as soon as the spell is written.
        ring:RunAttribute("arm")
        ring:SetAttribute("reach", reach)
        ring:SetAttribute("spell", spell)
        return "opened"
    end
    -- Alone, there is nobody to share it with.
    if not (UnitExists("party1") or UnitExists("party2")
        or UnitExists("party3") or UnitExists("party4")) then return end
    -- Written before the wheel shows, for its drawing.
    ring:Hide()
    ring:SetAttribute("reach", reach)
    ring:SetAttribute("spell", spell)
    if self:RunAttribute("open") then return "opened" end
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

-- The index the mapping gives the right stick now; nil without one.
local function CameraStick(state)
    for index = 1, state.stickCount do
        if C_GamePad.StickIndexToConfigName(index - 1) == "Camera" then return index end
    end
end

-- The snippets read the index written before the fight, which a changed
-- mapping can leave on another stick. Only addon code can tell.
local function StickStale(state)
    return not state or CameraStick(state) ~= ring:GetAttribute("stick")
end

-- A callback waits one stick poll: a disconnect can look like a release
-- before its event or the device list says so.
local device, pending, seen
local confirm = CreateFrame("Frame")
confirm:Hide()

local function DropPick()
    pending = nil
    confirm:Hide()
end

-- The controller's state while it is there.
local function Connected(id)
    if not C_GamePad.IsEnabled() then return end
    local state = C_GamePad.GetDeviceMappedState(id)
    if not state then return end
    for _, other in ipairs(C_GamePad.GetAllDeviceIDs()) do
        if other == id then return state end
    end
end

local elapsed = 0
confirm:SetScript("OnUpdate", function(_, delta)
    elapsed = elapsed + delta
    if elapsed < 0.016 then return end
    local pick = pending
    DropPick()
    if pick and Connected(pick.device) and not ns.WheelInputTaken() then
        xpcall(pick.activate, geterrorhandler())
    end
end)

local Check  -- defined with the drawing, below

local function Picked()
    local picks = ring:GetAttribute("picks")
    if picks == seen then return end
    seen = picks
    if lost then return end
    local data = order[ring:GetAttribute("active")].data
    local entry = data.pages[ring:GetAttribute("page")].entries[ring:GetAttribute("slot")]
    pending = { activate = entry.activate, device = device }
    elapsed = 0
    confirm:Show()
end

for direction, name in ipairs({ "Up", "Right", "Down", "Left" }) do
    local button = CreateFrame("Button", "DeckCenteredWheelStick" .. name, UIParent, "SecureActionButtonTemplate")
    button:SetSize(1, 1)
    button:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -20, 20)
    button:RegisterForClicks("AnyDown", "AnyUp")
    -- The commit is a release, whatever ActionButtonUseKeyDown says.
    button:SetAttribute("useOnKeyDown", false)
    button:SetAttribute("direction", direction)
    SecureHandlerSetFrameRef(button, "ring", ring)
    SecureHandlerWrapScript(button, "OnClick", ring, AIM)
    button:SetScript("PostClick", function(_, _, down)
        -- A press arms a pick: look before its release can cast.
        if down and ring:IsShown() then Check() end
        Picked()
    end)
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
    -- The old aim first: the page is drawn as soon as it is written.
    ring:RunAttribute("arm")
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

-- Highlight the slot or share the snippets aim at, never a reading of its own.
-- A disabled slot is marked greyed, an unreachable share never.
local function Aim()
    local pick = ring:GetAttribute("sticky")
    if not offered[pick] or party and offered[pick].disabled then pick = nil end
    if pick ~= highlighted then
        highlighted = pick
        visual.highlight(offered, pick, emptyText)
    end
end

-- Only a definite answer counts: none, or a restricted one, keeps the member
-- pickable and leaves the game to decide.
local function Says(value, answer)
    return not issecretvalue(value) and value == answer
end

-- Whether the named spell cannot reach a member: the pick's own check, and
-- what only addon code can ask.
local function Unreachable(unit)
    if unit == "player" or not UnitExists(unit) then return false end
    local reach = ring:GetAttribute("reach")
    -- A released ghost may stand far from the corpse a resurrection goes on,
    -- and a resurrection cannot go on the living: let the game decide.
    if reach == "dead" and Says(UnitIsGhost(unit), true) then
        return Says(UnitIsConnected(unit), false)
    end
    if reach ~= "any" then
        local dead = UnitIsDeadOrGhost(unit)
        local helpless = Says(UnitCanAssist("player", unit), false)
        if reach == "dead" then
            if helpless and Says(dead, false) then return true end
        elseif Says(dead, true)
            or helpless and (reach ~= "harm" or Says(UnitCanAttack("player", unit), false)) then
            return true
        end
    end
    if Says(UnitIsConnected(unit), false) then return true end
    if reach == "any" then return false end
    if Says(UnitIsVisible(unit), false) then return true end
    local phase = UnitPhaseReason(unit)
    if not issecretvalue(phase) and phase ~= nil then return true end
    return Says(C_Spell.IsSpellInRange(ring:GetAttribute("spell"), unit), false)
end

-- Reads a member's reach, and tells the ring outside combat.
local function Read(unit)
    local gone = Unreachable(unit)
    if unit ~= "player" and not InCombatLockdown() then
        local name, mark = "far-" .. unit, gone or nil
        if ring:GetAttribute(name) ~= mark then ring:SetAttribute(name, mark) end
    end
    return gone
end

-- Members move, die and drop offline with no event for all of it.
local function Reread()
    if not party then return end
    for index, share in ipairs(offered) do
        local gone = Read(share.unit)
        if gone ~= share.disabled then
            share.disabled = gone
            visual.grey(index, gone)
        end
    end
end

-- What the open wheel offers, a page's entries or a party's shares, changes
-- only with what is drawn, except which shares are out of reach.
local function Render()
    local wheel = order[ring:GetAttribute("active")]
    local function Prompt(index, fallback)
        return ring:GetAttribute("bound" .. index)
            and ns.WheelGlyph(ring:GetAttribute("key" .. index), fallback)
    end
    local data = wheel.data
    local page = data.pages[ring:GetAttribute("page")]
    -- False, not nil: Aim tells the drawing also when nothing is aimed at.
    highlighted, party = false, data.party
    if party then
        emptyText = nil
        offered = {}
        for index = 1, ring:GetAttribute("shares") do
            local unit = ring:GetAttribute("share" .. index)
            offered[index] = { unit = unit, disabled = Read(unit) }
        end
        visual.party(offered, ring:GetAttribute("spell"))
    else
        offered, emptyText = page.entries, page.emptyText
        visual.render(data, ring:GetAttribute("page"), Prompt(1, "LB"), Prompt(2, "RB"))
    end
    Aim()
end

-- A lost wheel must not pick. Snippets cannot be told it is lost in combat,
-- and the stick setting may stay on, or release a held direction as it
-- changes. But only an armed ring picks: the shield takes the pad's buttons
-- exactly while the wheel is lost and the ring is armed, so no release reaches
-- its button. Only the ring disarms, by its tick or by closing.
local shield = DeckCenteredWheelShield
local function Ignore() end
shield:SetScript("OnGamePadButtonDown", Ignore)
shield:SetScript("OnGamePadButtonUp", Ignore)

local function UpdateShield()
    shield:SetShown(lost and ring:GetAttribute("aimed") and true or false)
end

-- The capture frames are ordinary ones, so this works in combat too.
local capture
-- Takes the wheel out of use: it lost its input, or was launched while another
-- UI had it.
local function Lose()
    DropPick()
    if not ring:IsShown() then return end
    if not InCombatLockdown() then
        ring:Hide()
        return
    end
    if lost then return end
    -- Addon code cannot hide the ring now, and snippets cannot see its alpha:
    -- draw nothing and take the direction keys away, even from a player who
    -- had the setting on. Closing the wheel restores it.
    lost = true
    -- Before any write: one can release a held direction at once.
    UpdateShield()
    ns.StopStickCapture(capture)
    visual.frame:Hide()
    RestoreAxis()
    SwitchAxis("0")
end

capture = {
    readable = function() return C_GamePad.IsEnabled() and not ns.WheelInputTaken() end,
    cancel = function()
        if not InCombatLockdown() or not capture.readable() then Lose() end
    end,
}

-- Loses a wheel whose input has gone without an event: the controller gone,
-- its mapping moved or another UI on top.
function Check()
    if lost then return end
    local state = Connected(device)
    if not state or StickStale(state) or ns.WheelInputTaken() then return Lose() end
    Reread()
    Aim()
end

-- The aim follows its attribute at once. While a release could cast, Check runs
-- every frame; otherwise ten times a second, as each controller read allocates
-- its whole state. A direction press also runs it, ahead of the next frame.
local function CreateVisual()
    visual = ns.CreateWheelRing()
    local elapsed = 0
    visual.frame:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        local armed = due or ring:GetAttribute("aimed") or ring:GetAttribute("sticky")
        if elapsed < (armed and 0.016 or 0.1) then return end
        elapsed, due = 0, false
        Check()
    end)
end

SecureHandlerWrapScript(ring, "OnShow", ring, [[
    self:SetAttribute("state-tick", nil)
    self:SetAttribute("refusedx", nil)
    self:SetAttribute("refusedy", nil)
    self:SetAttribute("calm", nil)
    self:RunAttribute("take")
    self:RunAttribute("arm")
]])
SecureHandlerWrapScript(ring, "OnHide", ring, [[
    -- Hidden with its parent, the ring must not come back with it.
    self:Hide()
    self:ClearBindings()
    self:SetAttribute("aimed", nil)
    self:SetAttribute("refusedx", nil)
    self:SetAttribute("refusedy", nil)
    self:SetAttribute("calm", nil)
    self:SetAttribute("waiting", nil)
    for index = 1, 5 do
        self:SetAttribute("bound" .. index, nil)
    end
    self:SetAttribute("sticks", nil)
    for index = 1, 4 do
        self:SetAttribute("held" .. index, nil)
    end
]])

-- Draw from addon code, hooked after the wraps so both stay. In combat these
-- hooks cannot touch the protected ring.
-- Draws the shown wheel and takes its input, or leaves it lost.
local function Present()
    DropPick()
    lost = false
    device = C_GamePad.GetActiveDeviceID()
    if ns.WheelInputTaken() or StickStale(C_GamePad.GetDeviceMappedState(device)) then return Lose() end
    ns.ClaimInput("securewheel")
    SwitchAxis("1")
    visual.fit()
    Render()
    visual.frame:Show()
    ns.StartStickCapture(capture)
end
ring:HookScript("OnShow", Present)
ring:HookScript("OnHide", function()
    ns.StopStickCapture(capture)
    if visual then visual.frame:Hide() end
    RestoreAxis()
end)
ring:HookScript("OnAttributeChanged", function(_, name)
    -- A direction press arms a ring already lost in the click itself.
    if name == "aimed" then
        due = true
        UpdateShield()
    end
    if not (visual and visual.frame:IsShown() and ring:IsShown()) then return end
    if name == "page" or name == "spell" or name:match("^bound") then
        Render()
    elseif name == "sticky" then
        -- A release can follow before the next frame.
        Aim()
    end
end)

ns.AddSurface("securewheel", Lose)

function ns.SecureWheelShown()
    return ring:IsShown()
end

-- Blizzard's wheel, a menu, a dialog or native focus takes the input.
EventRegistry:RegisterCallback("Gamepad.ShowMainMenu", function() Lose() end, ring)
EventRegistry:RegisterCallback("MenuProxy.OnShow", function() Lose() end, ring)
EventRegistry:RegisterCallback("Gamepad.RefreshFrameFocus", function()
    if ring:IsShown() and ns.WheelInputTaken() then Lose() end
end, ring)
ns.HookBlockers("OnShow", function() Lose() end)

-- What the snippets cannot ask for: the buttons' keys and indices, the Menu
-- keys and the right stick's index.
local function RefreshPad()
    if InCombatLockdown() then return end
    local context = Enum.BindingContext.GamepadModeInGameCore
    -- The linter stub lacks the context argument that Blizzard_Keybindings.lua passes.
    ---@diagnostic disable-next-line: redundant-parameter
    local first, second = GetBindingKey("OPENRADIAL", nil, context)
    local keys = { GAMEPAD_SHOULDER_LEFT, GAMEPAD_SHOULDER_RIGHT, GAMEPAD_FACE_RIGHT, first, second }
    for index = 1, 5 do
        local key = keys[index]
        if key and index > 3 and not key:match("^PAD") then key = nil end
        local button = key and C_GamePad.ButtonBindingToIndex(key)
        ring:SetAttribute("key" .. index, key)
        ring:SetAttribute("button" .. index, button and button + 1)
    end
    -- With no mapped state there is nothing to judge by. A mapping without a
    -- right stick clears the old index, so no launcher can use it.
    local state = C_GamePad.GetDeviceMappedState(C_GamePad.GetActiveDeviceID())
    if state then ring:SetAttribute("stick", CameraStick(state)) end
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
    ring:SetAttribute(prefix .. "-party", wheel.data.party)
    ring:SetAttribute(prefix .. "-start", wheel.data.start)
    -- Where the pages of each content key lie, for the launchers that name one.
    local ranges = {}
    for number, page in ipairs(pages) do
        if page.key then
            ranges[page.key] = ranges[page.key] or { number }
            ranges[page.key][2] = number
        end
    end
    for key in pairs(wheel.keys or {}) do
        if not ranges[key] then
            ring:SetAttribute(prefix .. "-" .. key .. "-first", nil)
            ring:SetAttribute(prefix .. "-" .. key .. "-last", nil)
        end
    end
    for key, range in pairs(ranges) do
        ring:SetAttribute(prefix .. "-" .. key .. "-first", range[1])
        ring:SetAttribute(prefix .. "-" .. key .. "-last", range[2])
    end
    wheel.keys = ranges
end

local function MakeLauncher(wheel, name)
    local button = SecureButton(name, LAUNCH, "AnyDown", "AnyUp")
    button:SetAttribute("wheel", wheel.number)
    button:SetAttribute("command", wheel.command)
    button:SetAttribute("open", OPEN)
    button:SetAttribute("close", CLOSE)
    button:SetAttribute("cast", CAST)
    return button
end

local function Flush()
    if InCombatLockdown() then return end
    RefreshPad()
    -- Number 0 is the Quick wheel.
    for number = 0, #order do
        local wheel = order[number]
        if wheel and wheel.pending then
            if ring:IsShown() and ring:GetAttribute("active") == number then ring:Hide() end
            wheel.data, wheel.pending = wheel.pending, nil
            if not visual then CreateVisual() end
            if not wheel.launcher then
                wheel.launcher = MakeLauncher(wheel, wheel.name)
                for _, other in ipairs(wheel.others or {}) do
                    MakeLauncher(wheel, other[1]):SetAttribute("start", other[2])
                end
            end
            Write(wheel)
        end
    end
end

-- A party wheel's members and spell follow each opening. Its title is required,
-- as for every wheel, but never shown.
local function BuildParty(spec)
    if spec.version ~= 1 then return nil, "Unsupported version" end
    if spec.layout ~= "party" then return nil, "Unknown layout" end
    if not ns.WheelText(spec.title) then return nil, "Invalid wheel text" end
    if spec.groups ~= nil or spec.entries ~= nil then return nil, "A party wheel takes no entries" end
    return { party = true,
        pages = { { title = "", number = 1, of = 1, entries = {} } } }
end

local function Submit(spec, new)
    local data, reason
    if type(spec) == "table" and spec.layout ~= nil then
        data, reason = BuildParty(spec)
    else
        data, reason = ns.BuildWheelPages(spec, KINDS)
    end
    if not data then return false, reason end
    local id = spec.id
    if type(id) ~= "string" or not id:match("^[%w_%-]+$") then return false, "Invalid wheel ID" end
    local wheel = wheels[id]
    if new then
        if wheel then return false, "Duplicate wheel" end
        local name = "DeckCenteredWheel_" .. id
        wheel = { number = #order + 1, name = name, command = "CLICK " .. name .. ":LeftButton" }
        wheels[id], order[wheel.number] = wheel, wheel
    elseif not wheel then
        return false, "Unknown wheel"
    end
    wheel.pending = data
    Flush()
    return true
end

-- The Quick wheel is a combat-safe wheel outside the addons' IDs that keeps its
-- own button names and key binding.
-- others: further launchers as { name, start }, where start is the key of the
-- content whose pages the launcher opens.
function ns.SetQuickWheel(spec, name, command, others)
    order[0] = order[0] or { number = 0, name = name, command = command, others = others }
    order[0].pending = ns.BuildWheelPages(spec, { activate = true, item = true, macro = true }, true)
    Flush()
end

function ns.QuickWheelOpen()
    return ring:IsShown() and ring:GetAttribute("active") == 0
end

-- A Quick wheel lost in combat stays shown, which snippets cannot tell. After
-- a page launcher turned its page, this draws it again if its input is free;
-- nothing here writes a protected attribute.
function ns.ReviveQuickWheel()
    if lost and ns.QuickWheelOpen() then Present() end
end

-- Whether a page launcher finds its content on the ring.
function ns.QuickWheelHasPage(key)
    return ring:GetAttribute("w0-" .. key .. "-first") ~= nil
end

function DeckCentered:RegisterWheel(spec)
    return Submit(spec, true)
end

function DeckCentered:UpdateWheel(spec)
    return Submit(spec, false)
end

local TANK_CLASSES = { WARRIOR = 1, DRUID = 2, PALADIN = 3 }

-- How likely a member tanks: the lowest rank wins, nil never does. A role
-- other than tank, healer or damage is none, which Forever gives as -1.
local function TankRank(unit)
    local roles, role = Enum and Enum.LFGRole, nil
    if roles and UnitGroupRolesAssignedEnum then role = UnitGroupRolesAssignedEnum(unit) end
    if issecretvalue(role) then return end
    if roles and role == roles.Tank then return 0 end
    if roles and role == roles.Healer then return end
    local _, class = UnitClass(unit)
    if issecretvalue(class) then return end
    local rank = class and TANK_CLASSES[class]
    if rank then return roles and role == roles.Damage and rank + 3 or rank end
end

-- The snippets can ask for neither role nor class: name the party's tank for
-- them outside combat.
local function MarkTank()
    if InCombatLockdown() then return end
    local tank, best
    if TankRank("player") ~= 0 then
        for index = 1, 4 do
            local unit = "party" .. index
            local rank = UnitExists(unit) and TankRank(unit)
            if rank and (not best or rank < best) then tank, best = unit, rank end
        end
    end
    ring:SetAttribute("tank", tank)
end

-- When the tank may have changed.
local TANK_EVENTS = { PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, PLAYER_REGEN_ENABLED = true,
    GROUP_ROSTER_UPDATE = true, PLAYER_ROLES_ASSIGNED = true }

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_LOGOUT", "PLAYER_ROLES_ASSIGNED",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD",
    "GAME_PAD_CONNECTED", "GAME_PAD_ACTIVE_CHANGED", "GAME_PAD_CONFIGS_CHANGED",
    "GAME_PAD_DISCONNECTED", "GROUP_ROSTER_UPDATE", "UNIT_NAME_UPDATE", "UPDATE_BINDINGS",
    "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED" }) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, unit)
    -- In combat a remap cannot be written to the ring; do not wait for a frame.
    local stale = event == "GAME_PAD_CONFIGS_CHANGED" and InCombatLockdown() and ring:IsShown()
        and StickStale(C_GamePad.GetDeviceMappedState(device))
    if stale or event == "GAME_PAD_DISCONNECTED" or event == "PLAYER_LOGOUT" or event == "PLAYER_ENTERING_WORLD" then
        Lose()
    end
    -- Retry a refused restore, and recover one an exit interrupted.
    if event == "PLAYER_LOGOUT" or not ring:IsShown() then RestoreAxis() end
    -- A member's class can arrive late, with their name.
    if TANK_EVENTS[event] or event == "UNIT_NAME_UPDATE" and unit:match("^party%d$") then MarkTank() end
    if event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED" then
        if visual then visual.fit() end
    elseif event == "GROUP_ROSTER_UPDATE"
        -- Names update for every unit around; a wheel only shows these five.
        or event == "UNIT_NAME_UPDATE" and (unit == "player" or unit:match("^party%d$")) then
        -- Untitled unit entries show whoever holds the position now.
        if visual and visual.frame:IsShown() then Render() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        -- The fight's end clears what a lost wheel still holds.
        if lost then ring:Hide() end
        Flush()
        -- Marks are old after a fight: write an open wheel's before the ring
        -- next sees the fight's end and honors them.
        if visual and visual.frame:IsShown() then
            Reread()
            Aim()
        end
    elseif event ~= "UNIT_NAME_UPDATE" and event ~= "PLAYER_ROLES_ASSIGNED" then
        -- PLAYER_REGEN_DISABLED still precedes the lockdown.
        RefreshPad()
    end
end)
