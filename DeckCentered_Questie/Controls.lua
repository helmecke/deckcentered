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

-- Scrolls an entry into view at once.
function ns.Reveal(box, index)
    box:ScrollToElementDataIndex(index, ScrollBoxConstants.AlignNearest, 0, true)
end

-- A dropdown is a button with a menu of the game's in place of an OnClick.
function ns.IsDropdown(frame)
    return frame.SetupMenu ~= nil
end

-- What a mouse click activates. Back and Forward are disabled while there is
-- nothing to go to, and a details row without a link does not take the mouse.
-- The divider and the scroll bars act on mouse down, not on a click.
local function IsControl(frame)
    if not frame:IsMouseClickEnabled() then return false end
    if frame:IsObjectType("EditBox") or ns.IsDropdown(frame) then return true end
    return frame:IsObjectType("Button") and frame:IsEnabled() and frame:GetScript("OnClick") ~= nil
end

-- Every control has its frame, rectangle and region. One in a list also has
-- the list, the index of its entry and its number within the row. The second
-- value holds the lists from left to right.
function ns.ReadControls(window)
    local controls, boxes, counts = {}, {}, {}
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
                    if child:GetLeft() and IsControl(child) then
                        local control = { frame = child, left = child:GetLeft(), right = child:GetRight(),
                            bottom = child:GetBottom(), top = child:GetTop() }
                        control.x, control.y = child:GetCenter()
                        if childRow then
                            local index = ns.Entry(childRow)
                            counts[box][index] = (counts[box][index] or 0) + 1
                            control.box, control.index, control.number = box, index, counts[box][index]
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
    for _, control in ipairs(controls) do
        local name = control.frame:GetName()
        if name and name:find("^QuestieJourneyFrame_Tab_") then
            control.region = "side"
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
    end
    return controls, boxes
end

-- What is needed to find a control again.
function ns.Remember(control)
    return { region = control.region, box = control.box, index = control.index, number = control.number,
        x = control.x, y = control.y }
end

-- The remembered control: a list entry by its index, another by its region and
-- place. Returns nothing for an entry that is only scrolled out of view.
function ns.FindControl(controls, at)
    if at.box and at.box:IsVisible() and at.index <= at.box:GetDataProviderSize() then
        local first, shown
        for _, control in ipairs(controls) do
            if control.box == at.box and control.index == at.index then
                if control.number == at.number then return control end
                first = first or control
            end
        end
        for _, row in ipairs({ at.box:GetScrollTarget():GetChildren() }) do
            shown = shown or (row:IsShown() and row.GetElementData and ns.Entry(row) == at.index)
        end
        if first or not shown then return first end
    end
    local best, score
    for _, control in ipairs(controls) do
        -- The same region comes first.
        local distance = (control.x - at.x) ^ 2 + (control.y - at.y) ^ 2
            + (control.region == at.region and 0 or 1e9)
        if not score or distance < score then best, score = control, distance end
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
