-- What the controller can highlight in My Journey, and where the D-pad goes
-- from one control to another. The window is read anew each time: Questie
-- refreshes it and reuses its rows, so no frame is kept.
local _, ns = ...

-- The row above the panes that holds Back, Forward and History's buttons.
local TOOLBAR_HEIGHT = 40

-- The index of the entry a row of a list shows. The data of Questie's list is
-- that number itself, and its data provider cannot look one up.
function ns.Entry(row)
    local data = row:GetElementData()
    if type(data) == "number" then return data end
    return row:GetElementDataIndex()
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
