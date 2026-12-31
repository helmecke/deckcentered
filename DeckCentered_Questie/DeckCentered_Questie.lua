-- Controller support for Questie's My Journey window. The module acts only
-- through the window's own controls; Controls.lua reads them.
local ADDON_NAME, ns = ...

local WINDOW = "QuestieJourneyFrame"
-- The side tabs' buttons, by which the window is recognized.
local TABS = { "quests", "history", "settings" }

local window, input
local initialized = false

-- The highlighted control, as ns.Remember keeps it, its frame while it looks
-- hovered, and the row of that frame in a list.
local at, hovered, hoveredRow
-- The control last used in each region.
local last = {}
-- The lists whose row updates are watched.
local watched = {}
-- stale: the window may have changed; quiet: the tooltip stays hidden.
local stale, quiet = false, false
local cursorX, cursorY

local driver = CreateFrame("Frame")
driver:Hide()

local function Script(frame, name)
    local script = frame:GetScript(name)
    if script then
        xpcall(function() script(frame, false) end, geterrorhandler())
    end
end

local function Unhover()
    local frame = hovered
    hovered, hoveredRow = nil, nil
    if not frame then return end
    if frame:IsObjectType("Button") then frame:UnlockHighlight() end
    -- Under the mouse it keeps its hover.
    if not frame:IsMouseMotionFocus() then Script(frame, "OnLeave") end
end

-- The control looks as under the mouse: Questie's own hover.
local function Hover(control)
    if hovered ~= control.frame then Unhover() end
    hovered = control.frame
    hoveredRow = control.box and hovered
    while hoveredRow and not hoveredRow.GetElementData do hoveredRow = hoveredRow:GetParent() end
    if hovered:IsObjectType("Button") then hovered:LockHighlight() end
    Script(hovered, "OnEnter")
    if quiet then GameTooltip:Hide() end
end

-- The frame that looks hovered.
function ns.Highlighted()
    return hovered
end

local function Highlight(control)
    at = ns.Remember(control)
    last[control.region] = at
    Hover(control)
end

-- An update of a row takes its hover away, and a reused row shows another entry.
local function OnRow(_, row)
    if row == hoveredRow and at and ns.Entry(row) ~= at.index then Unhover() end
    stale = true
end

local function Read()
    local controls, boxes = ns.ReadControls(window)
    for _, box in ipairs(boxes) do
        if not watched[box] then
            watched[box] = true
            box:RegisterCallback("OnInitializedFrame", OnRow, driver)
        end
    end
    return controls, boxes
end

-- The list's first entry, or else any control.
local function First(controls)
    local first
    for _, control in ipairs(controls) do
        if control.region == "list" and (not first or control.y > first.y) then first = control end
    end
    return first or controls[1]
end

-- Shows the highlight on the window as it is now, without scrolling.
local function Refresh()
    stale = false
    local controls = Read()
    local control
    if at then control = ns.FindControl(controls, at) else control = First(controls) end
    if not control then return Unhover() end
    Highlight(control)
end

