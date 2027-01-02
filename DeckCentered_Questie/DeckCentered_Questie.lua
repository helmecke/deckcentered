-- Controller support for Questie's My Journey window. The module acts only
-- through the window's own controls; Controls.lua reads them. The note window
-- and the question before deleting a note are used the same way while shown.
local ADDON_NAME, ns = ...

local WINDOW = "QuestieJourneyFrame"
-- The side tabs' buttons, by which the window is recognized.
local TABS = { "quests", "history", "settings" }
-- Pixels a second with the right stick all the way.
local SCROLL_SPEED = 600

local window, input, expectMap
-- What the controller is in: My Journey, the note window or the question, and
-- which of "journey", "note" and "question" that is.
local surface, kind
-- My Journey's highlight while another of them has the controller.
local memory
-- The zone tabs, search field and Back as read last.
local parts = { tabs = {} }
-- The page and the footer's prompts as shown last.
local page, shownPrompts
local initialized = false

-- The highlighted control, as ns.Remember keeps it, its frame while it looks
-- hovered, and the row of that frame in a list.
local at, hovered, hoveredRow
-- The list entry to go back to once its list, being filled anew, has rows.
local awaited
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
-- Where the last right stick step left the highlight's box: that box, an index
-- and the data at it. It holds while the highlight's box is that one with that
-- data there, and so until Questie puts other content into it.
local stamp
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

-- The tab outside the window that the mouse is on: no control, so the highlight
-- stays where it is.
local function MouseTab()
    for _, tab in ipairs(TABS) do
        local button = _G[WINDOW .. "_Tab_" .. tab .. "_Button"]
        if button and button:IsMouseMotionFocus() then return button end
    end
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
    -- There is one tooltip, and under the mouse it is the tab's.
    local tab = MouseTab()
    if tab then
        Script(tab, "OnEnter")
    elseif quiet then
        GameTooltip:Hide()
    end
end

-- The frame that looks hovered.
function ns.Highlighted()
    return hovered
end

local function Highlight(control)
    awaited = nil
    at = ns.Remember(control)
    at.closes = control.frame == window.CloseButton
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
    local controls, boxes, found = ns.ReadControls(surface)
    for _, box in ipairs(boxes) do
        if not seen[box] then
            seen[box] = {}
            box:RegisterCallback("OnInitializedFrame", function(_, row) OnRow(box, row) end, driver)
        end
    end
    for _, control in ipairs(controls) do
        if control.box then Note(control.box, control.index, control.text) end
    end
    read, parts = controls, found
    return controls
end

-- The question before deleting a note, while it is up, else the note window,
-- else My Journey.
local function Surface()
    local popup = _G.QuestieLoader:ImportModule("QuestiePopup")
    local question = popup.FindVisible and popup.FindVisible("QUESTIE_DELETE_NOTE_CONFIRM")
    if question and question:IsVisible() then return question, "question" end
    local note = _G.QuestieJourneyNoteFrame
    if note and note:IsVisible() then return note, "note" end
    return window, "journey"
end

-- Follows the surface. Returns true if it is another one now.
local function Turn()
    local frame, name = Surface()
    if frame == surface then return false end
    if surface == window then memory = { at = at, last = last } end
    Unhover()
    surface, kind = frame, name
    -- The game's glow marks what has the controller.
    input:Mark(frame)
    -- A dialog starts afresh; My Journey is as it was left.
    at, last, awaited = nil, {}, nil
    if frame == window and memory then at, last = memory.at, memory.last end
    stale, quiet = true, false
    return true
end

-- Whether B leads from the details to the list, and so is "Back" and not
-- "Close": with an empty list there is nothing to go back to.
local function CanGoBack()
    local list = parts.list
    return kind == "journey" and at ~= nil and at.region == "details"
        and list ~= nil and list:IsVisible() and list:GetDataProviderSize() > 0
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

-- "quests" or "history", as the side tabs mark it.
local function Page()
    local history = _G[WINDOW .. "_Tab_history_Button"]
    return history:GetParent().Selected:IsShown() and "history" or "quests"
end

-- Where the highlight starts: on No of the question, on the note's title, else
-- on the list's first entry. Without one it rests on the search field, else on
-- the leftmost control that is not set aside: A on either does no harm.
local function First(controls)
    local first, rest
    for _, control in ipairs(controls) do
        local better
        if kind == "question" then
            better = not first or control.x > first.x
        elseif kind == "note" then
            better = control.frame:IsObjectType("EditBox") and (not first or control.y > first.y)
        else
            better = control.region == "list" and (not first or control.y > first.y)
        end
        if better then first = control end
        -- The close button, furthest right, is never the one if there is another.
        if not rest or control.frame == parts.search
            or rest.frame ~= parts.search and control.left < rest.left then rest = control end
    end
    -- With neither there is no highlight, and A does nothing.
    return first or rest
