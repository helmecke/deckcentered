-- DeckCentered_Questie with the core, in one session: opening, browsing, the
-- map, History, notes, what takes the controller away and the switch. After
-- each step who has the buttons is checked. Simulation only: see
-- tests/lib/questie_mock.lua.
local Client = assert(loadfile("tests/lib/questie_client.lua"))()

local C = Client()
local M, J = C.M, C.J
local function At() return C.ns.Highlighted() end
local function Tap(key)
    M.Tap(key)
    M.Settle()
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
-- Anything of the module's on screen: a footer, a button icon, the hover.
local function Shown()
    for _, frame in ipairs(M.frames) do
        if frame:IsVisible() and (frame.prompts and frame.point[2] == QuestieJourneyFrame
            or frame.icon and frame.strata == "FULLSCREEN_DIALOG") then
            return true
        end
    end
    return At() ~= nil
end
local function Window(step)
    C.Has(step)
    assert(M.Bound() == 13 and Shown(), step .. ": not shown")
end
-- Nobody of DeckCentered has a button, and D-pad and A act in the game.
local function Game(step)
    M.Settle()
    C.Free(step)
    assert(not Shown(), step .. ": still shown")
    local reached = #M.game
    Tap(GAMEPAD_DPAD_BOTTOM)
    assert(#M.game == reached + 1, step .. ": the game did not get it")
end

-- Opening. A button held while the window opens does nothing in it.
M.Settle()
C.Free("before")
M.Press(GAMEPAD_FACE_BOTTOM)
J.Open()
M.Settle()
M.Release(GAMEPAD_FACE_BOTTOM)
M.Settle()
local quests = J.quests
assert(#J.clicks == 0 and quests.current == nil and quests.tree:GetDataProviderSize() == 101)
Window("open")
assert(At() == quests.tree:Row(1), "a control is highlighted at once")
M.game = {}

-- Browsing: details change only with A, B steps back.
for _ = 1, 3 do Tap(GAMEPAD_DPAD_BOTTOM) end
assert(quests.current == nil)
Tap(GAMEPAD_FACE_BOTTOM)
assert(quests.current.node == quests.nodes[4] and #quests.back == 0)
Tap(GAMEPAD_DPAD_RIGHT)
assert(At():GetLeft() >= 500)
Tap(GAMEPAD_FACE_RIGHT)
assert(At() == quests.tree:Row(4))
Tap(GAMEPAD_TRIGGER_RIGHT)
assert(quests.shown == "Westfall")
Tap(GAMEPAD_TRIGGER_LEFT)
assert(quests.shown == "here")
Window("browsing")

-- The map and back.
Point(quests.tree:Row(3))
Tap(GAMEPAD_FACE_LEFT)
assert(#J.maps == 1 and WorldMapFrame:IsShown() and not QuestieJourneyFrame:IsShown())
Game("behind the map")
WorldMapFrame:Hide()
M.Settle()
assert(At() == quests.tree:Row(3) and quests.tree:Row(3).selected)
Window("back from the map")

-- History, the filter and the notes.
Tap(GAMEPAD_SHOULDER_RIGHT)
local history = J.history
assert(J.selectedTab == "history")
Window("History")
Press(history.noteButton)
local note = J.note
note.titleBox.text, note.messageBox.text = "Boar", "A big one."
Tap(GAMEPAD_FACE_RIGHT)
Press(note.add)
assert(history.tree:GetDataProviderSize() == 1 and not note:IsShown())
Window("note added")
Press(history.picker)
assert(M.Bound() == 4, "the list has the controller, not the window")
for _ = 1, 3 do Tap(GAMEPAD_DPAD_BOTTOM) end
Tap(GAMEPAD_FACE_BOTTOM)
assert(history.filter == "Notes")
Window("filtered")
Press(history.tree:Row(1))
Press(history.details:Row(2).step)
assert(J.question:IsShown())
Window("the question")
Tap(GAMEPAD_DPAD_LEFT)
Tap(GAMEPAD_FACE_BOTTOM)
assert(history.tree:GetDataProviderSize() == 0)
Window("note deleted")

-- What takes the controller away, and gives it back.
M.Combat(true)
Game("combat, Questie not yet reacted")
QuestieJourneyFrame:Hide()
Game("combat")
M.Combat(false)
QuestieJourneyFrame:Show()
M.Settle()
Window("after combat")
for _, case in ipairs({
    { "the radial", function() M.radial:Show() M.Trigger("Gamepad.ShowMainMenu") end, function() M.radial:Hide() end },
    { "native focus", function() M.focused = true M.Trigger("Gamepad.RefreshFrameFocus") end,
        function() M.focused = false end },
    { "a game menu", function() M.menuOpen = true M.Trigger("MenuProxy.OnShow") end,
        function() M.menuOpen = false end },
    { "the controller interface off", function() M.gamepad = false end, function() M.gamepad = true end },
    { "a disconnect", function() M.devices = {} M.Fire("GAME_PAD_DISCONNECTED") end,
        function() M.devices = { 1 } end },
}) do
    case[2]()
    Game(case[1])
    case[3]()
    M.Settle()
    Window("after " .. case[1])
end

-- With the controller interface off from the start, the window is as without
-- the addon: the mouse hovers and clicks, and nothing is drawn.
QuestieJourneyFrame:Hide()
M.gamepad = false
QuestieJourneyFrame:Show()
J.Select("quests")
Game("mouse and keyboard")
M.Mouse(quests.tree:Row(5))
assert(quests.tree:Row(5).look == "hover")
quests.tree:Row(5):Click()
M.Mouse(nil)
assert(quests.current.node == quests.nodes[5] and quests.tree:Row(5).look == "active")
M.gamepad = true
M.Settle()
Window("the controller interface back")

-- Questie Gamepad's button, bound before the window opens: none is taken.
QuestieJourneyFrame:Hide()
M.Settle()
local action = "CLICK QuestieForeverGamepadTrackerUp:LeftButton"
M.Override(GAMEPAD_DPAD_TOP, action)
QuestieJourneyFrame:Show()
Game("Questie Gamepad holds a button")
M.Override(GAMEPAD_DPAD_TOP, nil)
M.Settle()
Window("Questie Gamepad let go")

-- The switch.
C.Switch().set(false)
Game("switched off")
C.Switch().set(true)
M.Settle()
Window("switched on")

-- Closing leaves nothing bound.
Tap(GAMEPAD_FACE_RIGHT)
assert(not QuestieJourneyFrame:IsShown())
Game("closed")
assert(M.Bound() == 0 and next(M.held) == nil and #M.fell == 0 and #M.errors == 0, "nothing left")

print("questie module: ok")
