-- DeckCentered_Questie: its switch, what happens without Questie and what when
-- the window lacks a part. Simulation only: see tests/lib/questie_mock.lua.
local Client = assert(loadfile("tests/lib/questie_client.lua"))()

local SWITCH = "Use Questie's My Journey window by controller"

-- On by default, on the subpage "Questie", and saved account-wide.
local C = Client()
assert(DeckQuestieDB.journeyController == true)
local provider = C.M.core.providers[#C.M.core.providers]
assert(provider.id == "DeckQuestie" and provider.name == "Questie" and #provider.controls == 1)
local switch = C.Switch()
assert(switch.kind == "toggle" and switch.default == true and switch.label == SWITCH)
local toc = assert(io.open("DeckCentered_Questie/DeckCentered_Questie.toc")):read("*a")
assert(toc:find("## SavedVariables: DeckQuestieDB", 1, true) and not toc:find("PerCharacter"))
assert(toc:find("## Dependencies: DeckCentered\n", 1, true) or toc:find("## Dependencies: DeckCentered\r\n", 1, true))
assert(toc:find("## OptionalDeps: Questie", 1, true))

-- It works at once in both directions, also with the window open.
C.Open()
C.Has("open")
switch.set(false)
C.M.Settle()
C.Free("switched off")
assert(DeckQuestieDB.journeyController == false)
switch.set(true)
C.M.Settle()
C.Has("switched on")

-- A later login reads it, and switching on reaches a window that was opened
-- while off.
C = Client({ saved = { journeyController = false } })
assert(C.Switch().get() == false)
C.Open()
C.Free("off since login")
C.Switch().set(true)
C.M.Settle()
C.Has("on while open")

-- German.
C = Client({ locale = "deDE" })
assert(C.M.core.providers[#C.M.core.providers].controls[1].label
    == "Questies Fenster Meine Reise mit dem Controller bedienen")

-- Without Questie nothing happens, even if a window of that name appears.
C = Client({ noQuestie = true })
C.M.Settle()
C.Free("no Questie")
C.Open()
C.Free("a window of that name")
assert(#C.M.errors == 0)

-- A part the module needs is missing: no button is taken, then or later, and
-- nothing is raised.
for _, part in ipairs({ "quests", "history", "settings", "selected", "list", "details" }) do
    C = Client()
    C.Open(nil, part)
    C.Free("without " .. part)
    QuestieJourneyFrame:Hide()
    C.M.Settle()
    C.Open()
    C.Free("opened again without " .. part)
    assert(#C.M.errors == 0, part .. ": " .. tostring(C.M.errors[1]))
    C.M.Tap(GAMEPAD_DPAD_BOTTOM)
    C.M.Tap(GAMEPAD_FACE_BOTTOM)
    assert(#C.M.game == 2, part .. ": the game keeps its buttons")
end

-- A part that goes missing while the window has the controller: one error, and
-- the buttons are given back.
C = Client()
C.Open()
C.Has("open")
QuestieJourneyFrame_Tab_history_Button:GetParent().Selected = nil
for _ = 1, 10 do C.M.Frame() end
C.Free("a part gone")
assert(#C.M.errors == 1, #C.M.errors .. " errors")
C.M.errors[1] = nil

-- A changed window that the check trips over raises nothing either.
C = Client()
C.J.Open()
QuestieJourneyFrame:Hide()
C.J.quests.tree:Row(2).GetElementData = function() return {} end
C.J.quests.tree:Row(2).GetElementDataIndex = nil
C.Open()
C.Free("unexpected rows")
assert(#C.M.errors == 0, C.M.errors[1])

-- On History the same parts are there.
C = Client()
C.Open("history")
C.Has("History first")

io.write("questie package: ok\n")