end

-- Whether the right stick scrolled the highlight's box and it still holds the
-- same content.
local function Scrolled()
    return stamp ~= nil and at ~= nil and at.box == stamp.box
        and stamp.box:FindElementData(stamp.index) == stamp.data
end

-- Shows the highlight on the window as it is now. The view follows the
-- highlighted entry if "seek" or if the entries moved, but not a scroll.
local function Refresh(seek)
    Turn()
    stale = false
    if at and at.box and surface:IsVisible() then
        if not at.box:IsVisible() then
            -- Another page took its place, such as a zone after the overview.
            at = nil
        elseif at.box:GetDataProviderSize() == 0 then
            -- Questie fills a list from a later frame, at first and anew.
            awaited, at = at, nil
        end
    end
    -- After a right stick scroll the highlight does not leave its side: with
    -- nothing to highlight there, there is none, and its place is kept.
    if at and Scrolled() then
        local controls = Read()
        if not ns.NearEntry(controls, at) then
            moved = {}
            local near = ns.Near(controls, at)
            if near and near.region == at.region then return Highlight(near) end
            return Unhover()
        end
    end
    local control, provisional
    if at then
        local box = at.box
        control = Locate(at, seek or box ~= nil and (moved[box] or box:GetDataProviderSize() ~= at.size))
    elseif awaited and awaited.box:IsVisible() and awaited.box:GetDataProviderSize() > 0 then
        control = Locate(awaited, true)
    else
        control = First(Read())
        provisional = kind == "journey" and control and control.region ~= "list"
    end
    moved = {}
    if not control then return Unhover() end
    -- Not remembered: the choice is made again when rows appear, unless the
    -- player moves first.
    if provisional then return Hover(control) end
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
        -- Out of the details no press leaps to the close button in the corner,
        -- where the next A would close the window.
        if control.aside and from.region == "details" then return false end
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
    -- Right of the list there is only the details, and right of the details
    -- there is nothing to go to.
    if not target and not (direction == "right" and (from.region == "list" or from.region == "details")) then
        target = ns.Nearest(controls, from, direction, Outside)
    end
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
    if Turn() then Refresh(true) end
    quiet = false
    local target = Target(direction)
    -- A press with nowhere to go leaves a highlight that still waits for its
    -- list waiting.
    if not target or not at and target.frame == hovered then return end
    -- Scrolling may have given the target's row to another entry.
    if target.box then
        ns.Reveal(target.box, target.index)
        target = ns.EntryControl(Read(), target.box, target.index, target.number)
    end
    -- The player's move ends what a right stick step held, here and below.
    stamp = nil
    Highlight(target)
end

-- The text field of My Journey or the note window that has the cursor.
local function Field()
    local focus = GetCurrentKeyBoardFocus()
    local frame = focus
    while frame do
        if frame == window or frame == _G.QuestieJourneyNoteFrame then return focus end
        frame = frame:GetParent()
    end
end

-- The control that was shown highlighted, for a press that acts on it. Never
-- act on anything else: if nothing was highlighted, or the control or its entry
-- is another one now, the press only shows the highlight.
local function Shown()
    local frame, shown = hovered, at
    -- A brings back what a right stick scroll left out of view.
    if not frame then stamp = nil end
    if Turn() or not frame then return Refresh(true) end
    local control = Current()
    -- Without "shown" the highlight still waits for its list, and acts as any.
    if not control or control.frame ~= frame or shown and control.text ~= shown.text then
        stale = true
        return
    end
    Highlight(control)
    return control
end

-- Questie's own OnClick, with its rules and sounds. The details can open over
-- the tooltip, so that stays hidden until the next move. A map that the click
-- opens takes the window's place.
local function Click(frame)
    quiet = true
    expectMap(ns.IsShowMap(frame))
    frame:Click()
    GameTooltip:Hide()
end

