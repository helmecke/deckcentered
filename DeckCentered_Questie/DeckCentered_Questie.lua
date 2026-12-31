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
-- By list whose row updates are watched: what each entry showed last, and
-- whether an entry showed something else since the last refresh.
local seen, moved = {}, {}
-- The controls read last.
local read = {}
-- A handler of Questie raised an error; the window is left to the mouse until
-- it is shown again.
local broken = false
-- stale: the window may have changed; quiet: the tooltip stays hidden.
local stale, quiet = false, false
local cursorX, cursorY

local driver = CreateFrame("Frame")
driver:Hide()

local function Script(frame, name)
    local script = frame:GetScript(name)
    if script and not xpcall(function() script(frame, false) end, geterrorhandler()) then
        broken = true
    end
end

-- keep: a frame under the mouse keeps its hover, which is then the mouse's.
local function Unhover(keep)
    local frame = hovered
    hovered, hoveredRow = nil, nil
    if not frame then return end
    if frame:IsObjectType("Button") then frame:UnlockHighlight() end
    if not (keep and frame:IsMouseMotionFocus()) then Script(frame, "OnLeave") end
end

-- The control looks as under the mouse: Questie's own hover.
local function Hover(control)
    if hovered ~= control.frame then Unhover() end
    -- A resting cursor must not leave a second control looking hovered.
    for _, other in ipairs(read) do
        if other.frame ~= control.frame and other.frame:IsMouseMotionFocus() then Script(other.frame, "OnLeave") end
    end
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

local function Note(box, index, text)
    -- Another text at an index: the entries moved, and what was seen is void.
    if seen[box][index] and seen[box][index] ~= text then seen[box], moved[box] = {}, true end
    seen[box][index] = text
end

-- An update of a row takes its hover away, and a reused row shows another entry.
local function OnRow(box, row)
    local index = ns.Entry(row)
    Note(box, index, (ns.Text(row)))
    if row == hoveredRow and at and index ~= at.index then Unhover() end
    stale = true
end

local function Read()
    local controls, boxes = ns.ReadControls(window)
    for _, box in ipairs(boxes) do
        if not seen[box] then
            seen[box] = {}
            box:RegisterCallback("OnInitializedFrame", function(_, row) OnRow(box, row) end, driver)
        end
    end
    for _, control in ipairs(controls) do
        if control.box then Note(control.box, control.index, control.text) end
    end
    read = controls
    return controls
end

-- The remembered control as the window is now, and all controls. A list entry
-- is known by what it shows. "seek" scrolls to it; without, the view stays and
-- the entry on screen nearest to its index stands in, so that the highlight is
-- never out of sight.
local function Locate(want, seek)
    local controls = Read()
    local box = want.box
    if not (box and box:IsVisible() and box:GetDataProviderSize() > 0) then return ns.Near(controls, want), controls end
    local control = ns.EntryControl(controls, box, want.index, want.number)
    if control and control.text == want.text and control.note == want.note then return control, controls end
    if seek then
        -- Gone or renamed: the entry now at its index.
        local index = ns.Shown(want) or ns.Search(want) or math.min(want.index, box:GetDataProviderSize())
        ns.Reveal(box, index)
        controls = Read()
        control = ns.EntryControl(controls, box, index, want.number)
    end
    return control or ns.NearEntry(controls, want) or ns.Near(controls, want), controls
end

-- The list's first entry, or else any control.
local function First(controls)
    local first
    for _, control in ipairs(controls) do
        if control.region == "list" and (not first or control.y > first.y) then first = control end
    end
    return first or controls[1]
end

-- Shows the highlight on the window as it is now. The view follows the
-- highlighted entry if "seek" or if the entries moved, but not a scroll.
local function Refresh(seek)
    stale = false
    local control
    if at then
        local box = at.box
        control = Locate(at, seek or box ~= nil and (moved[box] or box:GetDataProviderSize() ~= at.size))
    else
        control = First(Read())
    end
    moved = {}
    if not control then return Unhover() end
    Highlight(control)
end