-- Scrolls a list entry into view and returns the controls of its row.
local function Row(box, index)
    ns.Reveal(box, index)
    local row = {}
    for _, control in ipairs((Read())) do
        if control.box == box and control.index == index then row[#row + 1] = control end
    end
    return row
end

-- The control the highlight is on, scrolled into view.
local function Current()
    if at and at.box and at.box:IsVisible() and at.index <= at.box:GetDataProviderSize() then
        ns.Reveal(at.box, at.index)
    end
    local controls = Read()
    local control
    if at then control = ns.FindControl(controls, at) end
    return control or First(controls), controls
end

-- The next entry of the list that has a control. Rows of text in the details
-- have none and are passed over.
local function NextEntry(from, step)
    local box = from.box
    local position = box:GetScrollPercentage()
    local index = from.index + step
    while index >= 1 and index <= box:GetDataProviderSize() do
        local best
        for _, control in ipairs(Row(box, index)) do
            if not best or math.abs(control.x - from.x) < math.abs(best.x - from.x) then best = control end
        end
        if best then return best end
        index = index + step
    end
    box:SetScrollPercentage(position, true)
end

local function Target(direction)
    local from, controls = Current()
    if not from then return end
    local box = from.box
    if box then
        if direction == "left" or direction == "right" then
            local beside = ns.Nearest(controls, from, direction, function(control)
                return control.box == box and control.index == from.index
            end)
            if beside then return beside end
        else
            local entry = NextEntry(from, direction == "down" and 1 or -1)
            if entry then return entry end
            from, controls = Current()
        end
    end
    -- The list and the details lie side by side: up and down never cross.
    local vertical = direction == "up" or direction == "down"
    local across = vertical and (from.region == "list" and "details" or from.region == "details" and "list")
    local function Outside(control)
        return (not box or control.box ~= box) and control.region ~= across
    end
    local target = ns.Nearest(controls, from, direction, function(control)
        return control.region == from.region and Outside(control)
    end)
    if target then return target end
    target = ns.Nearest(controls, from, direction, Outside)
    -- Into another region, to the control used there last.
    local used = target and target.region ~= from.region and last[target.region]
    if used then
        if used.box and used.box:IsVisible() and used.index <= used.box:GetDataProviderSize() then
            ns.Reveal(used.box, used.index)
        end
        local again = ns.FindControl((Read()), used)
        if again and again.region == target.region then return again end
    end
    return target or from
end

local function Move(direction)
    quiet = false
    local target = Target(direction)
    if not target then return end
    -- Scrolling may have given the target's row to another entry.
    if target.box then
        ns.Reveal(target.box, target.index)
        target = ns.FindControl((Read()), ns.Remember(target))
    end
    Highlight(target)
end

local function Activate()
    local control = Current()
    if not control then return end
    Highlight(control)
    local frame = control.frame
    if frame:IsObjectType("EditBox") then
        frame:SetFocus()
    elseif not ns.IsDropdown(frame) then
        -- Questie's own OnClick, with its rules and sounds. The details can
        -- open over its tooltip, so that stays hidden until the next move.
        quiet = true
        frame:Click()
        GameTooltip:Hide()
    end
    stale = true
end

-- A mouse moved onto a control takes the highlight along, so that no two look
-- hovered.
local function FollowMouse()
    local x, y = GetCursorPosition()
    if x == cursorX and y == cursorY then return end
    cursorX, cursorY = x, y
    for _, control in ipairs((Read())) do
        if control.frame:IsMouseMotionFocus() then
            if hovered ~= control.frame then
                quiet = false
                Highlight(control)
            end
            return
        end
    end
    -- Moved off: the game took the hover away.
    stale = true
end

driver:SetScript("OnUpdate", function()
    FollowMouse()
    -- What was highlighted may be gone, such as a closed tab.
    if stale or (hovered and not hovered:IsVisible()) then Refresh() end
end)

local function Changed(active)
    if active then
        cursorX, cursorY = GetCursorPosition()
        quiet = false
        driver:Show()
        Refresh()
    else
        driver:Hide()
        Unhover()
    end
end

local function Attach()
    local function Press(direction)
        return function() Move(direction) end
    end
    input = DeckCentered:NewWindowInput({
        frame = window,
        press = {
            [GAMEPAD_DPAD_TOP] = Press("up"),
            [GAMEPAD_DPAD_BOTTOM] = Press("down"),
            [GAMEPAD_DPAD_LEFT] = Press("left"),
            [GAMEPAD_DPAD_RIGHT] = Press("right"),
            [GAMEPAD_FACE_BOTTOM] = Activate,
        },
        enabled = function() return DeckQuestieDB.journeyController end,
        changed = Changed,
        -- Questie Gamepad's buttons while its tracker or map journal is active.
        yieldTo = "^CLICK QuestieForeverGamepad",
    })
end

local function RegisterSettings()
    local de = GetLocale() == "deDE"
    DeckCentered:RegisterSettings({
        version = 1,
        id = "DeckQuestie",
        name = "Questie",
        settings = {
            {
                id = "journeyController",
                type = "toggle",
                category = "display",
                label = de and "Questies Fenster Meine Reise mit dem Controller bedienen"
                    or "Use Questie's My Journey window by controller",
                tooltip = de and "Solange Meine Reise offen ist, wählt das Steuerkreuz und A wirkt wie ein "
                    .. "Linksklick. Ausgeschaltet bleibt das Fenster bei der Maus."
                    or "While My Journey is open, the D-pad moves and A works as a left click does. Switched "
                    .. "off, the window is left to the mouse.",
                default = true,
                get = function() return DeckQuestieDB.journeyController end,
                set = function(enabled) DeckQuestieDB.journeyController = enabled end,
            },
        },
    })
end

-- The parts the module relies on: the side tabs, a list and its details.
local function HasParts(frame)
    for _, tab in ipairs(TABS) do
        if not _G[WINDOW .. "_Tab_" .. tab .. "_Button"] then return false end
    end
    local _, boxes = ns.ReadControls(frame)
    return #boxes >= 2
end

-- Questie creates the window when it is first opened; nothing announces that.
local function AwaitWindow()
    local waiting = CreateFrame("Frame")
    waiting:SetScript("OnUpdate", function()
        local frame = _G[WINDOW]
        if not frame or not frame:IsVisible() then return end
        waiting:SetScript("OnUpdate", nil)
        window = frame
        -- A window built otherwise is left to the mouse for the session.
        if HasParts(frame) then Attach() end
    end)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, addonName)
    if initialized or addonName ~= ADDON_NAME then return end
    initialized = true
    DeckQuestieDB = type(DeckQuestieDB) == "table" and DeckQuestieDB or {}
    DeckQuestieDB.journeyController = DeckQuestieDB.journeyController ~= false
    RegisterSettings()
    -- Questie is loaded before this addon, if it is there at all.
    if _G.QuestieLoader then AwaitWindow() end
end)