local function Choose(picker)
    local rows = {}
    for _, choice in ipairs(ns.Choices(picker) or {}) do
        rows[#rows + 1] = { text = choice.text, activate = function() choice.pick() end }
    end
    if #rows == 0 then return end
    -- Once A is let go, so that its release does not reach the game.
    input:After(function() DeckCentered:OpenList({ anchor = picker, rows = rows }) end)
end

local function Activate()
    if Field() then return end
    local control = Shown()
    if not control then return end
    local frame = control.frame
    if frame:IsObjectType("EditBox") then
        frame:SetFocus()
    elseif ns.IsDropdown(frame) then
        Choose(frame)
    else
        Click(frame)
    end
    stale = true
end

-- Highlights the control, as a move does.
local function Go(control)
    quiet, stamp = false, nil
    Highlight(control)
end

-- B: out of a text field, No to the question, out of the note window, from the
-- details to the list, and else the window closes.
local function Leave()
    local field = Field()
    if field then
        field:ClearFocus()
        stale = true
        return
    end
    Turn()
    if kind == "question" then
        surface.Button2:Click()
    elseif kind == "note" then
        surface.CloseButton:Click()
    else
        if CanGoBack() then
            local target = last.list and Locate(last.list, true)
            if not (target and target.region == "list") then target = First(Read()) end
            if target and target.region == "list" then return Go(target) end
        end
        window:Hide()
    end
    stale = true
end

-- For the buttons that only My Journey has, outside a text field.
local function InJourney(fn)
    return function()
        if Field() then return end
        Turn()
        if kind ~= "journey" then return end
        fn()
        stale = true
    end
end

-- Y: Questie's own Back arrow.
local function Back()
    Read()
    if parts.back and parts.back:IsEnabled() then
        quiet = false
        parts.back:Click()
    end
end

-- X: selects the highlighted quest and clicks the Show Map of its status, if it
-- has one. The status is at the top of the details, which may be scrolled away.
local function ShowOnMap()
    -- With no highlight after a right stick scroll, X has nothing to act on and
    -- leaves the view.
    if Page() ~= "quests" or not hovered and Scrolled() then return end
    local control = Shown()
    if not control or not ns.IsQuestEntry(control) then return end
    if not control.frame.isSelected then Click(control.frame) end
    Read()
    if not parts.details then return end
    parts.details:SetScrollPercentage(0, true)
    for _, other in ipairs(Read()) do
        if other.region == "details" and ns.IsQuestShowMap(other.frame) then return Click(other.frame) end
    end
end

-- What was highlighted belongs to the page or tab that is left.
local function Forget()
    at, last, awaited, stamp = nil, {}, nil, nil
end

-- LB and RB. The tab to the settings closes the window and is not among them.
local function SideTab(name)
    if Page() == name then return end
    _G[WINDOW .. "_Tab_" .. name .. "_Button"]:Click()
    Forget()
end

-- The zone tabs and the plus behind them, and the number of the shown one. The
-- overview has no tab of its own: the plus stands for it.
local function ZoneTabs()
    local tabs, current = {}, nil
    for index, button in ipairs(parts.tabs) do
        tabs[index] = button
        if button.tab.isSelected then current = index end
    end
    if parts.plus and parts.plus:IsVisible() then tabs[#tabs + 1] = parts.plus end
    return tabs, current or #tabs
end

-- LT and RT.
local function ZoneTab(step)
    Read()
    local tabs, current = ZoneTabs()
    local tab = tabs[current + step]
    if not tab then return end
    tab:Click()
    Forget()
end

-- Select: the cursor into the search field, or out of it.
local function Search()
    local field = Field()
    if field then
        if field.clearButton then
            field:ClearFocus()
            stale = true
        end
        return
    end
    Turn()
    if kind ~= "journey" then return end
    if Page() ~= "quests" then
        SideTab("quests")
    end
    for _, control in ipairs(Read()) do
        if control.frame == parts.search then
            Go(control)
            control.frame:SetFocus()
        end
    end
end

-- The footer shows what can be used where the highlight is.
local function Prompts()
    local de = GetLocale() == "deDE"
    local function Prompt(key, english, german) return { key = key, text = de and german or english } end
    -- The game's own word, where it has one.
    local function Game(key, word, english, german)
        return { key = key, text = word or de and german or english }
    end
    local list = {}
    -- As its talents show it, between the face buttons and B.
    local navigate = Game(GAMEPAD_DPAD, _G.FRAME_ACTION_NAVIGATE, "Navigate", "Navigieren")
    if Field() then
        list[1] = Prompt(GAMEPAD_FACE_RIGHT, "Leave field", "Feld verlassen")
    elseif kind == "question" then
        list[1] = Prompt(GAMEPAD_FACE_BOTTOM, "Answer", "Antworten")
        list[2] = navigate
        list[3] = Game(GAMEPAD_FACE_RIGHT, _G.NO, "No", "Nein")
    else
        list[1] = Game(GAMEPAD_FACE_BOTTOM, _G.ACTION_LABEL_SELECT, "Select", "Auswählen")
        if kind == "journey" then
            if hovered and at and Page() == "quests" and ns.IsQuestEntry({ frame = hovered, region = at.region }) then
                list[#list + 1] = Prompt(GAMEPAD_FACE_LEFT, "Show on map", "Karte")
            end
            if parts.back and parts.back:IsVisible() and parts.back:IsEnabled() then
                list[#list + 1] = Prompt(GAMEPAD_FACE_TOP, "Previous", "Vorheriges")
            end
        end
        list[#list + 1] = navigate
        if CanGoBack() then
            list[#list + 1] = Game(GAMEPAD_FACE_RIGHT, _G.FRAME_ACTION_BACK, "Back", "Zurück")
        else
            list[#list + 1] = Game(GAMEPAD_FACE_RIGHT, _G.FRAME_ACTION_CLOSE, "Close", "Schließen")
        end
    end
    local signature = ""
    for _, prompt in ipairs(list) do signature = signature .. prompt.key .. prompt.text end
    if signature ~= shownPrompts then
        shownPrompts = signature
        input:SetPrompts(list)
    end
end

local function Hints()
    local places = {}
    local field = Field()
    if kind == "journey" then
        local search = parts.search ---@type any
        if search and search:IsVisible() then
            -- Where the talents have it.
            places[#places + 1] = { GAMEPAD_MENU_LEFT, "RIGHT", search, "LEFT", -7, 0 }
        end
        if not field then
            local first = _G[WINDOW .. "_Tab_quests_Button"]:GetParent()
            local second = _G[WINDOW .. "_Tab_history_Button"]:GetParent()
            local history = Page() == "history"
            places[#places + 1] = { GAMEPAD_SHOULDER_LEFT, "BOTTOM", first, "TOP", 0, 0, grey = not history }
            places[#places + 1] = { GAMEPAD_SHOULDER_RIGHT, "TOP", second, "BOTTOM", 0, 0, grey = history }
            local tabs, current = ZoneTabs()
            if tabs[1] and tabs[1]:IsVisible() then
                -- The talents' space before their search field, so that art with
                -- a margin does not lie over a tab.
                places[#places + 1] = { GAMEPAD_TRIGGER_LEFT, "RIGHT", tabs[1], "LEFT", -7, 0, grey = current == 1 }
                places[#places + 1] = { GAMEPAD_TRIGGER_RIGHT, "LEFT", tabs[#tabs], "RIGHT", 7, 0,
                    grey = current == #tabs }
            end
        end
    end
    ns.ShowHints(places)
end

-- A mouse moved onto a control takes the highlight along, so that no two look
-- hovered.
local function FollowMouse()
    local x, y = GetCursorPosition()
    if x == cursorX and y == cursorY then return end
    cursorX, cursorY = x, y
    for _, control in ipairs(Read()) do
        if control.frame:IsMouseMotionFocus() then
            -- Also onto the control where the highlight still waits for its list.
            if hovered ~= control.frame or not at then
                quiet, stamp = false, nil
                Highlight(control)
            end
            return
        end
    end
    -- Moved off: the game took the hover away.
    stale = true
end

-- A window that changed under the module must not keep its buttons, nor raise
-- the same error every frame.
local function Guard(fn)
    if not xpcall(fn, geterrorhandler()) then broken = true end
end

local function Follow()
    if Turn() or Page() ~= page then
        page = Page()
        Refresh(true)
    end
    FollowMouse()
    -- What was highlighted may be gone, such as a closed tab.
    if stale or (hovered and not hovered:IsVisible()) then Refresh() end
    Prompts()
    Hints()
end

driver:SetScript("OnUpdate", function() Guard(Follow) end)

local function Start()
    cursorX, cursorY = GetCursorPosition()
    quiet = false
    driver:Show()
    Turn()
    page = Page()
    -- The controller can be taken between a right stick step and the next frame:
    -- the view is not scrolled back to where the highlight was.
    Refresh(not Scrolled())
    Prompts()
    Hints()
end

local function Changed(active)
    if active then
        Guard(Start)
    else
        driver:Hide()
        Unhover(true)
        ns.ShowHints({})
    end
end

-- The box around a frame that can be scrolled, such as around the note's message.
local function Around(frame)
    while frame and not frame.SetScrollPercentage do frame = frame:GetParent() end
    return frame
end

-- The box the right stick scrolls now, for the scrolling and for its icon, or
-- nothing if that cannot scroll. In the note window the message's; in My Journey
-- that of the highlight's side, also while the highlight is not in view, and from
-- the toolbar or header the details.
local function Scrollable()
    local box
    if kind == "note" then
        for _, control in ipairs(read) do
            if control.frame:IsObjectType("EditBox") then box = box or Around(control.frame) end
        end
    elseif kind == "journey" then
        local want = at or awaited
        if want and want.region == "list" then
            box = parts.list
        else
            if not (want and want.region == "details") then box = Around(hovered) end
            box = box or parts.details
        end
    end
    if box and box:HasScrollableExtent() then return box end
end

-- Questie keeps no reference to a box's scroll bar: it lies beside the box, in
-- the note window beside the box's parent.
local function Bar(parent)
    for _, child in ipairs({ parent:GetChildren() }) do
        if child.Track and child.Track.Thumb then return child end
    end
end

local function ScrollBar()
    local box = Scrollable()
    if not box then return end
    local parent = box:GetParent()
    return Bar(parent) or Bar(parent:GetParent())
end

local function Scroll(y, seconds)
    local box = Scrollable()
    if not box then return end
    if at and at.box == box then
        local data = box:FindElementData(at.index)
        stamp = data ~= nil and { box = box, index = at.index, data = data } or nil
    end
    local percentage = box:GetScrollPercentage() - y * SCROLL_SPEED * seconds / box:GetDerivedScrollRange()
    box:SetScrollPercentage(math.max(0, math.min(1, percentage)), true)
end

local function Attach()
    local function Press(direction)
        return function()
            if not Field() then Move(direction) end
        end
    end
    surface, kind = window, "journey"
    expectMap = ns.NewMapReturn(window, function() return DeckQuestieDB.journeyController end)
    -- Before the session's own hook, which asks whether it is wanted.
    window:HookScript("OnShow", function()
        broken, stamp = false, nil
        -- Left on the close button, the next A would close the window again.
        if at and at.closes then Forget() end
    end)
    ns.NewHeader(window, function() return InputUtil.IsGamepadUIEnabled() and DeckQuestieDB.journeyController end,
        function() return Page() == "quests" end)
    input = DeckCentered:NewWindowInput({
        frame = window,
        press = {
            [GAMEPAD_DPAD_TOP] = Press("up"),
            [GAMEPAD_DPAD_BOTTOM] = Press("down"),
            [GAMEPAD_DPAD_LEFT] = Press("left"),
            [GAMEPAD_DPAD_RIGHT] = Press("right"),
            [GAMEPAD_FACE_BOTTOM] = Activate,
            [GAMEPAD_FACE_RIGHT] = Leave,
            [GAMEPAD_FACE_LEFT] = InJourney(ShowOnMap),
            [GAMEPAD_FACE_TOP] = InJourney(Back),
            [GAMEPAD_SHOULDER_LEFT] = InJourney(function() SideTab("quests") end),
            [GAMEPAD_SHOULDER_RIGHT] = InJourney(function() SideTab("history") end),
            [GAMEPAD_TRIGGER_LEFT] = InJourney(function() ZoneTab(-1) end),
            [GAMEPAD_TRIGGER_RIGHT] = InJourney(function() ZoneTab(1) end),
            [GAMEPAD_MENU_LEFT] = Search,
        },
        scroll = Scroll,
        scrollBar = ScrollBar,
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
                tooltip = de and "Solange Meine Reise offen ist, wird das Fenster mit dem Controller bedient. "
                    .. "Die Tasten stehen unter dem Fenster, an den Reitern und am Suchfeld. Ausgeschaltet "
                    .. "bleibt das Fenster bei der Maus."
                    or "While My Journey is open, it is used by controller. The buttons are shown below the "
                    .. "window, at its tabs and at the search field. Switched off, it is left to the mouse.",
                default = true,
                get = function() return DeckQuestieDB.journeyController end,
                set = function(enabled) DeckQuestieDB.journeyController = enabled end,
            },
        },
    })
end

-- The parts the module relies on: the side tabs with the mark of the shown one,
-- a list and its details.
local function HasParts(frame)
    for _, tab in ipairs(TABS) do
        if not _G[WINDOW .. "_Tab_" .. tab .. "_Button"] then return false end
    end
    local history = _G[WINDOW .. "_Tab_history_Button"]:GetParent()
    local _, boxes = ns.ReadControls(frame)
    return history.Selected ~= nil and #boxes >= 2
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