-- Scrolls a list entry into view and returns the controls of its row.
local function Row(box, index)
    ns.Reveal(box, index)
    local row = {}
    for _, control in ipairs(Read()) do
        if control.box == box and control.index == index then row[#row + 1] = control end
    end
    return row
end

-- The control the highlight is on.
local function Current()
    if stale then Refresh() end
    if at then return Locate(at, true) end
    local controls = Read()
    return First(controls), controls
end

-- The next entry of the list that has a control, entered at its near end. Rows
-- of text in the details have none and are passed over.
local function NextEntry(from, step)
    local box = from.box
    local position = box:GetScrollPercentage()
    local index = from.index + step
    while index >= 1 and index <= box:GetDataProviderSize() do
        local best, score
        local row = Row(box, index)
        for _, control in ipairs(row) do
            -- Higher up first on the way down, then the closest to the side. A
            -- button inside another is reached from that one, to the side.
            local distance = control.y * step * -1e4 + math.abs(control.x - from.x)
            if not ns.Nested(control, row) and (not score or distance < score) then best, score = control, distance end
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
    local vertical = direction == "up" or direction == "down"
    if box then
        -- Within the row first: tiles can be stacked, and what is only a
        -- little higher or lower is beside, not below.
        local beside = ns.Nearest(controls, from, direction, function(control)
            if control.box ~= box or control.index ~= from.index then return false end
            -- Stacked, not one inside the other.
            if direction == "down" then return control.top <= from.bottom + 1 end
            return direction ~= "up" or control.bottom >= from.top - 1
        end)
        if beside then return beside end
        if vertical then
            local entry = NextEntry(from, direction == "down" and 1 or -1)
            if entry then return entry end
            from, controls = Current()
        end
    end
    -- The list and the details lie side by side: up and down never cross.
    local across = vertical and (from.region == "list" and "details" or from.region == "details" and "list")
    local function Outside(control)
        return (not box or control.box ~= box) and control.region ~= across
    end
    local target = ns.Nearest(controls, from, direction, function(control)
        return control.region == from.region and Outside(control)
    end)
    if target then return target end
    -- From one pane to the one beside it, also where a tab above is closer.
    local pane = direction == "right" and from.region == "list" and "details"
        or direction == "left" and from.region == "details" and "list"
    target = pane and ns.Nearest(controls, from, direction, function(control) return control.region == pane end)
        or ns.Nearest(controls, from, direction, Outside)
    -- Into another region, to the control used there last if it lies that way.
    local used = target and target.region ~= from.region and last[target.region]
    if used then
        local again = Locate(used, true)
        if again and again.region == target.region
            and ns.Nearest({ again }, from, direction, Outside) then return again end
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
        target = ns.EntryControl(Read(), target.box, target.index, target.number)
    end
    Highlight(target)
end

local function Activate()
    -- Never act on what was not shown highlighted: if nothing was, or the
    -- control or its entry is another one now, this press only shows the
    -- highlight.
    local frame, shown = hovered, at
    if not frame then return Refresh(true) end
    local control = Current()
    if not control or control.frame ~= frame or control.text ~= shown.text then
        stale = true
        return
    end
    Highlight(control)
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
    for _, control in ipairs(Read()) do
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
        Refresh(true)
    else
        driver:Hide()
        Unhover(true)
    end
end

local function Attach()
    local function Press(direction)
        return function() Move(direction) end
    end
    -- Before the session's own hook, which asks whether it is wanted.
    window:HookScript("OnShow", function() broken = false end)
    input = DeckCentered:NewWindowInput({
        frame = window,
        press = {
            [GAMEPAD_DPAD_TOP] = Press("up"),
            [GAMEPAD_DPAD_BOTTOM] = Press("down"),
            [GAMEPAD_DPAD_LEFT] = Press("left"),
            [GAMEPAD_DPAD_RIGHT] = Press("right"),
            [GAMEPAD_FACE_BOTTOM] = Activate,
        },
        enabled = function() return DeckQuestieDB.journeyController and not broken end,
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
        local ok, has = pcall(HasParts, frame)
        if ok and has then Attach() end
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
