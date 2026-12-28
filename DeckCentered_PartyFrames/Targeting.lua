-- Blizzard's D-pad party targeting selects the buttons of CompactPartyFrame, so
-- that frame stays shown and is only made invisible. Each of its buttons gets a
-- cursor anchor on a helper frame of ours, which puts all of them on one line
-- along the classic frames' axis. Nothing here writes a field on Blizzard's
-- frames, and every changed value is recorded and put back.
local _, ns = ...

local Targeting = {}
ns.Targeting = Targeting

local proxies = {}   -- compact button -> our helper frame
local undo = {}      -- object -> what -> function putting the prior value back
local mode, line     -- "anchored" or "native" while active, and the line's places
local hooked

-- Blizzard creates it on demand, so it is looked up each time.
local function Compact()
    return _G["CompactPartyFrame"]
end

-- The prompt footers of party targeting.
local function Footers()
    local group, raid = _G["GroupTargeting"], _G["RaidTargetingFreeSelection"]
    ---@diagnostic disable-next-line: undefined-field
    return group and group.targetingActiveDPadFooter, raid and raid.raidTargetingFooter
end

local function Buttons()
    local found = {}
    for _, list in ipairs({ Compact().memberUnitFrames, Compact().petUnitFrames }) do
        for _, button in ipairs(list) do found[#found + 1] = button end
    end
    return found
end

-- What is missing for the frames to be used at all. "native" keeps Blizzard's
-- own button positions, which must then already form the wanted line.
function Targeting.Check(vertical)
    local frame, group, nav = Compact(), GroupTargeting, SmartNavigation
    local targeting, raid = Footers()
    if not (frame and frame.memberUnitFrames and frame.petUnitFrames
        and group and group.IsActive and group.OnGroupTargetingChanged
        and targeting and targeting.RefreshInputLegend and raid and raid.RefreshInputLegend
        and nav and nav.SelectButton and nav.GetCurrentButton and nav.Pointer
        and CompactUnitFrame_SetUnit and CompactUnitFrame_SetUpFrame) then return end
    -- Hovering does not target, so yourself and pets would show no selection.
    if GetCVarBool("GamepadRaidTargetingHoverMode") then return end
    if SmartNavigation_SetCustomCursorAnchorPointForFrame
        and SmartNavigation_GetCustomCursorAnchorPointForFrame and CreateAnchor then
        return "anchored"
    end

    -- Blizzard's grid makes a column of each exact x and moves by index: a row
    -- needs all x different, a column all the same. Members must ascend.
    local members, seen, column = {}, {}, nil
    for _, button in ipairs(Buttons()) do
        if button:IsVisible() and button:IsRectValid() then
            local x, y = button:GetCenter()
            if vertical and column and x ~= column then return end
            column = x
            local along = vertical and y or x
            if seen[along] then return end
            seen[along] = true
            local index = button.unit and button.unit:match("^party(%d)$")
            if index then members[tonumber(index)] = along end
        end
    end
    local last
    for index = 1, 4 do
        local along = members[index]
        if along then
            if last and along < last then return end
            last = along
        end
    end
    return "native"
end

-- Records the prior value once, so applying again cannot lose it.
local function Set(object, what, get, set, value)
    undo[object] = undo[object] or {}
    if not undo[object][what] then
        local prior = { get(object) }
        undo[object][what] = function() set(object, unpack(prior, 1, 2)) end
    end
    set(object, value)
end

local function Forget(what)
    for object, changes in pairs(undo) do
        if changes[what] then
            changes[what]()
            changes[what] = nil
            if not next(changes) then undo[object] = nil end
        end
    end
end

local function GetAlpha(object) return object:GetAlpha() end
local function SetAlpha(object, value) object:SetAlpha(value) end
local function Fade(object)
    if object then Set(object, "alpha", GetAlpha, SetAlpha, 0) end
end

local function GetMouse(object) return object:IsMouseClickEnabled(), object:IsMouseMotionEnabled() end
local function SetMouse(object, click, motion)
    if motion == nil then motion = click end
    object:SetMouseClickEnabled(click)
    object:SetMouseMotionEnabled(motion)
end
local function Deaf(object)
    -- Mouse handling of protected frames cannot change in combat.
    if object and not InCombatLockdown() then Set(object, "mouse", GetMouse, SetMouse, false) end
end

local function Suppress(button)
    Deaf(button)
    Deaf(button.centerStatusIcon)
    -- These two ignore the compact frame's alpha.
    Fade(button.selectionHighlight)
    Fade(button.readyCheckIcon)
    Fade(button.readyCheckIcon and button.readyCheckIcon.Icon)
end

local function GetIgnore(object) return object:IsIgnoringParentAlpha() end
local function SetIgnore(object, value) object:SetIgnoreParentAlpha(value) end

-- The targeting prompts hang on the compact frame and must stay visible. A
-- footer creates its legend when first shown.
local function KeepPrompts()
    for _, footer in ipairs({ Footers() }) do
        if footer.inputLegend then Set(footer.inputLegend, "ignore", GetIgnore, SetIgnore, true) end
    end
end

-- Yourself first, then the members as shown, then pets. Ordinary frames, so
-- they can follow Blizzard's reassignments also in combat.
local function Place(button)
    local proxy, unit = proxies[button], button.unit
    local place = unit and line.places[unit]
    if unit == "player" then
        place = 0
    elseif unit == "pet" then
        place = 5
    elseif unit and unit:find("^partypet%d$") then
        place = 5 + tonumber(unit:sub(-1))
    end
    if not place then
        -- No such unit: hidden, but navigation still reads its rectangle.
        for index, other in ipairs(Buttons()) do
            if other == button then place = 9 + index end
        end
    end
    proxy:ClearAllPoints()
    proxy:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT",
        line.x + (place - 1) * line.dx, line.y + (place - 1) * line.dy)
