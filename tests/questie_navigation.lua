-- DeckCentered_Questie: moving, highlighting and selecting in My Journey.
-- Simulation only: see tests/lib/questie_mock.lua.
local Client = assert(loadfile("tests/lib/questie_client.lua"))()

local C, M, J
local function Fresh(tab, prepare)
    C = Client()
    M, J = C.M, C.J
    C.Open(tab)
    if prepare then prepare() end
    M.Settle()
    C.Has("open")
end
local function At() return C.ns.Highlighted() end
local DIRECTIONS
local function Tap(key)
    M.Tap(key)
    M.Frame()
    assert(#M.errors == 0, M.errors[1])
end
-- The mouse takes the highlight to a frame and leaves the window again.
local function Point(frame)
    M.Mouse(frame)
    M.Frame()
    M.Mouse(nil)
    M.Frame()
    assert(At() == frame, "not taken along")
end

-- 3.1 Every control a click activates is reached, and nothing else.
local function Index(frame)
    for index, other in ipairs(M.frames) do
        if other == frame then return index end
    end
end
-- Read from the model, not from the module.
local function Clickable()
    local found = {}
    for index, frame in ipairs(M.frames) do
        local inside, under = frame, false
        while inside do
            under = under or inside == QuestieJourneyFrame
            inside = inside.parent
        end
        if under and frame:IsVisible() and frame.click and not frame.disabled
            and (frame.scripts.OnClick or frame.kind == "EditBox" or frame.SetupMenu)
            and frame ~= QuestieJourneyFrame.resizeGrip and frame.parent ~= QuestieJourneyFrame.dragBar
            -- The tabs outside the window's edges.
            and not (frame.name and frame.name:find("^QuestieJourneyFrame_Tab_")) then
            found[index] = true
        end
    end
    return found
end
-- Follows every D-pad path from the first highlight, each in a client of its own.
local function Explore(name, tab, prepare)
    DIRECTIONS = DIRECTIONS or {}
    local paths, seen, count = { {} }, {}, 0
    Fresh(tab, prepare)
    DIRECTIONS = { GAMEPAD_DPAD_TOP, GAMEPAD_DPAD_BOTTOM, GAMEPAD_DPAD_LEFT, GAMEPAD_DPAD_RIGHT }
    local expected = Clickable()
    seen[Index(At())] = true
    local next = 1
    while paths[next] do
        local path = paths[next]
        next = next + 1
        for _, key in ipairs(DIRECTIONS) do
            Fresh(tab, prepare)
            for _, step in ipairs(path) do Tap(step) end
            Tap(key)
            local index = Index(At())
            assert(expected[index], name .. ": highlighted something that is no control")
            if not seen[index] then
                seen[index] = true
                local longer = { unpack(path) }
                longer[#longer + 1] = key
                paths[#paths + 1] = longer
            end
        end
    end
    for index in pairs(expected) do
        local frame = M.frames[index]
        assert(seen[index], ("%s: never reached %s at %s,%s %q"):format(name, frame.kind, tostring(frame.left),
            tostring(frame.bottom), tostring(frame.label or frame.name)))
        count = count + 1
    end
    return count
end

-- A short list, so that every row is on screen.
local function Short(page, keep)
    for index = #page.nodes, keep + 1, -1 do page.nodes[index] = nil end
    page.tree:Refresh()
end
local function Selected()
    Short(J.quests, 4)
    J.quests.tree:Row(2):Click()
    J.quests.tree:Row(3):Click()
end
assert(Explore("quests", nil, Selected) >= 12)
assert(Explore("overview", nil, function() J.quests.Show("overview") J.quests.categories:SetRows({
    { tiles = { function() end, function() end } }, { tiles = { function() end } } }) end) >= 5)
assert(Explore("history", "history", function()
    J.history.Add("one")
    J.history.Add("two")
    J.history.tree:Row(1):Click()
end) >= 6)

-- A control that vanishes gives way to another.
Fresh()
local close = J.quests.bar.buttons[2].close
Point(close)
Tap(GAMEPAD_FACE_BOTTOM)
assert(not close:IsVisible() and At() and At() ~= close and At():IsVisible())
Fresh()
Point(J.quests.bar.buttons[2])
J.quests.bar.buttons[2]:Hide()
M.Frame()
assert(At() and At():IsVisible())

-- 3.2 Each of the 101 entries is reached in order, and is always in view.
Fresh()
local tree = J.quests.tree
assert(At() == tree:Row(1), "starts on the list's first entry")
for index = 2, 101 do
    Tap(GAMEPAD_DPAD_BOTTOM)
    assert(At() == tree:Row(index) and At():IsVisible(), "down to " .. index)
    assert(At().node == J.quests.nodes[index])
end
Tap(GAMEPAD_DPAD_BOTTOM)
assert(At() == tree:Row(101), "nothing below the last")
for index = 100, 1, -1 do
    Tap(GAMEPAD_DPAD_TOP)
    assert(At() == tree:Row(index), "up to " .. index)
end
Tap(GAMEPAD_DPAD_TOP)
assert(At() ~= tree:Row(1) and At():GetBottom() > tree:GetTop(), "above the list")
-- Holding a direction keeps moving.
Point(tree:Row(1))
M.Press(GAMEPAD_DPAD_BOTTOM)
for _ = 1, 60 do M.Frame(0.05) end
M.Release(GAMEPAD_DPAD_BOTTOM)
M.Frame()
assert(At().node.quest > 10, "held: " .. tostring(At().node.quest))
-- An entry scrolled out of view by the mouse wheel is still where moving goes on.
Point(tree:Row(At():GetElementData()))
local index = At():GetElementData()
tree:SetScrollPercentage(0)
M.Settle()
assert(At() and At() == tree:Row(At():GetElementData()) and At():IsVisible(), "a scroll keeps the highlight in view")
assert(tree:GetScrollPercentage() == 0, "and the view where it is")
index = At():GetElementData()
Tap(GAMEPAD_DPAD_BOTTOM)
assert(At() == tree:Row(index + 1), "on from there")
-- Back from the details to the entry last used, also when it is out of view.
tree:Row(index + 1):Click()
M.Settle()
Tap(GAMEPAD_DPAD_RIGHT)
assert(At():GetLeft() >= 500, "into the details")
tree:SetScrollPercentage(0)
M.Settle()
Tap(GAMEPAD_DPAD_LEFT)
assert(At() == tree:Row(index + 1), "back to the entry")

-- Right from any row of the list leads into the details, also from the top row,
-- which is closer to the zone tabs.
for row = 1, 3 do
    Fresh()
    J.quests.tree:Row(2):Click()
    M.Settle()
    Point(J.quests.tree:Row(row))
    Tap(GAMEPAD_DPAD_RIGHT)
    assert(At():GetLeft() >= 500 and At():GetTop() < J.quests.tree:GetTop() + 1, "into the details from " .. row)
end

-- Long details scroll as the highlight goes down, past rows of text.
Fresh()
local rows = {}
for row = 1, 40 do rows[row] = {} end
rows[2] = { text = "top", onClick = function() end }
rows[30] = { text = "far", onClick = function() end }
J.quests.details:SetRows(rows)
M.Settle()
local details = J.quests.details
Point(details:Row(2).step)
Tap(GAMEPAD_DPAD_BOTTOM)
assert(details:Row(30) and At() == details:Row(30).step, "down to a link out of view")
Tap(GAMEPAD_DPAD_TOP)
assert(details:Row(2) and At() == details:Row(2).step, "and up again")
-- With no link further down the details stay as they were.
rows[30] = {}
details:SetRows(rows)
M.Settle()
Point(details:Row(2).step)
local position = details:GetScrollPercentage()
Tap(GAMEPAD_DPAD_BOTTOM)
assert(details:GetScrollPercentage() == position and At() == details:Row(2).step, "nothing below to scroll to")

-- A list that is filled frames after the window opened: the highlight waits for
-- it, and never starts on the close button.
local function Late(frames)
    C = Client()
    M, J = C.M, C.J
    J.slow = 8
    J.Open()
    for _ = 1, frames or 3 do M.Frame() end
    C.Has("open, the list still empty")
    assert(J.quests.tree:GetDataProviderSize() == 0)
    assert(At() and At() ~= QuestieJourneyFrame.CloseButton, "not on the close button")
end
Late()
M.Tap(GAMEPAD_FACE_BOTTOM)
M.Settle()
assert(QuestieJourneyFrame:IsShown(), "an early A closes nothing")
Late()
M.Settle()
assert(At() == J.quests.tree:Row(1), "on the first entry once it is there")
-- The player moved first: the highlight stays where it was taken.
Late()
Tap(GAMEPAD_DPAD_RIGHT)
local taken = At()
M.Settle()
assert(At() == taken, "left where the player took it")
-- Another zone, filled late.
Fresh()
J.slow = 8
Tap(GAMEPAD_TRIGGER_RIGHT)
M.Settle()
assert(J.quests.shown == "Westfall" and At() == J.quests.tree:Row(1) and At().node.text == "Westfall header")
-- The same list, filled anew while it has the highlight: the same entry.
Fresh()
Point(J.quests.tree:Row(4))
J.slow = 8
J.quests.Show("here")
M.Frame()
M.Frame()
assert(J.quests.tree:GetDataProviderSize() == 0 and At() ~= QuestieJourneyFrame.CloseButton)
M.Settle()
assert(At() == J.quests.tree:Row(4) and At().node.text == "here 3", "the entry it was on")

-- A on an overview tile opens a zone whose list is filled late: the highlight
-- moves to its first entry, unless the player moved before it was there.
local function OpenZone()
    Fresh()
    J.quests.Show("overview")
    M.Settle()
    Point(J.quests.categories:Row(1).tiles[1])
    J.slow = 12
    M.Tap(GAMEPAD_FACE_BOTTOM)
    assert(J.quests.shown == "zone1" and J.quests.tree:GetDataProviderSize() == 0)
    assert(At() and At() ~= QuestieJourneyFrame.CloseButton)
end
OpenZone()
M.Settle()
assert(At() == J.quests.tree:Row(1) and At().node.text == "zone1 header", "into the new list")
OpenZone()
local resting = At()
M.Tap(GAMEPAD_DPAD_RIGHT)
local chosen = At()
assert(chosen ~= resting and J.quests.tree:GetDataProviderSize() == 0, "moved before the list")
M.Settle()
assert(At() == chosen, "left where the player took it")

-- Closed with A on the close button, the window opens in the list again: the
-- next A must not close it once more. The same after B from that button.
for _, key in ipairs({ GAMEPAD_FACE_BOTTOM, GAMEPAD_FACE_RIGHT }) do
    Fresh()
    Point(QuestieJourneyFrame.CloseButton)
    Tap(key)
    assert(not QuestieJourneyFrame:IsShown())
    J.Open()
    M.Settle()
    assert(At() == J.quests.tree:Row(1), "in the list")
end

-- The side tabs and the tab to the settings lie outside the window. The D-pad
-- never goes there, from anywhere, as in the game's Character window: every
-- path above stayed inside, as none of the tabs counts as a control there.
local function IsSide(frame)
    for _, name in ipairs({ "quests", "history", "settings" }) do
        if frame == _G["QuestieJourneyFrame_Tab_" .. name .. "_Button"] then return true end
    end
    return false
end
local function Stays(key, step)
    local from = At()
    Tap(key)
    assert(At() == from, step .. ": moved to " .. tostring(At().label or At().name) .. " at " .. At():GetLeft())
end

-- Nothing is selected yet, so the details show nothing to go to.
Fresh()
assert(At() == J.quests.tree:Row(1))
Stays(GAMEPAD_DPAD_RIGHT, "right from the list without details")
Point(J.quests.tree:Row(5))
Stays(GAMEPAD_DPAD_RIGHT, "right from a quest without details")

-- What the player met: from the list into the details and on.
Fresh(nil, Selected)
Point(J.quests.tree:Row(2))
for _, key in ipairs({ GAMEPAD_DPAD_RIGHT, GAMEPAD_DPAD_TOP, GAMEPAD_DPAD_RIGHT, GAMEPAD_DPAD_RIGHT,
    GAMEPAD_DPAD_TOP, GAMEPAD_DPAD_RIGHT, GAMEPAD_DPAD_RIGHT }) do
    Tap(key)
    assert(not IsSide(At()), "on a side tab")
end
-- The right edge of the details.
Point(J.quests.details:Row(3).map)
Stays(GAMEPAD_DPAD_RIGHT, "right from the edge of the details")

-- Also not to a zone tab above and farther right than a wide row.
J.quests.tabs = { "here", "two", "three", "four", "five" }
J.quests.bar.Update()
M.Settle()
assert(J.quests.bar.plus:GetLeft() > J.quests.details:Row(2).step:GetCenter())
Point(J.quests.details:Row(2).step)
Stays(GAMEPAD_DPAD_RIGHT, "right from a wide row of the details")

-- The mouse on a side tab does not take the highlight there.
local before = At()
M.Mouse(QuestieJourneyFrame_Tab_history_Button)
M.Frame()
M.Mouse(nil)
M.Frame()
assert(At() == before, "taken onto a side tab")

-- The details go away under the highlight: it stays in the window.
Fresh(nil, Selected)
Point(J.quests.details:Row(2).step)
J.quests.details:SetRows({})
M.Settle()
assert(At() and not IsSide(At()) and At() ~= QuestieJourneyFrame.CloseButton, "fallen back on a side tab")

-- A list still being filled: no side tab, and right does not end on one.
local function Empty()
    C = Client()
    M, J = C.M, C.J
    J.slow = 12
    J.Open()
    for _ = 1, 3 do M.Frame() end
    assert(J.quests.tree:GetDataProviderSize() == 0)
    assert(At() and not IsSide(At()) and At() ~= QuestieJourneyFrame.CloseButton, "starts on a side tab")
end
Empty()
M.Tap(GAMEPAD_DPAD_RIGHT)
assert(not IsSide(At()), "right while empty")
M.Settle()
assert(not IsSide(At()), "stranded on a side tab")
-- A press with nowhere to go leaves the highlight waiting for the list.
Empty()
M.Tap(GAMEPAD_DPAD_BOTTOM)
M.Settle()
assert(At() == J.quests.tree:Row(1), "into the list once it is there")

-- With an empty list the highlight rests elsewhere, and A does there what a
-- click does.
Fresh("history")
assert(At() == J.history.picker, "on the filter")
Tap(GAMEPAD_FACE_BOTTOM)
M.Settle()
assert(M.Bound() == 4, "the choices are listed")
Fresh()
Tap(GAMEPAD_SHOULDER_RIGHT)
M.Settle()
assert(At() == J.history.picker)
Tap(GAMEPAD_FACE_BOTTOM)
M.Settle()
assert(M.Bound() == 4, "the choices are listed after RB")
local function NoQuests()
    for index = #J.quests.nodes, 1, -1 do J.quests.nodes[index] = nil end
    J.quests.tree:Refresh()
end
Fresh(nil, NoQuests)
assert(At() == J.quests.search, "on the search field")
Tap(GAMEPAD_FACE_BOTTOM)
assert(J.quests.search:HasFocus(), "the cursor is in the field")

-- The close button is not where the highlight goes unasked. Up from the
-- details, whose one button is at the top right, does not leap to it.
local function Close() return QuestieJourneyFrame.CloseButton end
Fresh()
J.quests.details:SetRows({ { onShowMap = function() end } })
M.Settle()
Point(J.quests.details:Row(1).map)
Tap(GAMEPAD_DPAD_TOP)
assert(At() ~= Close(), "up from the details to the close button")
-- A highlight that vanishes with its page does not fall back there, though it
-- is the only other control beside the search field.
Fresh()
Point(J.quests.search)
J.Select("history")
M.Settle()
assert(At() and At() ~= Close(), "fallen back on the close button")
-- With an empty list and Back to go to, it waits on the search field.
Fresh()
Point(J.quests.tree:Row(2))
Tap(GAMEPAD_FACE_BOTTOM)
Point(J.quests.details:Row(2).step)
Tap(GAMEPAD_FACE_BOTTOM)
assert(J.quests.backButton:IsEnabled())
for index = #J.quests.nodes, 1, -1 do J.quests.nodes[index] = nil end
J.slow = 30
J.quests.Show("here")
M.Frame()
M.Frame()
assert(At() == J.quests.search, "not on Back")

-- The mouse on a tab outside the window keeps that tab's tooltip, also while
-- the highlighted control has one.
for _, tab in ipairs({ "settings", "history" }) do
    Fresh()
    Point(J.quests.bar.buttons[1])
    local own = _G["QuestieJourneyFrame_Tab_" .. tab .. "_Button"]
    M.Mouse(own)
    M.Settle()
    assert(GameTooltip.shown and GameTooltip.text == tab, "the tab's tooltip: " .. tostring(GameTooltip.text))
    assert(At() == J.quests.bar.buttons[1] and own.hovered)
    M.Mouse(nil)
    M.Settle()
end

-- 3.3 One control looks hovered at a time, as under the mouse.
local function Hovered()
    local count = 0
    for _, frame in ipairs(M.frames) do
        if frame:IsVisible() and (frame.look == "hover" or frame.hovered and not frame.look or frame.locked) then
            count = count + 1
        end
    end
    return count
end
-- The model's rows look hovered by their own scripts.
Fresh()
tree = J.quests.tree
assert(At().look == "hover" and At().locked and Hovered() == 1)
Tap(GAMEPAD_DPAD_BOTTOM)
assert(At().look == "hover" and tree:Row(1).look == nil and not tree:Row(1).locked and Hovered() == 1)
Tap(GAMEPAD_FACE_BOTTOM)
assert(At() == tree:Row(2) and At().look == "active", "the selected look wins")
Tap(GAMEPAD_DPAD_BOTTOM)
Tap(GAMEPAD_DPAD_BOTTOM)
assert(tree:Row(2).look == "active" and tree:Row(4).look == "hover" and At() == tree:Row(4))
-- A refresh takes the hover, which comes back.
tree:ReinitializeFrames()
assert(tree:Row(4).look == nil)
M.Frame()
assert(tree:Row(4).look == "hover" and Hovered() == 1)
-- Rows reused for other entries do not keep it.
tree:SetScrollPercentage(1)
M.Settle()
assert(Hovered() == 1 and At():IsVisible() and At().look == "hover", "one of those in view")
tree:SetScrollPercentage(0)
M.Settle()
Point(tree:Row(4))
-- A mouse movement takes the highlight along.
M.Mouse(tree:Row(8))
M.Frame()
assert(At() == tree:Row(8) and tree:Row(8).look == "hover" and tree:Row(4).look == nil and Hovered() == 1)
tree:ReinitializeFrames()
M.Frame()
assert(Hovered() == 1 and tree:Row(8).look == "hover")
Tap(GAMEPAD_DPAD_BOTTOM)
assert(At() == tree:Row(9), "on from where the mouse was")
-- The cursor still rests on row 8.
assert(Hovered() == 1 and tree:Row(8).look == nil)
tree:ReinitializeFrames()
M.Frame()
assert(Hovered() == 1 and tree:Row(8).look == nil, "also after a refresh under it")
M.Mouse(nil)
M.Frame()
assert(At() == tree:Row(9) and Hovered() == 1)
-- The tooltip is hidden after A, until the highlight moves.
Point(J.quests.bar.buttons[2])
assert(GameTooltip.shown and GameTooltip.text == "Westfall")
Tap(GAMEPAD_FACE_BOTTOM)
assert(not GameTooltip.shown and At() == J.quests.bar.buttons[2])
tree:ReinitializeFrames()
M.Settle()
assert(not GameTooltip.shown, "also after a refresh")
Tap(GAMEPAD_DPAD_LEFT)
assert(GameTooltip.shown and GameTooltip.text == "here" and Hovered() == 1)
-- Where the window loses the controller, nothing looks hovered; it comes back.
M.foreign[GAMEPAD_FACE_BOTTOM] = "OTHER"
M.Settle()
C.Free("another has A")
assert(not At() and Hovered() == 0 and not GameTooltip.shown)
M.foreign[GAMEPAD_FACE_BOTTOM] = nil
M.Settle()
assert(At() == J.quests.bar.buttons[1] and Hovered() == 1)

-- 3.4 Moving alone changes neither the details nor Questie's Back.
Fresh()
local quests = J.quests
tree = quests.tree
for _ = 1, 3 do Tap(GAMEPAD_DPAD_BOTTOM) end
assert(quests.current == nil and #quests.back == 0)
Tap(GAMEPAD_FACE_BOTTOM)
assert(quests.current.node == quests.nodes[4] and #quests.back == 0 and At() == tree:Row(4))
-- A link, and back over the Back arrow.
Point(quests.details:Row(2).step)
Tap(GAMEPAD_FACE_BOTTOM)
assert(quests.current.name == "giver" and #quests.back == 1 and At() and At():IsVisible())
Point(quests.backButton)
Tap(GAMEPAD_FACE_BOTTOM)
assert(quests.current.node == quests.nodes[4] and #quests.back == 0)
assert(At() and At() ~= quests.backButton, "a disabled arrow gives way")
-- A footer button.
Point(quests.details.footer.buttons[2])
Tap(GAMEPAD_FACE_BOTTOM)
assert(J.clicks[#J.clicks] == "footer 2" and At() == quests.details.footer.buttons[2])
-- A header collapses and expands and stays highlighted.
Point(tree:Row(1))
Tap(GAMEPAD_FACE_BOTTOM)
assert(tree:GetDataProviderSize() == 1 and At() == tree:Row(1))
Tap(GAMEPAD_FACE_BOTTOM)
assert(tree:GetDataProviderSize() == 101 and At() == tree:Row(1))
-- A row that opens another page.
quests.nodes[2].source = "Duskwood"
tree:Refresh()
M.Settle()
Point(tree:Row(2))
Tap(GAMEPAD_FACE_BOTTOM)
assert(quests.shown == "Duskwood" and #quests.tabs == 3 and At() and At():IsVisible())
-- Closing a tab.
Point(quests.bar.buttons[3].close)
Tap(GAMEPAD_FACE_BOTTOM)
assert(#quests.tabs == 2 and quests.shown == "here" and At():IsVisible())
-- A side tab, and the window has the controller on the other page.
Tap(GAMEPAD_SHOULDER_RIGHT)
assert(J.selectedTab == "history" and At() and not IsSide(At()))
C.Has("on History")
-- A dropdown is not clicked: its menu is the game's.
Point(J.history.picker)
Tap(GAMEPAD_FACE_BOTTOM)
M.Settle()
-- Its choices are in the controller list, which B closes.
assert(M.Bound() == 4, "the list has the controller")
Tap(GAMEPAD_FACE_RIGHT)
M.Settle()
C.Has("after the list")
-- A field gets the cursor.
Tap(GAMEPAD_SHOULDER_LEFT)
Point(quests.search)
Tap(GAMEPAD_FACE_BOTTOM)
assert(quests.search:HasFocus())
assert(#M.game == 0 and #M.fell == 0 and #M.errors == 0)

-- Without the controller, what is under the mouse keeps its hover.
Fresh()
tree = J.quests.tree
M.Mouse(tree:Row(8))
M.Frame()
M.foreign[GAMEPAD_FACE_BOTTOM] = "OTHER"
M.Settle()
C.Free("another has A")
assert(tree:Row(8).look == "hover", "the mouse's own hover stays")
M.foreign[GAMEPAD_FACE_BOTTOM] = nil

-- A refresh that moves entries keeps the same entry highlighted.
local function Moved(change)
    Fresh()
    quests, tree = J.quests, J.quests.tree
    Point(tree:Row(4))
    assert(At().node.text == "here 3")
    change(quests.nodes)
    tree:Refresh()
    M.Frame()
    M.Frame()
    assert(At() and At().node.text == "here 3" and At().look == "hover" and Hovered() == 1)
    Tap(GAMEPAD_FACE_BOTTOM)
    assert(quests.current.node.text == "here 3")
end
Moved(function(nodes) table.insert(nodes, 2, { text = "new", quest = 0 }) end)
-- As many entries as before, in another order.
Moved(function(nodes) nodes[4], nodes[70] = nodes[70], nodes[4] end)
Moved(function(nodes) table.insert(nodes, 2, table.remove(nodes)) end)
-- An entry that is gone gives way to the one in its place.
Fresh()
quests, tree = J.quests, J.quests.tree
Point(tree:Row(4))
table.remove(quests.nodes, 4)
tree:Refresh()
M.Settle()
assert(At() == tree:Row(4) and At().node.text == "here 4" and Hovered() == 1)

-- The highlight is in view after the content was replaced and after the window
-- is opened again with the list elsewhere, and A never acts on what was not
-- shown highlighted.
Fresh()
quests, tree = J.quests, J.quests.tree
tree:SetScrollPercentage(0.5)
M.Settle()
Point(tree:Row(51))
local entry = At().node.text
for position = 2, #quests.nodes do quests.nodes[position] = { text = "other " .. position, quest = position } end
tree:Refresh()
tree:SetScrollPercentage(0)
M.Settle()
assert(At() and At():IsVisible() and At().look == "hover" and Hovered() == 1, "after other content")
Tap(GAMEPAD_FACE_BOTTOM)
assert(quests.current.node == At().node)
Fresh()
quests, tree = J.quests, J.quests.tree
tree:SetScrollPercentage(0.5)
M.Settle()
Point(tree:Row(51))
entry = At().node.text
QuestieJourneyFrame:Hide()
M.Settle()
tree:SetScrollPercentage(0)
C.Open()
assert(At() and At():IsVisible() and At().node.text == entry, "scrolled back to the entry")
-- A in the very frame in which another entry came under the highlight.
Fresh()
quests, tree = J.quests, J.quests.tree
Point(tree:Row(4))
table.remove(quests.nodes, 4)
tree:Refresh()
M.Tap(GAMEPAD_FACE_BOTTOM)
assert(quests.current == nil, "not the entry that was not shown")
M.Settle()
Tap(GAMEPAD_FACE_BOTTOM)
assert(quests.current.node.text == "here 4")

-- Stacked tiles of one row are each reached.
local function Stacked()
    J.quests.Show("overview")
    local none = function() end
    J.quests.categories:SetRows({ { stacked = true, tiles = { none, none } }, { stacked = true, tiles = { none, none } } })
end
Explore("stacked", nil, Stacked)
Fresh(nil, Stacked)
local categories = J.quests.categories
local function Tile(row, side) return categories:Row(row).tiles[side] end
Point(Tile(1, 1))
for _, step in ipairs({ { 1, 2 }, { 2, 1 }, { 2, 2 } }) do
    Tap(GAMEPAD_DPAD_BOTTOM)
    assert(At() == Tile(step[1], step[2]), "down")
end
for _, step in ipairs({ { 2, 1 }, { 1, 2 }, { 1, 1 } }) do
    Tap(GAMEPAD_DPAD_TOP)
    assert(At() == Tile(step[1], step[2]), "up")
end

-- Rows with a small button inside the one that fills them: down and up go from
-- link to link, left and right to the button.
local function Nested()
    local none = function() end
    local rows = {}
    for index = 1, 4 do
        rows[index] = { text = "npc " .. index, onClick = none, onShowMap = none, nested = true }
    end
    J.quests.details:SetRows(rows)
end
Explore("nested", nil, Nested)
Fresh(nil, Nested)
local npc = J.quests.details
Point(npc:Row(1).step)
for index = 2, 4 do
    Tap(GAMEPAD_DPAD_BOTTOM)
    assert(At() == npc:Row(index).step, "down to link " .. index)
end
for index = 3, 1, -1 do
    Tap(GAMEPAD_DPAD_TOP)
    assert(At() == npc:Row(index).step, "up to link " .. index)
end
Tap(GAMEPAD_DPAD_RIGHT)
assert(At() == npc:Row(1).map, "to its button")
Tap(GAMEPAD_DPAD_BOTTOM)
assert(At() == npc:Row(2).step, "on to the next link")
Tap(GAMEPAD_DPAD_RIGHT)
Tap(GAMEPAD_DPAD_LEFT)
assert(At() == npc:Row(2).step, "and back")

-- An entry that moved out of view is found between rows of other heights.
local function Tall(far)
    local rows = {}
    for index = 1, 30 do
        rows[index] = { text = "row " .. index, onClick = function() end, height = index > 10 and 160 or 50 }
    end
    rows[far].text = "far"
    return rows
end
for _, place in ipairs({ 11, 12, 14, 16 }) do
    Fresh()
    local details = J.quests.details
    details:SetRows(Tall(25))
    details:ScrollToElementDataIndex(25, ScrollBoxConstants.AlignNearest, 0, true)
    M.Settle()
    Point(details:Row(25).step)
    details:SetRows(Tall(place))
    M.Settle()
    assert(details:Row(place) and At() == details:Row(place).step, "found at " .. place)
end

-- A clicks nothing but the control that was shown highlighted.
local function Footer()
    Fresh()
    J.quests.tree:Row(2):Click()
    M.Settle()
    return J.quests.details.footer.buttons
end
local buttons = Footer()
Point(buttons[2])
buttons[2]:Hide()
M.Tap(GAMEPAD_FACE_BOTTOM)
assert(#J.clicks == 0, "not the neighbor of a hidden button")
M.Settle()
assert(At() == buttons[1])
Tap(GAMEPAD_FACE_BOTTOM)
assert(J.clicks[#J.clicks] == "footer 1")
buttons = Footer()
Point(buttons[2])
buttons[2]:SetEnabled(false)
Tap(GAMEPAD_FACE_BOTTOM)
assert(#J.clicks == 0 and At() == buttons[1], "not the neighbor of a disabled button")
Tap(GAMEPAD_FACE_BOTTOM)
assert(J.clicks[#J.clicks] == "footer 1")
-- The small button goes, the row stays.
Fresh()
local clicked = 0
local function Giver(map)
    return { { text = "giver", onClick = function() clicked = clicked + 1 end, onShowMap = map, nested = true } }
end
J.quests.details:SetRows(Giver(function() end))
M.Settle()
Point(J.quests.details:Row(1).map)
J.quests.details:SetRows(Giver())
M.Tap(GAMEPAD_FACE_BOTTOM)
M.Settle()
assert(clicked == 0 and At() == J.quests.details:Row(1).step, "not the row in its place")

-- A press never takes the highlight the opposite way, also not to the control
-- last used in another region.
local function Press(key, where)
    local x, y = At():GetCenter()
    Tap(key)
    local newX, newY = At():GetCenter()
    local ahead = ({ [GAMEPAD_DPAD_LEFT] = x - newX, [GAMEPAD_DPAD_RIGHT] = newX - x,
        [GAMEPAD_DPAD_TOP] = newY - y, [GAMEPAD_DPAD_BOTTOM] = y - newY })[key]
    local stayed = x == newX and y == newY
    assert(stayed or ahead > 0, ("%s: %s from %s,%s went to %s,%s"):format(where, key, x, y, newX, newY))
end
local UP, DOWN, LEFT, RIGHT = GAMEPAD_DPAD_TOP, GAMEPAD_DPAD_BOTTOM, GAMEPAD_DPAD_LEFT, GAMEPAD_DPAD_RIGHT
for name, path in pairs({
    ["from the list"] = { DOWN, LEFT, RIGHT, DOWN, LEFT },
    ["from the search"] = { LEFT, LEFT, UP, UP, LEFT },
    ["from the header"] = { UP, UP, DOWN, DOWN, LEFT },
}) do
    Fresh()
    for _, key in ipairs(path) do Press(key, name) end
end
-- A long walk, the same every run, over a short list so that no press scrolls.
for _, tab in ipairs({ "quests", "history" }) do
    Fresh(tab, function()
        if tab == "quests" then
            Selected()
        else
            J.history.Add("one")
            J.history.Add("two")
            J.history.tree:Row(1):Click()
        end
    end)
    local seed = 1
    for step = 1, 3000 do
        seed = (seed * 75 + 74) % 65537
        Press(({ UP, DOWN, LEFT, RIGHT })[math.floor(seed / 16384) % 4 + 1], tab .. " walk " .. step)
    end
end

-- An error in Questie's hover or click releases the buttons until the window is
-- shown again.
for _, script in ipairs({ "OnEnter", "OnClick" }) do
    Fresh()
    tree = J.quests.tree
    local row = tree:Row(2)
    local good = row.scripts[script]
    row.scripts[script] = function() error("Questie " .. script) end
    M.Tap(GAMEPAD_DPAD_BOTTOM)
    M.Frame()
    if script == "OnClick" then M.Tap(GAMEPAD_FACE_BOTTOM) end
    for _ = 1, 3 do M.Frame() end
    assert(#M.errors > 0 and M.errors[1]:find("Questie " .. script, 1, true))
    C.Free(script .. " raised")
    row.scripts[script] = good
    QuestieJourneyFrame:Hide()
    for _ = 1, 3 do M.Frame() end
    M.errors[1] = nil
    for position = #M.errors, 1, -1 do M.errors[position] = nil end
    C.Open()
    C.Has("shown again after " .. script)
end

---------------------------------------------------------------------------
-- The right stick: the highlight keeps to the side it scrolls.
---------------------------------------------------------------------------
local clicked
-- Long details with text only, but for a link in each of the rows "links".
local function Text(...)
    local rows = {}
    for row = 1, 40 do rows[row] = {} end
    for _, row in ipairs({ ... }) do
        rows[row] = { text = "link " .. row, onClick = function() clicked = clicked + 1 end }
    end
    return rows
end
local function Shows(rows)
    J.quests.details:SetRows(rows)
    M.Settle()
end
local function Stays(box, percentage, step)
    assert(box:GetScrollPercentage() == percentage, step .. ": view at " .. box:GetScrollPercentage())
end

-- The entry leaves the list: a visible one is highlighted, the nearest. The
-- selected quest and the details stay.
Fresh()
local quests = J.quests
local tree = quests.tree
quests.tree:Row(2):Click()
M.Settle()
local selected, current, built = quests.selected, quests.current, J.shown
Point(tree:Row(3))
C.Stick(-1, 0.5)
assert(not tree:Row(3) and At() and At():IsVisible(), "a visible entry")
local first = At():GetElementData()
assert(not tree:Row(first - 1), "the nearest")
assert(quests.selected == selected and quests.current == current and J.shown == built, "the selection stays")
Stays(quests.details, 0, "the details")
Tap(GAMEPAD_DPAD_BOTTOM)
assert(At() == tree:Row(first + 1), "on from there")

-- Only text is left in the details: no highlight, not one in the list, and the
-- stick keeps scrolling the details.
local function FarDown(...)
    Fresh()
    clicked = 0
    quests, tree = J.quests, J.quests.tree
    Shows(Text(...))
    Point(quests.details:Row(2).step)
    C.Stick(-1, 10)
    Stays(quests.details, 1, "to the end")
    assert(not At(), "nothing to highlight")
end
FarDown(2)
Stays(tree, 0, "the list")
assert(M.ScrollHints()[1].point[2] == quests.details.bar.Track.Thumb, "the icon stays")
C.Stick(1, 0.2)
assert(quests.details:GetScrollPercentage() < 1 and not At(), "still the details")
Stays(tree, 0, "the list")
C.Stick(1, 10)
assert(At() == quests.details:Row(2).step, "back once it is there again")

-- D-pad moves on from the remembered link and shows the result.
FarDown(2, 20)
Tap(GAMEPAD_DPAD_BOTTOM)
assert(quests.details:Row(20) and At() == quests.details:Row(20).step and clicked == 0, "D-pad down")
-- A brings the remembered link back and activates nothing.
FarDown(2)
Tap(GAMEPAD_FACE_BOTTOM)
assert(quests.details:Row(2) and At() == quests.details:Row(2).step and clicked == 0, "A shows it")
Tap(GAMEPAD_FACE_BOTTOM)
assert(clicked == 1, "and then A activates it")
-- X does nothing.
FarDown(2)
Tap(GAMEPAD_FACE_LEFT)
M.Settle()
Stays(quests.details, 1, "X")
assert(not At() and clicked == 0 and #J.maps == 0, "X")
-- B acts as from the link's place.
FarDown(2)
Tap(GAMEPAD_FACE_RIGHT)
assert(At() == tree:Row(1) and QuestieJourneyFrame:IsShown(), "B to the list")
Stays(quests.details, 1, "B")

-- The view is not pulled back, also after the controller was elsewhere.
FarDown(2)
M.Settle()
Stays(quests.details, 1, "a while later")
M.core.WheelIsOpen = function() return true end
M.core.ClaimInput("wheel")
M.Settle()
M.core.WheelIsOpen = function() return false end
M.Settle()
C.Has("after the wheel")
Stays(quests.details, 1, "after the wheel")
assert(not At(), "after the wheel")
-- Nor by Questie laying the same rows out again.
local rows = Text(2)
Fresh()
quests = J.quests
Shows(rows)
Point(quests.details:Row(2).step)
C.Stick(-1, 10)
Shows({ unpack(rows) })
Stays(quests.details, 1, "a late layout")
assert(not At(), "a late layout")

-- Also when the controller is taken before the module's next frame.
Fresh()
tree = J.quests.tree
Point(tree:Row(2))
C.Stick(-1, 0.5, true)
local position = tree:GetScrollPercentage()
assert(position > 0)
M.core.WheelIsOpen = function() return true end
M.core.ClaimInput("wheel")
M.Settle()
M.core.WheelIsOpen = function() return false end
M.Settle()
Stays(tree, position, "taken at once")
assert(At() and At():IsVisible(), "taken at once")

-- A link is gone with other content: another control, as without the scroll.
-- Also after a step that brought no new row.
for name, seconds in pairs({ ["no new row"] = 0.01, ["far down"] = 10 }) do
    Fresh()
    quests, tree = J.quests, J.quests.tree
    Shows(Text(2))
    Point(quests.details:Row(2).step)
    C.Stick(-1, seconds)
    Shows(Text())
    assert(At() and At():IsVisible() and At():GetLeft() < 500, name .. ": falls back")
end

-- Y and the tabs show other content, with a highlight again.
Fresh()
quests = J.quests
quests.tree:Row(2):Click()
M.Settle()
quests.Open("giver")
Shows(Text(2))
Point(quests.details:Row(2).step)
C.Stick(-1, 10)
assert(not At())
Tap(GAMEPAD_FACE_TOP)
M.Settle()
assert(quests.current.node and At() and At():IsVisible(), "Y")
FarDown(2)
Tap(GAMEPAD_TRIGGER_RIGHT)
M.Settle()
assert(At() == J.quests.tree:Row(1), "a zone tab")
FarDown(2)
Tap(GAMEPAD_SHOULDER_RIGHT)
M.Settle()
assert(At() == J.history.picker, "a side tab")
-- Shown again, the window has a highlight.
FarDown(2)
QuestieJourneyFrame:Hide()
M.Settle()
C.Open()
assert(At() and At():IsVisible(), "shown again")

-- Once the player has moved the highlight, an earlier step counts no more: a
-- scroll that is not the stick's, as by the mouse wheel, moves it as ever.
for name, move in pairs({
    ["D-pad"] = function()
        Tap(GAMEPAD_DPAD_LEFT)
        Tap(GAMEPAD_DPAD_RIGHT)
    end,
    mouse = function()
        Point(J.quests.tree:Row(1))
        Point(J.quests.details:Row(2).step)
    end,
}) do
    Fresh()
    quests = J.quests
    Shows(Text(2))
    Point(quests.details:Row(2).step)
    C.Stick(-1, 0.01)
    move()
    assert(At() == quests.details:Row(2).step, name .. ": back on the link")
    quests.details:SetScrollPercentage(1)
    M.Settle()
    assert(At() and At():IsVisible() and At():GetLeft() < 500, name .. ": to the list, as without the step")
end
-- Nor does it keep the view from the highlight as the controller is given back.
Fresh()
tree = J.quests.tree
Point(tree:Row(2))
C.Stick(-1, 0.1)
Tap(GAMEPAD_DPAD_BOTTOM)
local entry = At().node
M.core.WheelIsOpen = function() return true end
M.core.ClaimInput("wheel")
M.Settle()
tree:SetScrollPercentage(1)
M.core.WheelIsOpen = function() return false end
M.Settle()
assert(At() and At().node == entry, "back to the highlighted entry")

-- A button below the details is of their side.
Fresh()
quests = J.quests
Shows(Text(2))
quests.details.footer:Show()
M.Settle()
Point(quests.details:Row(2).step)
C.Stick(-1, 10)
assert(At() == quests.details.footer.buttons[1] or At() == quests.details.footer.buttons[2], "the footer")
Stays(quests.tree, 0, "the list")

io.write("questie navigation: ok\n")
