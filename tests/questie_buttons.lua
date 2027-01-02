-- DeckCentered_Questie: the buttons besides the D-pad and A, text fields, notes
-- and History's filter. Simulation only: see tests/lib/questie_mock.lua.
local Client = assert(loadfile("tests/lib/questie_client.lua"))()

local C, M, J
local function Fresh(tab, spec)
    C = Client(spec)
    M, J = C.M, C.J
    C.Open(tab)
    M.Settle()
    C.Has("open")
end
local function At() return C.ns.Highlighted() end
local function Tap(key)
    M.Tap(key)
    M.Frame()
    M.Frame()
    assert(#M.errors == 0, M.errors[1])
end
local function Point(frame)
    M.Mouse(frame)
    M.Frame()
    M.Mouse(nil)
    M.Frame()
    assert(At() == frame, "not taken along")
end
local function Press(frame)
    Point(frame)
    Tap(GAMEPAD_FACE_BOTTOM)
end
local function Open() return QuestieJourneyFrame:IsShown() end
local function Closed(step)
    M.Settle()
    assert(not Open(), step .. ": still open")
    C.Free(step)
end

-- The footer's labels, as shown below the window.
local function Footer()
    local texts = {}
    for _, frame in ipairs(M.frames) do
        if frame.prompts and frame:IsVisible() then
            for _, slot in ipairs(frame.prompts) do
                if slot.label:IsShown() then texts[#texts + 1] = slot.label.text end
            end
        end
    end
    return table.concat(texts, ", ")
end
-- The shown button icon of a key, at the tabs or the search field.
local function Hint(key)
    for _, frame in ipairs(M.frames) do
        if frame.icon and frame.strata == "FULLSCREEN_DIALOG" and frame:IsVisible()
            and frame.icon.atlas == M.iconSet .. "-" .. key then
            return frame
        end
    end
end
local function Grey(key) return assert(Hint(key), "no hint for " .. key).icon.desaturated end

-- A quest is selected and the link to the giver followed or not.
local function Select()
    Press(J.quests.tree:Row(2))
end
local function Link()
    Select()
    return J.quests.details:Row(2).step
end

---------------------------------------------------------------------------
-- 4.1 B and Y
---------------------------------------------------------------------------
Fresh()
local link = Link()
Point(J.quests.tree:Row(3))
Tap(GAMEPAD_DPAD_RIGHT)
assert(At():GetLeft() >= 500, "into the details " .. At():GetLeft() .. "," .. At():GetBottom())
Tap(GAMEPAD_FACE_RIGHT)
assert(Open() and At() == J.quests.tree:Row(3), "back to the entry used last")
Tap(GAMEPAD_FACE_RIGHT)
Closed("B on the list")
-- From a link and a footer button, without the list used before.
for _, control in ipairs({ function() return J.quests.details:Row(2).step end,
    function() return J.quests.details.footer.buttons[1] end }) do
    Fresh()
    Select()
    Point(control())
    Tap(GAMEPAD_FACE_RIGHT)
    assert(Open() and At():GetRight() <= 499, "to the list")
    Tap(GAMEPAD_FACE_RIGHT)
    Closed("B twice from the details")
end
-- Every other place closes at once.
for name, place in pairs({
    zone = function() return J.quests.bar.buttons[1] end,
    search = function() return J.quests.search end,
}) do
    Fresh()
    Point(place())
    Tap(GAMEPAD_FACE_RIGHT)
    Closed("B from " .. name)
end
Fresh("history")
Point(J.history.noteButton)
Tap(GAMEPAD_FACE_RIGHT)
Closed("B from the toolbar")

Fresh()
local quests = J.quests
Tap(GAMEPAD_FACE_TOP)
assert(Open() and quests.current == nil and not Footer():find("Previous"), "nothing to go back to")
link = Link()
local first = quests.current.node
Press(link)
assert(quests.current.name == "giver" and Footer():find("Previous"))
Tap(GAMEPAD_FACE_TOP)
assert(quests.current.node == first and #quests.back == 0, "the quest before")
Tap(GAMEPAD_FACE_TOP)
assert(quests.current.node == first and Open())
C.Has("after Y")

---------------------------------------------------------------------------
-- 4.2 LB, RB, LT and RT
---------------------------------------------------------------------------
Fresh()
quests = J.quests
assert(Grey(GAMEPAD_SHOULDER_LEFT) and not Grey(GAMEPAD_SHOULDER_RIGHT))
assert(Grey(GAMEPAD_TRIGGER_LEFT) and not Grey(GAMEPAD_TRIGGER_RIGHT))
assert(Hint(GAMEPAD_SHOULDER_LEFT).point[2] == QuestieJourneyFrame_Tab_quests, "above the first side tab")
assert(Hint(GAMEPAD_SHOULDER_RIGHT).point[2] == QuestieJourneyFrame_Tab_history, "below the last")
assert(Hint(GAMEPAD_TRIGGER_LEFT).point[2] == quests.bar.buttons[1])
assert(Hint(GAMEPAD_TRIGGER_RIGHT).point[2] == quests.bar.plus, "behind the plus")
Tap(GAMEPAD_SHOULDER_LEFT)
Tap(GAMEPAD_TRIGGER_LEFT)
assert(J.selectedTab == "quests" and quests.shown == "here", "nothing before the first")
Point(quests.tree:Row(5))
Tap(GAMEPAD_SHOULDER_LEFT)
assert(At() == quests.tree:Row(5), "Quests is shown already")
Tap(GAMEPAD_TRIGGER_RIGHT)
assert(quests.shown == "Westfall" and At() and At():IsVisible() and At().node.text == "Westfall header")
assert(not Grey(GAMEPAD_TRIGGER_LEFT) and not Grey(GAMEPAD_TRIGGER_RIGHT))
Tap(GAMEPAD_TRIGGER_RIGHT)
assert(quests.shown == "overview" and At() and At():IsVisible(), "the plus")
assert(not Grey(GAMEPAD_TRIGGER_LEFT) and Grey(GAMEPAD_TRIGGER_RIGHT))
Tap(GAMEPAD_TRIGGER_RIGHT)
assert(quests.shown == "overview", "nothing behind the last")
Tap(GAMEPAD_TRIGGER_LEFT)
assert(quests.shown == "Westfall")
Tap(GAMEPAD_SHOULDER_RIGHT)
assert(J.selectedTab == "history" and not Grey(GAMEPAD_SHOULDER_LEFT) and Grey(GAMEPAD_SHOULDER_RIGHT))
assert(not Hint(GAMEPAD_TRIGGER_LEFT) and not Hint(GAMEPAD_TRIGGER_RIGHT), "no zone tabs on History")
Tap(GAMEPAD_TRIGGER_LEFT)
Tap(GAMEPAD_TRIGGER_RIGHT)
assert(J.selectedTab == "history" and quests.shown == "Westfall")
Tap(GAMEPAD_SHOULDER_RIGHT)
assert(J.selectedTab == "history" and Open(), "never to the settings")
Tap(GAMEPAD_SHOULDER_LEFT)
assert(J.selectedTab == "quests" and At():IsVisible())
assert(#J.clicks == 0)
-- Another controller's icons at the tabs and the search field.
M.iconSet = "playstation"
M.Frame()
for _, key in ipairs({ GAMEPAD_SHOULDER_LEFT, GAMEPAD_SHOULDER_RIGHT, GAMEPAD_TRIGGER_LEFT,
    GAMEPAD_TRIGGER_RIGHT, GAMEPAD_MENU_LEFT }) do
    assert(Hint(key), "old icon for " .. key)
end
-- The footer takes them when the new controller is announced.
M.Fire("GAME_PAD_CONFIGS_CHANGED")
M.Frame()
local footers = 0
for _, frame in ipairs(M.frames) do
    if frame.prompts and frame:IsVisible() then
        footers = footers + 1
        assert(frame.prompts[1].icon.atlas == "playstation-PAD1", frame.prompts[1].icon.atlas)
    end
end
assert(footers == 1)
M.iconSet = "xbox"
M.Fire("GAME_PAD_CONFIGS_CHANGED")
M.Frame()
C.Has("after the tabs")
Point(quests.tree:Row(5))
Tap(GAMEPAD_SHOULDER_RIGHT)
Tap(GAMEPAD_SHOULDER_LEFT)
assert(At() == quests.tree:Row(1), "starts afresh")
-- A single tab and the overview behind it.
Fresh()
quests = J.quests
Press(quests.bar.buttons[2].close)
assert(#quests.tabs == 1)
Tap(GAMEPAD_TRIGGER_RIGHT)
assert(quests.shown == "overview" and Grey(GAMEPAD_TRIGGER_RIGHT) and not Grey(GAMEPAD_TRIGGER_LEFT))
Tap(GAMEPAD_TRIGGER_LEFT)
assert(quests.shown == "here" and Grey(GAMEPAD_TRIGGER_LEFT))
QuestieJourneyFrame:Hide()
M.Settle()
assert(not Hint(GAMEPAD_SHOULDER_LEFT) and not Hint(GAMEPAD_TRIGGER_LEFT) and Footer() == "", "hints gone")

---------------------------------------------------------------------------
-- 4.3 X and the return from the map
---------------------------------------------------------------------------
local function Map(shown)
    if shown then WorldMapFrame:Show() else WorldMapFrame:Hide() end
    M.Settle()
end
Fresh()
quests = J.quests
Point(quests.tree:Row(3))
Tap(GAMEPAD_FACE_LEFT)
assert(quests.current.node == quests.nodes[3] and J.maps[1] == quests.nodes[3], "selected and shown")
Closed("behind the map")
assert(WorldMapFrame:IsShown() and Footer() == "")
Map(false)
assert(Open() and J.shownAgain == 1 and At() == quests.tree:Row(3) and quests.tree:Row(3).selected)
C.Has("back from the map")
-- A selected quest is not clicked again.
local back, shown = #quests.back, J.shown
Tap(GAMEPAD_FACE_LEFT)
assert(#J.maps == 2 and #quests.back == back and J.shown == shown)
Closed("the map again")
Map(false)
assert(Open())
-- After a link the details show something else, so X selects the quest again.
Press(quests.details:Row(2).step)
assert(quests.current.name == "giver" and not quests.tree:Row(3).selected)
Point(quests.tree:Row(3))
Tap(GAMEPAD_FACE_LEFT)
assert(quests.current.node == quests.nodes[3] and #J.maps == 3)
Closed("the map after a link")
Map(false)
J.maps = { J.maps[1], J.maps[2] }
-- Without a map the quest is only selected.
quests.nodes[5].noMap = true
Point(quests.tree:Row(5))
Tap(GAMEPAD_FACE_LEFT)
M.Settle()
assert(quests.current.node == quests.nodes[5] and #J.maps == 2 and Open())
-- Selected now, the footer still offers X, and X does nothing.
local back, clicks, shown = #quests.back, #J.clicks, J.shown
assert(Footer():find("Show on map"), Footer())
Tap(GAMEPAD_FACE_LEFT)
M.Settle()
assert(At() == quests.tree:Row(5) and quests.current.node == quests.nodes[5])
assert(#J.maps == 2 and Open() and #quests.back == back and #J.clicks == clicks and J.shown == shown)
-- A header and a link have no X.
Point(quests.tree:Row(1))
Tap(GAMEPAD_FACE_LEFT)
assert(quests.tree:GetDataProviderSize() == 101 and #J.maps == 2)
Point(quests.details:Row(2).step)
Tap(GAMEPAD_FACE_LEFT)
assert(#J.maps == 2 and quests.current.name == nil)
-- The map that opens a frame later, from the details' own button.
Point(quests.tree:Row(2))
Tap(GAMEPAD_FACE_BOTTOM)
J.late = true
Press(quests.details:Row(3).map)
Closed("Show Map with A")
assert(#J.maps == 3)
-- Closed in combat: back after the fight.
M.combat = true
Map(false)
assert(not Open(), "not in combat")
M.combat = false
M.Settle()
assert(Open() and quests.current.node == quests.nodes[2])
C.Has("after combat")

-- Nothing else that closed it brings it back.
for name, close in pairs({
    B = function() Tap(GAMEPAD_FACE_RIGHT) end,
    cross = function() QuestieJourneyFrame.CloseButton:Click() end,
}) do
    Fresh()
    close()
    M.Settle()
    Map(true)
    Map(false)
    assert(not Open(), name)
end
-- A map that was refused is not waited for.
Fresh()
quests = J.quests
Point(quests.tree:Row(3))
local map = J.map
J.map = function() end
Tap(GAMEPAD_FACE_LEFT)
for _ = 1, 30 do M.Frame(0.1) end
J.map = map
assert(Open())
QuestieJourneyFrame:Hide()
Map(true)
Map(false)
assert(not Open())
-- Opened again by the player while the map is up, then closed.
Fresh()
Point(J.quests.tree:Row(3))
Tap(GAMEPAD_FACE_LEFT)
M.Settle()
C.Open()
QuestieJourneyFrame:Hide()
M.Settle()
Map(false)
assert(not Open() and not J.shownAgain)
-- The switch.
Fresh()
Point(J.quests.tree:Row(3))
Tap(GAMEPAD_FACE_LEFT)
M.Settle()
DeckQuestieDB.journeyController = false
M.Settle()
Map(false)
assert(not Open() and not J.shownAgain)
-- A map that was open already is used by Show Map too.
Fresh()
Map(true)
Point(J.quests.tree:Row(3))
Tap(GAMEPAD_FACE_LEFT)
Closed("map open before")

-- The quest's own Show Map is used, wherever the details were scrolled to, and
-- never that of a person further down.
local function Long(noMap)
    Fresh()
    quests = J.quests
    quests.nodes[2].long, quests.nodes[2].noMap = 40, noMap
    Press(quests.tree:Row(2))
    quests.details:SetScrollPercentage(1)
    M.Settle()
    assert(not quests.details:Row(3) and quests.details:Row(40), "the status is out of view")
    Point(quests.tree:Row(2))
    Tap(GAMEPAD_FACE_LEFT)
    M.Settle()
end
Long()
assert(#J.maps == 1 and J.maps[1] == quests.nodes[2], "the quest, not " .. tostring(J.maps[1]))
Closed("scrolled details")
Long(true)
assert(#J.maps == 0 and Open(), "no map for this quest")
Fresh()
quests = J.quests
quests.nodes[2].long, quests.nodes[2].noMap = 6, true
Point(quests.tree:Row(2))
Tap(GAMEPAD_FACE_LEFT)
M.Settle()
assert(quests.details:Row(6).part.ShowMap:IsVisible() and #J.maps == 0 and Open(), "nor the person's")
-- Only quests have X: not a faction's overview, a zone that was found, nor a
-- person, object or item that was found.
local fill
for _, node in ipairs({ { text = "Overview", overview = true }, { text = "Westfall", source = "Westfall" },
    { text = "Hogger", kind = "npc" }, { text = "Chest", kind = "object" }, { text = "Sword", kind = "item" } }) do
    Fresh()
    quests = J.quests
    fill = J.modules.JourneyLinks.FillTooltip
    node.quest = 1
    table.insert(quests.nodes, 2, node)
    quests.tree:Refresh()
    M.Settle()
    Point(quests.tree:Row(2))
    assert(Footer() == "Select, Navigate, Close", node.text .. ": " .. Footer())
    Tap(GAMEPAD_FACE_LEFT)
    M.Settle()
    assert(Open() and #J.maps == 0 and quests.shown == "here" and quests.current == nil, node.text)
    assert(J.modules.JourneyLinks.FillTooltip == fill, "Questie's function is back")
end
-- A quest that was found is one.
Fresh()
quests = J.quests
table.insert(quests.nodes, 2, { text = "found", kind = "quest", quest = 1 })
quests.tree:Refresh()
M.Settle()
Point(quests.tree:Row(2))
assert(Footer() == "Select, Show on map, Navigate, Close", Footer())
-- An error in Questie's function leaves it as it was, and the entry without X.
fill = J.modules.JourneyLinks.FillTooltip
local row = quests.tree:Row(3)
row.fillTooltip = function() error("Questie's own error") end
assert(not C.ns.IsQuestEntry({ frame = row, region = "list" }))
assert(J.modules.JourneyLinks.FillTooltip == fill and #M.errors == 1)
M.errors[1] = nil
-- History's quests have no X.
Fresh("history")
J.history.Add("one")
M.Settle()
J.history.tree:Row(1).fillTooltip = function() J.modules.JourneyLinks.FillTooltip("quest", 1) end
Point(J.history.tree:Row(1))
Tap(GAMEPAD_FACE_LEFT)
assert(Open() and #J.maps == 0 and not Footer():find("map") and J.history.selected == nil)

-- A map that was open already hides nothing after another press.
Fresh()
Map(true)
Press(J.quests.tree:Row(3))
M.Settle()
assert(Open())
-- Nor do combat and the close button bring the window back.
Fresh()
M.combat = true
M.Fire("PLAYER_REGEN_DISABLED")
QuestieJourneyFrame:Hide()
M.Settle()
M.combat = false
Map(true)
Map(false)
assert(not Open() and not J.shownAgain)
Fresh()
Press(QuestieJourneyFrame.CloseButton)
M.Settle()
Map(true)
Map(false)
assert(not Open() and not J.shownAgain)

---------------------------------------------------------------------------
-- 4.4 The footer's prompts
---------------------------------------------------------------------------
Fresh()
quests = J.quests
Point(quests.tree:Row(2))
assert(Footer() == "Select, Show on map, Navigate, Close", Footer())
Point(quests.tree:Row(1))
assert(Footer() == "Select, Navigate, Close", Footer())
Point(quests.tree:Row(2))
Tap(GAMEPAD_FACE_BOTTOM)
Tap(GAMEPAD_DPAD_RIGHT)
assert(Footer() == "Select, Navigate, Back", Footer())
Press(quests.details:Row(2).step)
Point(quests.details:Row(1).step)
assert(Footer() == "Select, Previous, Navigate, Back", Footer())
Tap(GAMEPAD_TRIGGER_RIGHT)
Tap(GAMEPAD_TRIGGER_RIGHT)
assert(quests.shown == "overview" and not Footer():find("map") and Footer():find("Close"), Footer())
Press(quests.search)
assert(Footer() == "Leave field", Footer())
Fresh(nil, { locale = "deDE" })
Point(J.quests.tree:Row(2))
assert(Footer() == "Auswählen, Karte, Navigieren, Schließen", Footer())
-- With an empty list there is nothing to go back to: B in the details closes,
-- and says so, also when the list empties under the highlight.
Fresh()
quests = J.quests
Press(quests.tree:Row(2))
Point(quests.details:Row(2).step)
assert(Footer() == "Select, Navigate, Back", Footer())
-- A search that matches nothing.
quests.Type("nothing", 0)
M.Settle()
assert(quests.tree:GetDataProviderSize() == 0 and At() == quests.details:Row(2).step)
assert(Footer() == "Select, Navigate, Close", Footer())
Tap(GAMEPAD_FACE_RIGHT)
Closed("B in the details with an empty list")

---------------------------------------------------------------------------
-- 4.5 Select and the search
---------------------------------------------------------------------------
Fresh()
quests = J.quests
local hint = assert(Hint(GAMEPAD_MENU_LEFT))
assert(hint.point[2] == quests.search)
Tap(GAMEPAD_MENU_LEFT)
assert(quests.search:HasFocus() and At() == quests.search, "from the list")
assert(Hint(GAMEPAD_MENU_LEFT), "still at the field")
assert(not Hint(GAMEPAD_SHOULDER_LEFT) and not Hint(GAMEPAD_TRIGGER_RIGHT), "those do nothing now")
Tap(GAMEPAD_MENU_LEFT)
assert(not quests.search:HasFocus() and Open())
link = Link()
local current = quests.current
Point(link)
Tap(GAMEPAD_MENU_LEFT)
assert(quests.search:HasFocus() and quests.current == current, "from the details")
-- With results.
quests.Type("wolf")
M.Settle()
assert(Hint(GAMEPAD_MENU_LEFT).point[2] == quests.search, "stays clear of what is typed")
Tap(GAMEPAD_MENU_LEFT)
assert(not quests.search:HasFocus())
Tap(GAMEPAD_MENU_LEFT)
assert(quests.search:HasFocus() and quests.search:GetText() == "wolf")
Fresh("history")
assert(not Hint(GAMEPAD_MENU_LEFT) and not Footer():find("Search"), "no hint for Select on History")
assert(Footer() == "Select, Navigate, Close", Footer())
Tap(GAMEPAD_MENU_LEFT)
assert(J.selectedTab == "quests" and J.quests.search:HasFocus() and At() == J.quests.search, "from History")

---------------------------------------------------------------------------
-- The right stick: it scrolls the side the highlight is on, and that side's
-- scroll bar shows its icon.
---------------------------------------------------------------------------
-- The handle the icon is on, if it is shown.
local function Icon()
    local shown = M.ScrollHints()
    assert(#shown <= 1, "one icon")
    return shown[1] and shown[1].point[2]
end
local function IconOn(box, step) assert(Icon() == box.bar.Track.Thumb, step .. ": icon elsewhere") end
local function NoIcon(step) assert(not Icon(), step .. ": icon shown") end
local function Long()
    local rows = {}
    for row = 1, 40 do rows[row] = { text = "link " .. row, onClick = function() end } end
    return rows
end

Fresh()
quests = J.quests
quests.nodes[2].long = 40
Press(quests.tree:Row(2))
local details, tree = quests.details, quests.tree
local selected, current, built = quests.selected, quests.current, J.shown
IconOn(tree, "a quest in the list")
assert(C.Stick(-1, 0.5), "the camera stays still")
local down = tree:GetScrollPercentage()
assert(down > 0 and details:GetScrollPercentage() == 0, "a quest in the list: the list")
assert(At():IsVisible() and At().node, "the highlight stays in the list")
IconOn(tree, "while scrolled")
C.Stick(1, 0.5)
assert(tree:GetScrollPercentage() == 0, "and up again")
C.Stick(-0.1, 0.5)
assert(tree:GetScrollPercentage() == 0, "not for a stick at rest")
C.Stick(-0.5, 0.5)
assert(tree:GetScrollPercentage() > 0 and tree:GetScrollPercentage() < down, "slower when tilted less")
C.Stick(-1, 10)
assert(tree:GetScrollPercentage() == 1, "to the end")
C.Stick(1, 10)
assert(quests.selected == selected and quests.current == current and J.shown == built, "the selection stays")
-- In the details: them, and the list stays.
Tap(GAMEPAD_DPAD_RIGHT)
assert(At():GetLeft() >= 500)
IconOn(details, "in the details")
C.Stick(-1, 0.5)
assert(details:GetScrollPercentage() > 0 and tree:GetScrollPercentage() == 0 and At() and At():IsVisible(),
    "in the details")
C.Stick(1, 10)
-- From the header and the toolbar: the details.
Point(quests.bar.buttons[1])
IconOn(details, "header")
C.Stick(-1, 0.5)
assert(details:GetScrollPercentage() > 0 and tree:GetScrollPercentage() == 0, "from the header")
C.Stick(1, 10)
quests.back = { quests.current }
quests.Update()
Point(quests.backButton)
IconOn(details, "toolbar")
C.Stick(-1, 0.5)
assert(details:GetScrollPercentage() > 0 and tree:GetScrollPercentage() == 0, "from the toolbar")
QuestieJourneyFrame:Hide()
M.Settle()
NoIcon("closed")
assert(not C.Stick(-1, 0.5), "the camera moves again")

-- The side of the highlight fits: nothing scrolls, and no icon, though the other
-- side does not fit.
Fresh()
quests = J.quests
for index = #quests.nodes, 5, -1 do quests.nodes[index] = nil end
quests.tree:Refresh()
quests.details:SetRows(Long())
M.Settle()
Point(quests.tree:Row(2))
NoIcon("a short list")
C.Stick(-1, 0.5)
assert(quests.tree:GetScrollPercentage() == 0 and quests.details:GetScrollPercentage() == 0, "a short list")
Fresh()
Point(J.quests.bar.buttons[1])
NoIcon("empty details")
C.Stick(-1, 0.5)
assert(J.quests.tree:GetScrollPercentage() == 0 and J.quests.details:GetScrollPercentage() == 0 and #M.errors == 0)

-- The overview's categories are the list of that page.
Fresh()
quests = J.quests
quests.Show("overview")
M.Settle()
Point(quests.categories:Row(1).tiles[1])
IconOn(quests.categories, "categories")
C.Stick(-1, 0.5)
assert(quests.categories:GetScrollPercentage() > 0 and quests.details:GetScrollPercentage() == 0, "categories")

-- In the note window the message scrolls wherever the highlight is, at the
-- question nothing.
Fresh("history")
Press(J.history.noteButton)
local message = J.note.scrollBox
Tap(GAMEPAD_FACE_RIGHT)
assert(At() == J.note.titleBox)
assert(Icon() == J.note.bar.Track.Thumb, "the message's bar")
assert(C.Stick(-1, 0.5) and message:GetScrollPercentage() == 0.5, "the message, from the title")
Point(J.note.add)
C.Stick(1, 0.5)
assert(message:GetScrollPercentage() == 0, "the message, from the button")
J.note.Fit(true)
M.Settle()
NoIcon("a message that fits")
C.Stick(-1, 0.5)
assert(message:GetScrollPercentage() == 0, "a message that fits")
Tap(GAMEPAD_FACE_RIGHT)
J.history.Add("one")
M.Settle()
Press(J.history.tree:Row(1))
Press(J.history.details:Row(2).step)
assert(J.question:IsShown())
J.history.details:SetRows(Long())
M.Settle()
NoIcon("the question")
C.Stick(-1, 0.5)
assert(J.history.details:GetScrollPercentage() == 0 and J.history.tree:GetScrollPercentage() == 0 and #M.errors == 0)

---------------------------------------------------------------------------
-- 5.1 Text fields
---------------------------------------------------------------------------
Fresh()
quests = J.quests
Press(quests.search)
assert(quests.search:HasFocus())
local shown, tabs, current = quests.shown, #quests.tabs, quests.current
for _, key in ipairs({ GAMEPAD_DPAD_TOP, GAMEPAD_DPAD_BOTTOM, GAMEPAD_DPAD_LEFT, GAMEPAD_DPAD_RIGHT,
    GAMEPAD_FACE_BOTTOM, GAMEPAD_FACE_LEFT, GAMEPAD_FACE_TOP, GAMEPAD_SHOULDER_LEFT,
    GAMEPAD_SHOULDER_RIGHT, GAMEPAD_TRIGGER_LEFT, GAMEPAD_TRIGGER_RIGHT }) do
    Tap(key)
    assert(quests.search:HasFocus() and At() == quests.search and J.selectedTab == "quests", key)
    assert(quests.shown == shown and #quests.tabs == tabs and quests.current == current, key)
end
C.Has("in the field")
quests.Type("wolf")
M.Settle()
Tap(GAMEPAD_FACE_RIGHT)
assert(not quests.search:HasFocus() and Open(), "out, not closed")
Tap(GAMEPAD_DPAD_BOTTOM)
Tap(GAMEPAD_DPAD_BOTTOM)
assert(At().node.text:find("^wolf"), "a result")
Tap(GAMEPAD_FACE_BOTTOM)
assert(quests.current.node == At().node)

---------------------------------------------------------------------------
-- 5.2 The note window and the question before deleting
---------------------------------------------------------------------------
-- The glow marks whichever of them has the controller.
local function Marked(frame, atlas, step)
    local glows = M.Glows()
    assert(#glows == 1 and glows[1].parent.point[2] == frame, step .. ": not marked")
    assert(glows[1].GlowTexture.atlas == atlas, step .. ": " .. glows[1].GlowTexture.atlas)
end
local PORTRAIT, DIALOG = "gamepad-uiframemetal-largeportrait-focus", "gamepad-uiframediamondmetal-focus-large"
Fresh("history")
Marked(QuestieJourneyFrame, PORTRAIT, "My Journey")
local history = J.history
Press(history.noteButton)
local note = J.note
assert(note:IsShown() and note.titleBox:HasFocus() and Footer() == "Leave field")
C.Has("note window")
Marked(note, PORTRAIT, "note window")
-- The one footer stays below My Journey.
for _, frame in ipairs(M.frames) do
    if frame.prompts and frame:IsVisible() then assert(frame.point[2] == QuestieJourneyFrame) end
end
note.titleBox.text = "Boar"
Tap(GAMEPAD_FACE_RIGHT)
assert(note:IsShown() and not note.titleBox:HasFocus())
assert(At() == note.titleBox and Footer() == "Select, Navigate, Close", Footer())
assert(not Hint(GAMEPAD_SHOULDER_LEFT) and not Hint(GAMEPAD_MENU_LEFT))
-- My Journey's buttons do nothing here.
for _, key in ipairs({ GAMEPAD_MENU_LEFT, GAMEPAD_SHOULDER_LEFT, GAMEPAD_TRIGGER_RIGHT, GAMEPAD_FACE_LEFT,
    GAMEPAD_FACE_TOP }) do
    Tap(key)
    assert(note:IsShown() and J.selectedTab == "history" and At() == note.titleBox, key)
end
-- Every control of the window is reached, and nothing of My Journey.
Tap(GAMEPAD_DPAD_BOTTOM)
assert(At() == note.messageBox, "down to the message")
Tap(GAMEPAD_FACE_BOTTOM)
assert(note.messageBox:HasFocus())
Tap(GAMEPAD_FACE_RIGHT)
note.messageBox.text = "A big one."
Tap(GAMEPAD_DPAD_BOTTOM)
assert(At() == note.add, "down to the button")
-- The button around the message shows nothing and is passed over.
Tap(GAMEPAD_DPAD_TOP)
assert(At() == note.messageBox, "up to the message")
for _, key in ipairs({ GAMEPAD_DPAD_LEFT, GAMEPAD_DPAD_RIGHT, GAMEPAD_DPAD_BOTTOM, GAMEPAD_DPAD_LEFT,
    GAMEPAD_DPAD_RIGHT, GAMEPAD_DPAD_TOP, GAMEPAD_DPAD_TOP }) do
    Tap(key)
    assert(At() ~= note.container, "on the button around the message")
end
Point(note.titleBox)
Tap(GAMEPAD_DPAD_RIGHT)
Tap(GAMEPAD_DPAD_TOP)
assert(At() == note.CloseButton, "up to the close button")
Tap(GAMEPAD_FACE_RIGHT)
assert(not note:IsShown() and Open() and At() == history.noteButton, "back where it was")
assert(Footer():find("Close"))
Marked(QuestieJourneyFrame, PORTRAIT, "after the note window")
Tap(GAMEPAD_FACE_BOTTOM)
assert(note.titleBox:GetText() == "Boar" and note.messageBox:GetText() == "A big one.", "kept")
Tap(GAMEPAD_FACE_RIGHT)
Point(note.add)
Tap(GAMEPAD_FACE_BOTTOM)
assert(not note:IsShown() and history.tree:GetDataProviderSize() == 1 and At() == history.noteButton)
C.Has("note added")

local function Question()
    Press(history.tree:Row(1))
    Press(history.details:Row(2).step)
    assert(J.question:IsShown() and At() == J.question.Button2, "starts on No")
    assert(Footer() == "Answer, Navigate, No", Footer())
    Marked(J.question, DIALOG, "question")
    assert(not Hint(GAMEPAD_SHOULDER_LEFT))
    return history.details:Row(2).step
end
local delete = Question()
Tap(GAMEPAD_MENU_LEFT)
Tap(GAMEPAD_TRIGGER_RIGHT)
assert(J.question:IsShown() and J.selectedTab == "history")
Tap(GAMEPAD_FACE_RIGHT)
assert(not J.question:IsShown() and history.tree:GetDataProviderSize() == 1 and At() == delete, "kept")
Tap(GAMEPAD_FACE_BOTTOM)
Tap(GAMEPAD_FACE_BOTTOM)
assert(not J.question:IsShown() and history.tree:GetDataProviderSize() == 1, "No with A")
Tap(GAMEPAD_FACE_BOTTOM)
Tap(GAMEPAD_DPAD_LEFT)
assert(At() == J.question.Button1)
Tap(GAMEPAD_DPAD_RIGHT)
assert(At() == J.question.Button2)
Tap(GAMEPAD_DPAD_LEFT)
Tap(GAMEPAD_FACE_BOTTOM)
assert(not J.question:IsShown() and history.tree:GetDataProviderSize() == 0, "Yes")
assert(Open() and At() and At():IsVisible())
C.Has("after the question")
Marked(QuestieJourneyFrame, PORTRAIT, "after the question")

---------------------------------------------------------------------------
-- 5.3 History's filter
---------------------------------------------------------------------------
local function ListShown() return M.Bound() == 4 end
local CHOICES = { "Everything", "Quests", "Level ups", "Notes" }
for index, choice in ipairs(CHOICES) do
    Fresh("history")
    history = J.history
    history.all = { { text = "a level", kind = "Level ups" }, { text = "a note", kind = "Notes" } }
    history.Update()
    history.filter = "none"
    local own = history.picker.IsMenuOpen
    Press(history.picker)
    M.Settle()
    assert(ListShown(), "the list has the controller")
    local glows = M.Glows()
    assert(#glows == 1 and glows[1].GlowTexture.atlas == "gamepad-menuproxy-focus-prototype",
        "the list glows, My Journey does not")
    for _ = 2, index do Tap(GAMEPAD_DPAD_BOTTOM) end
    Tap(GAMEPAD_FACE_BOTTOM)
    M.Settle()
    assert(history.filter == choice, choice .. ": " .. history.filter)
    assert(history.picker.text == choice)
    if choice == "Notes" then
        assert(history.tree:GetDataProviderSize() == 1 and history.tree:Row(1).node.text == "a note")
    end
    assert(history.picker.IsMenuOpen == own and not history.picker:IsMenuOpen())
    C.Has("after " .. choice)
end
Fresh("history")
history = J.history
Press(history.picker)
M.Settle()
Tap(GAMEPAD_FACE_RIGHT)
M.Settle()
assert(history.filter == "Everything" and Open())
C.Has("after B")
assert(At() == history.picker)
-- After an error the dropdown answers as before.
local own = history.picker.IsMenuOpen
local generator = history.picker.menuGenerator
history.picker.menuGenerator = function() error("Questie's own error") end
assert(C.ns.Choices(history.picker) == nil)
assert(history.picker.IsMenuOpen == own and #M.errors == 1)
M.errors[1] = nil
history.picker.menuGenerator = generator
-- A filter that lists nothing is left out.
C = Client()
M, J = C.M, C.J
J.Open("history")
J.history.picker.menuGenerator = function() end
M.Settle()
for _, key in ipairs({ GAMEPAD_DPAD_TOP, GAMEPAD_DPAD_TOP, GAMEPAD_DPAD_LEFT, GAMEPAD_DPAD_LEFT }) do
    Tap(key)
    assert(At() ~= J.history.picker)
end
M.Mouse(J.history.picker)
M.Frame()
assert(At() ~= J.history.picker)
C.Has("without the filter")


---------------------------------------------------------------------------
-- The header row makes room for the button icons, with the controller only
---------------------------------------------------------------------------
local function Anchors(frame)
    local list = {}
    for index = 1, frame:GetNumPoints() do
        local name, to, relative, x, y = frame:GetPoint(index)
        assert(to == frame.parent, "anchored elsewhere")
        list[index] = table.concat({ name, relative, x, y }, " ")
    end
    return table.concat(list, ", ")
end
local SEARCH = "LEFT TOPLEFT 56 19"
local BAR = "BOTTOMLEFT TOPLEFT 194 1, BOTTOMRIGHT TOPRIGHT -16 1"
local function Own(step)
    assert(Anchors(J.quests.search) == SEARCH, step .. ": " .. Anchors(J.quests.search))
    assert(Anchors(J.quests.bar) == BAR, step .. ": " .. Anchors(J.quests.bar))
end
local function Moved(step)
    assert(J.quests.search:GetLeft() == 93, step .. ": search at " .. J.quests.search:GetLeft())
    assert(J.quests.bar.buttons[1]:GetLeft() == 253, step .. ": tabs at " .. J.quests.bar.buttons[1]:GetLeft())
    assert(J.quests.bar.plus:GetRight() <= J.width - 40, step .. ": plus at " .. J.quests.bar.plus:GetRight())
end

-- Without the controller interface nothing is touched.
C = Client()
M, J = C.M, C.J
M.gamepad = false
C.Open()
M.Settle()
Own("mouse")
assert(J.quests.search.anchorings == 1 and J.quests.bar.anchorings == 2, "written without the controller")
-- The controller interface moves the row, going back restores it exactly.
M.gamepad = true
M.Settle()
Moved("controller")
M.gamepad = false
M.Settle()
Own("back to the mouse")
M.gamepad = true
M.Settle()
C.Switch().set(false)
M.Settle()
Own("switched off")
C.Switch().set(true)
M.Settle()
Moved("switched on")

-- Nothing is anchored again while the controller is elsewhere for a moment, or
-- when Questie lays its tabs out anew.
local searched, barred = J.quests.search.anchorings, J.quests.bar.anchorings
M.combat = true
M.Fire("PLAYER_REGEN_DISABLED")
M.Settle()
Moved("combat")
M.combat = false
M.Fire("PLAYER_REGEN_ENABLED")
M.Settle()
J.quests.Show("zone3")
M.Settle()
Moved("a tab more")
J.quests.bar.buttons[2].close:Click()
M.Settle()
Moved("a tab closed")
J.quests.Show("here")
M.Settle()
Moved("switched")
J.Resize(550)
M.Settle()
Moved("resized")
assert(J.quests.search.anchorings == searched and J.quests.bar.anchorings == barred, "anchored again")

-- A page that Questie builds later is moved when it is shown.
C = Client()
M, J = C.M, C.J
J.Open("history")
M.Settle()
J.Select("quests")
M.Settle()
Moved("quests built after History")
QuestieJourneyFrame:Hide()
M.gamepad = false
M.Settle()
Own("closed")

---------------------------------------------------------------------------
-- The button icons have the game's sizes and cover nothing
---------------------------------------------------------------------------
-- A rectangle { left, bottom, right, top } and a named point of it.
local function Rect(frame) return { frame:GetLeft(), frame:GetBottom(), frame:GetRight(), frame:GetTop() } end
local function Of(rect, point)
    local x = point:find("LEFT") and rect[1] or point:find("RIGHT") and rect[3] or (rect[1] + rect[3]) / 2
    local y = point:find("BOTTOM") and rect[2] or point:find("TOP") and rect[4] or (rect[2] + rect[4]) / 2
    return x, y
end
-- Where an icon's one anchor puts it.
local function Placed(hint)
    local point, to, relative, x, y = unpack(hint.point)
    local ax, ay = Of(Rect(to), relative)
    local ox, oy = Of({ 0, 0, hint.width, hint.height }, point)
    local left, bottom = ax + x - ox, ay + y - oy
    return { left, bottom, left + hint.width, bottom + hint.height }
end
local function Apart(a, b, gap)
    return a[3] + gap <= b[1] or b[3] + gap <= a[1] or a[4] + gap <= b[2] or b[4] + gap <= a[2]
end
local function Grown(rect, by) return { rect[1] - by, rect[2] - by, rect[3] + by, rect[4] + by } end

-- The key, the game's size, and where it hangs: as GamepadTabIndicatorsTemplate
-- at vertical tabs, and the talents' 7 beside the search field and the zone tabs.
local ICONS = {
    { GAMEPAD_SHOULDER_LEFT, 26, "BOTTOM", "TOP", 0, 0, own = "quests" },
    { GAMEPAD_SHOULDER_RIGHT, 26, "TOP", "BOTTOM", 0, 0, own = "history" },
    { GAMEPAD_MENU_LEFT, 22, "RIGHT", "LEFT", -7, 0 },
    { GAMEPAD_TRIGGER_LEFT, 26, "RIGHT", "LEFT", -7, 0 },
    { GAMEPAD_TRIGGER_RIGHT, 26, "LEFT", "RIGHT", 7, 0 },
}
for _, size in ipairs({ { 1000, 665 }, { 550, 400 } }) do
    for _, count in ipairs({ 1, 2, 5, 12 }) do
        for _, large in ipairs({ false, true }) do
            C = Client()
            M, J = C.M, C.J
            J.width, J.height = unpack(size)
            if large then
                -- The art with a margin, as the game draws some sets.
                local own = C_Texture.GetAtlasInfo
                C_Texture.GetAtlasInfo = function(atlas)
                    if atlas:find("%-PAD") then return { width = 76, height = 75 } end
                    return own(atlas)
                end
            end
            C.Open()
            J.quests.tabs = {}
            for index = 1, count do J.quests.tabs[index] = index == 1 and "here" or "zone" .. index end
            J.quests.Show("here")
            M.Settle()
            local W, H = unpack(size)
            local step = ("%dx%d, %d tabs"):format(W, H, count)
            -- The portrait, the title bar, the search field, the zone tabs and
            -- their plus, and the side tabs.
            local search = Rect(J.quests.search)
            local things = { portrait = { -5, H - 55, 57, H + 7 }, title = { 58, H - 21, W - 24, H - 1 },
                plus = Rect(J.quests.bar.plus), quests = Rect(QuestieJourneyFrame_Tab_quests),
                history = Rect(QuestieJourneyFrame_Tab_history),
                -- The search field's art reaches 5 beyond its left end.
                search = { search[1] - 5, search[2], search[3], search[4] } }
            for index = 1, count do
                local tab = J.quests.bar.buttons[index]
                assert(tab:IsVisible() and tab.width > 0 and tab:GetRight() <= J.quests.bar.plus:GetLeft(),
                    step .. ": tab " .. index .. " lost")
                things["zone " .. index] = Rect(tab)
            end
            assert(J.quests.bar.plus:GetRight() <= W, step .. ": the plus left the window")
            local placed = {}
            for _, icon in ipairs(ICONS) do
                local key, side = icon[1], icon[2]
                local hint = assert(Hint(key), step .. ": no hint for " .. key)
                assert(hint.width == side and hint.height == side, step .. ": size of " .. key)
                -- Not the window's child, so its scale does not reach the icon.
                assert(hint.parent == UIParent, step .. ": parent of " .. key)
                assert(hint.icon.width == side + (large and 10 or 0), step .. ": art of " .. key)
                local anchor = { hint.point[1], hint.point[3], hint.point[4], hint.point[5] }
                assert(table.concat(anchor, " ") == table.concat(icon, " ", 3, 6), step .. ": place of " .. key)
                local rect = Placed(hint)
                for name, thing in pairs(things) do
                    -- The template puts LB and RB against their own tab.
                    if name ~= icon.own then
                        assert(Apart(rect, thing, 2), ("%s: %s touches %s"):format(step, key, name))
                    end
                end
                if not icon.own then
                    -- Also the art with a margin reaches nothing but the search
                    -- field's own art, and stays in the window.
                    local art = Grown(rect, large and 5 or 0)
                    assert(art[1] >= 0 and art[3] <= W, step .. ": " .. key .. " leaves the window")
                    for name, thing in pairs(things) do
                        assert(Apart(art, name == "search" and search or thing, 0.5),
                            ("%s: %s's art covers %s"):format(step, key, name))
                    end
                end
                for other, thing in pairs(placed) do
                    assert(Apart(rect, thing, 2), ("%s: %s touches %s"):format(step, key, other))
                end
                placed[key] = rect
            end
        end
    end
end

---------------------------------------------------------------------------
-- The footer names the D-pad and fits under the narrowest window
---------------------------------------------------------------------------
for _, locale in ipairs({ "enUS", "deDE" }) do
    C = Client({ locale = locale })
    M, J = C.M, C.J
    J.width, J.height = 550, 400
    C.Open()
    M.Settle()
    -- The longest: a quest of the list, after a link, so there is a way back.
    Point(J.quests.tree:Row(2))
    Tap(GAMEPAD_FACE_BOTTOM)
    Point(J.quests.details:Row(2).step)
    Tap(GAMEPAD_FACE_BOTTOM)
    Point(J.quests.tree:Row(2))
    assert(select(2, Footer():gsub(",", "")) == 4, locale .. ": " .. Footer())
    for _, frame in ipairs(M.frames) do
        if frame.prompts and frame:IsVisible() then
            assert(frame.width <= 550, locale .. ": footer " .. frame.width)
        end
    end
end

---------------------------------------------------------------------------
-- The game's own words, where it has them
---------------------------------------------------------------------------
C = Client()
M, J = C.M, C.J
ACTION_LABEL_SELECT, FRAME_ACTION_BACK, FRAME_ACTION_CLOSE, NO = "Choisir", "Retour", "Fermer", "Non"
C.Open()
M.Settle()
Point(J.quests.tree:Row(2))
assert(Footer() == "Choisir, Show on map, Navigate, Fermer", Footer())
Tap(GAMEPAD_FACE_BOTTOM)
Tap(GAMEPAD_DPAD_RIGHT)
assert(Footer() == "Choisir, Navigate, Retour", Footer())
-- DeckCentered's own words stay.
Press(J.quests.details:Row(2).step)
Point(J.quests.details:Row(1).step)
assert(Footer() == "Choisir, Previous, Navigate, Retour", Footer())
Point(J.quests.tree:Row(2))
assert(Footer():find("Show on map"), Footer())
Press(J.quests.search)
assert(Footer() == "Leave field", Footer())
C = Client()
M, J = C.M, C.J
C.Open("history")
M.Settle()
-- A note to delete.
Press(J.history.noteButton)
J.note.titleBox.text, J.note.messageBox.text = "Boar", "A big one."
Tap(GAMEPAD_FACE_RIGHT)
Press(J.note.add)
Press(J.history.tree:Row(1))
Press(J.history.details:Row(2).step)
assert(J.question:IsShown() and Footer() == "Answer, Navigate, Non", Footer())
ACTION_LABEL_SELECT, FRAME_ACTION_BACK, FRAME_ACTION_CLOSE, NO = nil, nil, nil, nil

---------------------------------------------------------------------------
-- A client without the word for Navigate
---------------------------------------------------------------------------
for locale, word in pairs({ enUS = "Navigate", deDE = "Navigieren" }) do
    C = Client({ locale = locale })
    M, J = C.M, C.J
    FRAME_ACTION_NAVIGATE = nil
    C.Open()
    M.Settle()
    assert(Footer():find(word, 1, true), locale .. ": " .. Footer())
    assert(#M.errors == 0, M.errors[1])
end

print("questie buttons: ok")