end

-- The cursor marks only a unit's own visible frame. Without anchors it would
-- stand on an invisible button, and you and pets have no frame.
local function Cursor()
    local hide = false
    if mode and GroupTargeting:IsActive() then
        local button = SmartNavigation:GetCurrentButton()
        for _, own in ipairs(button and Buttons() or {}) do
            if own == button then
                local unit = button.unit
                hide = mode ~= "anchored" or not (unit and unit:find("^party%d$") and UnitExists(unit))
            end
        end
    end
    local pointer = SmartNavigation.Pointer
    if hide then
        Fade(pointer)
    elseif undo[pointer] then
        undo[pointer].alpha()
        undo[pointer] = nil
    end
end

local function Known(frame)
    for _, button in ipairs(Buttons()) do
        if button == frame then return true end
    end
end

local function Hook()
    if hooked then return end
    hooked = true
    hooksecurefunc("CompactUnitFrame_SetUnit", function(frame)
        if not mode or not Known(frame) then return end
        if proxies[frame] then Place(frame) end
        Cursor()
    end)
    hooksecurefunc("CompactUnitFrame_SetUpFrame", function(frame)
        if mode and Known(frame) then Suppress(frame) end
    end)
    hooksecurefunc(SmartNavigation, "SelectButton", function() if mode then Cursor() end end)
    hooksecurefunc(GroupTargeting, "OnGroupTargetingChanged", function() if mode then Cursor() end end)
    for _, footer in ipairs({ Footers() }) do
        hooksecurefunc(footer, "RefreshInputLegend", function() if mode then KeepPrompts() end end)
    end
end

-- Blizzard builds its navigation grid and reads hover targeting when party
-- targeting opens, and places the cursor on selection. An addon cannot redo
-- that safely, so nothing changes under open targeting. closed() runs after it.
local watched
function Targeting.Busy(closed)
    local group = GroupTargeting
    if not (group and group.IsActive and group.OnGroupTargetingChanged) then return false end
    if not watched then
        watched = true
        hooksecurefunc(group, "OnGroupTargetingChanged", function(_, active)
            if not active then closed() end
        end)
    end
    return group:IsActive()
end

local function Unanchor(button, anchor)
    SmartNavigation_SetCustomCursorAnchorPointForFrame(button, anchor)
end

-- Out of combat and targeting only. places: the classic frames' line, see Layout.
function Targeting.Apply(wanted, places)
    mode, line = wanted, places
    Hook()
    local frame = Compact()
    Fade(frame)
    Deaf(frame)
    Deaf(frame.title)
    KeepPrompts()
    for _, button in ipairs(Buttons()) do
        Suppress(button)
        if mode == "anchored" then
            if not proxies[button] then
                proxies[button] = CreateFrame("Frame", nil, UIParent)
                proxies[button]:SetSize(line.width, line.height)
            end
            Place(button)
            Set(button, "anchor", SmartNavigation_GetCustomCursorAnchorPointForFrame, Unanchor,
                CreateAnchor("RIGHT", proxies[button], "LEFT", 0, 0))
        end
    end
    if mode ~= "anchored" then Forget("anchor") end
    Cursor()
end

-- Out of combat and targeting only.
function Targeting.Restore()
    if not mode then return end
    mode = nil
    for _, changes in pairs(undo) do
        for _, put in pairs(changes) do put() end
    end
    undo = {}
end
