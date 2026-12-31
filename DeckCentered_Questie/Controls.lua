-- What the controller can highlight in My Journey, and where the D-pad goes
-- from one control to another. The window is read anew each time: Questie
-- refreshes it and reuses its rows, so no frame is kept.
local _, ns = ...

-- The row above the panes that holds Back, Forward and History's buttons.
local TOOLBAR_HEIGHT = 40
-- How much farther a control to the side counts than one straight ahead.
local ASIDE = 2

-- The index of the entry a row of a list shows. The data of Questie's list is
-- that number itself, and its data provider cannot look one up.
function ns.Entry(row)
    local data = row:GetElementData()
    if type(data) == "number" then return data end
    return row:GetElementDataIndex()
end

-- What a row shows, by which its entry is known again after a refresh: a list
-- row's name and the note beside it, else every text of the row.
function ns.Text(row)
    if row.Label then return row.Label:GetText(), row.Note:GetText() end
    local texts = {}
    local function Walk(frame)
        for _, region in ipairs({ frame:GetRegions() }) do
            if region:IsShown() and region:IsObjectType("FontString") then texts[#texts + 1] = region:GetText() or "" end
        end
        for _, child in ipairs({ frame:GetChildren() }) do
            if child:IsShown() then Walk(child) end
        end
    end
    Walk(row)
    return table.concat(texts, "\n")
end

-- The rows of a list that have frames.
local function Rows(box)
    local rows = {}
    for _, row in ipairs({ box:GetScrollTarget():GetChildren() }) do
        if row:IsShown() and row.GetElementData then rows[#rows + 1] = row end
    end
    return rows
end

-- Among the rows on screen, the one that shows the remembered entry: the same
-- name, then the same note, then the nearest to where it was.
function ns.Shown(at)
    local best, score
    for _, row in ipairs(Rows(at.box)) do
        local text, note = ns.Text(row)
        if text == at.text then
            local index = ns.Entry(row)
            local distance = math.abs(index - at.index) + (note == at.note and 0 or 1e9)
            if not score or distance < score then best, score = index, distance end
        end
    end
    return best, score
end

-- The same in the whole list, a screen at a time. The view is put back.
function ns.Search(at)
    local box = at.box
    local position, size = box:GetScrollPercentage(), box:GetDataProviderSize()
    local best, score
    local seen = 0
    while seen < size do
        -- The first unread entry at the top: rows differ in height, so how many
        -- the next screen holds is not known.
        box:ScrollToElementDataIndex(seen + 1, ScrollBoxConstants.AlignBegin, 0, true)
        local highest = seen
        for _, row in ipairs(Rows(box)) do highest = math.max(highest, ns.Entry(row)) end
        local found, distance = ns.Shown(at)
        if found and (not score or distance < score) then best, score = found, distance end
        if highest == seen then break end
        seen = highest
    end
    box:SetScrollPercentage(position, true)
    return best
end

-- Scrolls an entry into view at once.
function ns.Reveal(box, index)
    box:ScrollToElementDataIndex(index, ScrollBoxConstants.AlignNearest, 0, true)
end

-- A dropdown is a button with a menu of the game's in place of an OnClick.
function ns.IsDropdown(frame)
    return frame.SetupMenu ~= nil
end

local function Wraps(frame)
    for _, child in ipairs({ frame:GetChildren() }) do
        if child:IsObjectType("EditBox") or Wraps(child) then return true end
    end
    return false
end

-- What a mouse click activates. Back and Forward are disabled while there is
-- nothing to go to, and a details row without a link does not take the mouse.
-- The divider and the scroll bars act on mouse down, not on a click.
local function IsControl(frame)
    if not frame:IsMouseClickEnabled() then return false end
    if frame:IsObjectType("EditBox") then return true end
    if ns.IsDropdown(frame) then return ns.CanChoose(frame) end
    -- A button around a text field, as around the note's message, only hands it
    -- the cursor and shows nothing under the mouse: the field itself is reached.
    return frame:IsObjectType("Button") and frame:IsEnabled() and frame:GetScript("OnClick") ~= nil
        and not Wraps(frame)
end

-- Show Map is the field of that name of a details row or one of its parts.
function ns.IsShowMap(frame)
    local parent = frame:GetParent()
    for _ = 1, 3 do
        if not parent then return false end
        if parent.ShowMap == frame then return true end
        parent = parent:GetParent()
    end
    return false
end

-- The Show Map of a quest's status, not that of a person or object: theirs sit
-- on a button inside their part of a row.
function ns.IsQuestShowMap(frame)
    local parent = frame:GetParent()
    return parent ~= nil and parent.ShowMap == frame
end

-- By a row's tooltip function, the kind of entry it is for.
local kinds = setmetatable({}, { __mode = "k" })

-- A list also holds people, objects, items, zones and factions, and a row looks
-- much the same for each. Only its tooltip function knows: it names the kind to
-- Questie's JourneyLinks, which records it in place of filling a tooltip.
local function Kind(fill)
    if kinds[fill] == nil then
        local links = _G.QuestieLoader:ImportModule("JourneyLinks")
        local own = rawget(links, "FillTooltip")
        if not own then return end
        local kind = false
        links.FillTooltip = function(name) kind = name end
        xpcall(fill, geterrorhandler())
        links.FillTooltip = own
        kinds[fill] = kind
    end
    return kinds[fill]
end

-- A quest in the list.
function ns.IsQuestEntry(control)
    local fill = control.frame.fillTooltip
    return control.region == "list" and fill ~= nil and Kind(fill) == "quest"
end

-- Every control has its frame, rectangle and region. One in a list also has
-- the list, the index of its entry and its number within the row. The second
-- value holds the lists from left to right, the third the parts that buttons
-- act on: the zone tabs and their plus, the search field and Back.
function ns.ReadControls(window)
    local controls, boxes, counts = {}, {}, {}
    local parts, buttons = { tabs = {} }, {}
    local function Walk(frame, box, row)
        for _, child in ipairs({ frame:GetChildren() }) do
            -- The drag bar and the grip move and size the window.
            if child:IsVisible() and child ~= window.dragBar and child ~= window.resizeGrip then
                if child.ScrollToElementDataIndex then
                    boxes[#boxes + 1] = child
                    counts[child] = {}
                    Walk(child, child)
                else
                    local childRow = row or (box and child.GetElementData and child) or nil
                    if child:IsObjectType("Button") then
                        buttons[#buttons + 1] = child
                        -- A zone tab has a tab of Questie's and its own cross.
                        if child.tab and child.Close then parts.tabs[#parts.tabs + 1] = child end
                        if frame.Plus == child then parts.plus = child end
                    elseif child:IsObjectType("EditBox") and child.clearButton then
                        parts.search = child
                    end
                    if child:GetLeft() and IsControl(child) then
                        local control = { frame = child, left = child:GetLeft(), right = child:GetRight(),
                            bottom = child:GetBottom(), top = child:GetTop() }
                        control.x, control.y = child:GetCenter()
                        if childRow then
                            local index = ns.Entry(childRow)
                            counts[box][index] = (counts[box][index] or 0) + 1
                            control.box, control.index, control.number = box, index, counts[box][index]
                            control.text, control.note = ns.Text(childRow)
                        end
                        controls[#controls + 1] = control
                    end
                    Walk(child, box, childRow)
                end
            end
        end
    end
    Walk(window)

    table.sort(boxes, function(a, b) return a:GetLeft() < b:GetLeft() end)
    local list, details = boxes[1], boxes[2]
    parts.details = details
    table.sort(parts.tabs, function(a, b) return a:GetLeft() < b:GetLeft() end)
    -- Back is the leftmost button between the search field and the list, also
    -- while it is disabled.
    if parts.search and list then
        for _, button in ipairs(buttons) do
            local _, y = button:GetCenter()
            if y and y < parts.search:GetBottom() and y > list:GetTop()
                and (not parts.back or button:GetLeft() < parts.back:GetLeft()) then
                parts.back = button
            end
        end
    end
    local middle = window:GetCenter()
    for _, control in ipairs(controls) do
        local name = control.frame:GetName()
        if name and name:find("^QuestieJourneyFrame_Tab_") then
            -- The tab to the settings is on the other edge, and no neighbor of
            -- the tabs on the right.
            control.region = control.x < middle and "link" or "side"
        elseif list and control.box == list then
            control.region = "list"
        elseif details and (control.box == details
            -- The buttons below the details.
            or (control.x >= details:GetLeft() and control.y <= details:GetTop())) then
            control.region = "details"
        elseif list and control.y <= list:GetTop() + TOOLBAR_HEIGHT then
            control.region = "toolbar"
        else
            control.region = "header"
        end
        -- Where the highlight is not put unasked: the tabs outside the window
        -- and the close button, where an A would leave.
        control.aside = control.region == "side" or control.region == "link"
            or control.frame == window.CloseButton
    end
    return controls, boxes, parts
end

-- What is needed to find a control again.
function ns.Remember(control)
    return { region = control.region, box = control.box, index = control.index, number = control.number,
        text = control.text, note = control.note, size = control.box and control.box:GetDataProviderSize(),
        x = control.x, y = control.y, aside = control.aside }
end

-- The control of a list entry that has its row on screen.
function ns.EntryControl(controls, box, index, number)
    local first
    for _, control in ipairs(controls) do
        if control.box == box and control.index == index then
            if control.number == number then return control end
            first = first or control
        end
    end
    return first
end

-- Whether the control lies inside a larger one of these, as Show Map does in a
-- row that is a link as a whole.
function ns.Nested(control, others)
    local area = (control.right - control.left) * (control.top - control.bottom)
    for _, other in ipairs(others) do
        if other.left <= control.left and other.right >= control.right and other.bottom <= control.bottom
            and other.top >= control.top and (other.right - other.left) * (other.top - other.bottom) > area then
            return true
        end
    end
    return false
end

-- The control nearest a place, one of the same region first. One set aside only
-- where the place was such a control, or nothing else is there.
function ns.Near(controls, at)
    local best, score
    for _, control in ipairs(controls) do
        local distance = (control.x - at.x) ^ 2 + (control.y - at.y) ^ 2
            + (control.region == at.region and 0 or 1e9) + (control.aside and not at.aside and 1e12 or 0)
        if not score or distance < score then best, score = control, distance end
    end
    return best
end

-- The list control whose entry is nearest to the remembered index.
function ns.NearEntry(controls, at)
    local best, score
    for _, control in ipairs(controls) do
        if control.box == at.box then
            local distance = math.abs(control.index - at.index)
            if not score or distance < score then best, score = control, distance end
        end
    end
    return best
end

local AXES = {
    left = { "x", -1, "left", "right", "bottom", "top" },
    right = { "x", 1, "left", "right", "bottom", "top" },
    up = { "y", 1, "bottom", "top", "left", "right" },
    down = { "y", -1, "bottom", "top", "left", "right" },
}

-- How far "to" is from "from" in a direction, or nothing if it is not that way.
-- It has to start past the middle of "from", or lie on it, as the close button
-- of a zone tab does.
local function Distance(from, to, direction)
    local along, sign, low, high, sideLow, sideHigh = unpack(AXES[direction])
    local ahead = (to[along] - from[along]) * sign
    if ahead <= 0.5 then return end
    local past
    if sign > 0 then past = to[low] >= from[along] else past = to[high] <= from[along] end
    local within = to.left >= from.left and to.right <= from.right and to.bottom >= from.bottom and to.top <= from.top
    local around = from.left >= to.left and from.right <= to.right and from.bottom >= to.bottom and from.top <= to.top
    if not (past or within or around) then return end
    local gap = math.max(0, to[sideLow] - from[sideHigh], from[sideLow] - to[sideHigh])
    local aside = along == "x" and math.abs(to.y - from.y) or math.abs(to.x - from.x)
    return ahead + ASIDE * gap + 0.1 * aside
end

-- The nearest control in a direction among those "accept" lets through.
function ns.Nearest(controls, from, direction, accept)
    local best, score
    for _, control in ipairs(controls) do
        if control.frame ~= from.frame and accept(control) then
            local distance = Distance(from, control, direction)
            if distance and (not score or distance < score) then best, score = control, distance end
        end
    end
    return best
end
