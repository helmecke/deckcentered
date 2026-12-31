-- tests/lib/questie_mock.lua reproduces what the Questie module has to cope
-- with: rows whose hover an update takes away, reused row frames, and a filter
-- whose choices are listed only while its menu is open.
local World = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()
local M = World()
local J = assert(loadfile("tests/lib/questie_mock.lua"))()(M)

J.Open()
assert(QuestieJourneyFrame:IsVisible() and QuestieJourneyFrame_Tab_history_Button and J.quests.tree)

-- An update gives the hover back to the real mouse.
local tree = J.quests.tree
local row = tree:Row(2)
row.scripts.OnEnter(row)
assert(row.look == "hover")
tree:ReinitializeFrames()
assert(row.look == nil, "the update takes the hover")
M.Mouse(row)
tree:ReinitializeFrames()
assert(row.look == "hover", "the mouse keeps it")
row:Click()
assert(row.look == "active", "the selected look wins")
M.Mouse(nil)

-- Frames are reused for other rows.
tree:ScrollToElementDataIndex(60, ScrollBoxConstants.AlignNearest, 0, true)
assert(row.node.text ~= "here 1" and tree:Row(2) == nil and tree:Row(60).text == "here 59")

-- The filter's generator lists its choices only while the menu is open.
J.Select("history")
local picker, choices = J.history.picker, {}
local root = { SetScrollMode = function() end, CreateButton = function(_, text) choices[#choices + 1] = text end }
picker.menuGenerator(picker, root)
assert(#choices == 0)
function picker:IsMenuOpen() return true end
picker.menuGenerator(picker, root)
assert(#choices == 4 and choices[4] == "Notes")

io.write("questie model: ok\n")
