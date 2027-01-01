-- The Quick wheel on the secure path: its buttons and binding, registered windows,
-- disabled windows and combat.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock, ns = H.mock, H.ns

local BINDING, AXIS = "DECKCENTERED_CUSTOM_WHEEL", "GamePadStickAxisButtons"
local chat, printed = {}, {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) chat[#chat + 1] = message end }
SlashCmdList, UISpecialFrames = {}, {}
local host = print
function print(message) printed[#printed + 1] = message end

-- The examples register in either order around the host.
local function Example(name)
    assert(loadfile("examples/" .. name .. "/" .. name .. ".lua"))(name, {})
    mock.Event("ADDON_LOADED", name)
end
DeckCentered = {}
-- The item pages are switched off until their tests, so that the windows' page
-- is the whole wheel.
DeckCenteredDB.quickWheel = { consumables = false, quest = false }
H.Load()
local ring = H.ring

local function Stick(x, y) mock.stick = { x = x, y = y } end
local function Launch() mock.Macro("DeckCenteredQuickWheel") end
local function Aim(x, y)
    Stick(x, y)
    mock.Press(y > 0 and "PADRSTICKUP" or "PADRSTICKRIGHT")
end
-- Lets go and gives a callback its confirmation poll.
local function LetGo(key)
    Stick(0, 0)
    mock.Release(key or "PADRSTICKUP")
    mock.Update()
end
local function Cancel()
    mock.Tap("PAD2")
    H.Closed()
end
local function Grey()
    local icons = 0
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            if frame:IsVisible() and region.shown and rawget(region, "desaturated") then icons = icons + 1 end
        end
    end
    return icons
end

local xml = assert(io.open("DeckCentered/Bindings.xml", "r")):read("*a")
assert(xml:find('name="' .. BINDING .. '"', 1, true) and not xml:find('default', 1, true))
assert(not xml:find("SetBinding", 1, true))
assert(assert(loadstring(assert(xml:match("<Binding%s+[^>]*>(.-)</Binding>")))))
assert(BINDING_NAME_DECKCENTERED_CUSTOM_WHEEL == ns.labels.wheelBinding)
local LAUNCHERS = { "DeckCenteredQuickWheel", "DeckCenteredCustomWheelLauncher" }
for _, name in ipairs(LAUNCHERS) do assert(_G[name].protected, "not a secure button: " .. name) end

-- Every launcher the README names exists, and it names each of them.
local readme = assert(io.open("README.md", "r")):read("*a")
for name in readme:gmatch("/click (DeckCentered%a*Wheel%a*) Macro") do
    assert(rawget(_G, name) and _G[name].protected, "documented but missing: " .. name)
end
for _, name in ipairs({ "DeckCenteredQuickWheel", "DeckCenteredCustomWheelLauncher",
    "DeckCenteredQuickWheelConsumables", "DeckCenteredQuickWheelQuestItems",
    "DeckCenteredQuickWheelAddonWindows" }) do
    assert(rawget(_G, name) and readme:find("/click " .. name .. " Macro", 1, true), "undocumented: " .. name)
end

-- Nothing the player reads calls the wheel by its old name.
local function Labels(locale)
    local getLocale, loaded = GetLocale, {}
    GetLocale = function() return locale end
    assert(loadfile("DeckCentered/Locales.lua"))("DeckCentered", loaded)
    GetLocale = getLocale
    return loaded.labels
end
local function Forbidden(value)
    if type(value) == "table" then
        for _, inner in pairs(value) do Forbidden(inner) end
        return
    end
    for _, word in ipairs({ "Custom", "Benutzerrad", "Benutzerdefiniert" }) do
        assert(not value:find(word, 1, true), "old name in a label: " .. value)
    end
end
Forbidden(Labels("enUS"))
Forbidden(Labels("deDE"))
assert(Labels("enUS").wheelQuick == "Quick wheel" and Labels("deDE").wheelQuick == "Schnellrad")

assert(not DeckCentered:RegisterWindow({ version = 1, id = "bad id", title = "Invalid", icon = 1, open = print }))
assert(not DeckCentered:RegisterWindow({ version = 1, id = "bad", title = "Invalid", open = print }))
assert(not DeckCentered:RegisterWindow({ version = 1, id = "bad", title = "Invalid", icon = 1, open = print,
    disabled = 1 }))

-- With no windows the Quick wheel opens empty, takes no shoulders and picks nothing.
Launch()
assert(ring:IsShown() and H.Shown(ns.labels.wheelNothing))
-- The message sits in the middle of the ring.
local messages = 0
for _, frame in ipairs(mock.frames) do
    for _, region in ipairs(frame.regions) do
        if frame:IsVisible() and region.shown and region.text == ns.labels.wheelNothing then
            local point = region.point
            assert(point[1] == "CENTER" and point[2] == frame and point[3] == "CENTER" and not point[4])
            messages = messages + 1
        end
    end
end
assert(messages == 1)
-- Visible parts of the block above the ring: its texts, bar, dots and prompts.
local function Top()
    local found = 0
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            local atlas, text = rawget(region, "atlas"), region.text
            if frame:IsVisible() and region.shown and (atlas == "gamepad-radial-menu-toptext"
                or atlas and atlas:match("^gamepad%-radialgamemenu%-cursorbg")
                or text == "LB" or text == "RB" or text == ns.labels.wheelQuick
                or text:find(ns.labels.wheelAddonWindows, 1, true) == 1) then found = found + 1 end
        end
    end
    return found
end
assert(Top() == 0, "a top block on an empty Quick wheel")
assert(not mock.Override("PADLSHOULDER") and not mock.Override("PADRSHOULDER"))
Aim(0, 1)
LetGo()
assert(ring:IsShown())
Launch()
H.Closed()
assert(mock.cvars[AXIS] == "0")

-- Both launchers and an assigned key open the wheel and close it again.
-- Closed: only the assigned key's route is left.
local function Shut()
    assert(not ring:IsShown() and not H.Drawn() and #mock.overrides == 1, "wheel still open")
end
for _, combat in ipairs({ false, true }) do
    mock.saved.F7 = BINDING
    mock.Event("UPDATE_BINDINGS")
    mock.SetCombat(combat)
    for _, name in ipairs(LAUNCHERS) do
        mock.Macro(name)
        assert(ring:IsShown() and H.Shown(ns.labels.wheelNothing), name .. " did not open")
        mock.Macro(name)
        Shut()
    end
    mock.Tap("F7")
    assert(ring:IsShown(), "the key did not open")
    mock.Tap("F7")
    Shut()
    -- Either launcher closes what the other or the key opened.
    mock.Macro(LAUNCHERS[2])
    mock.Macro(LAUNCHERS[1])
    Shut()
    mock.Tap("F7")
    mock.Macro(LAUNCHERS[2])
    Shut()
    mock.SetCombat(false)
    mock.saved.F7 = nil
    mock.Event("UPDATE_BINDINGS")
end

-- A crossbar slot: /click sends one up click when the action runs, on the
-- physical press. Other clicks do nothing.
mock.Click("DeckCenteredQuickWheel", "LeftButton", false)
mock.Click("DeckCenteredQuickWheel", "Macro", true)
H.Closed()
Launch()
assert(ring:IsShown())
mock.Click("DeckCenteredQuickWheel", "Macro", true)
assert(ring:IsShown())
Launch()
H.Closed()

-- The binding starts unbound. An assigned key is routed to the secure button,
-- again after every change, without saving a binding.
assert(#mock.overrides == 0)
local route = "CLICK DeckCenteredQuickWheel:LeftButton"
local function Bind(key)
    for old in pairs(mock.saved) do mock.saved[old] = nil end
    if key then mock.saved[key] = BINDING end
    mock.Event("UPDATE_BINDINGS")
end
-- Setting an override raises UPDATE_BINDINGS again; that must not loop.
local override = SetOverrideBindingClick
SetOverrideBindingClick = function(...)
    override(...)
    mock.Event("UPDATE_BINDINGS")
end
Bind("F8")
assert(mock.Override("F8") == route and mock.saved.F8 == BINDING)
mock.Tap("F8")
assert(ring:IsShown() and H.Shown(ns.labels.wheelNothing) and not H.Shown("Launcher: close")
    and not H.Shown("Right stick: aim and release"))
mock.Tap("F8")
assert(not ring:IsShown(), "a release neither reopens nor toggles")
-- Either opener cancels the other's wheel.
mock.Tap("F8")
Launch()
assert(not ring:IsShown())
Launch()
mock.Tap("F8")
assert(not ring:IsShown())
Bind("F9")
assert(not mock.Override("F8") and mock.Override("F9") == route)
mock.Tap("F9")
assert(ring:IsShown())
mock.Tap("F9")
-- A change made during a fight applies when it ends.
mock.SetCombat(true)
Bind("F10")
assert(mock.Override("F9") == route and not mock.Override("F10"))
mock.Tap("F9")
assert(ring:IsShown(), "the routed key opens in combat")
mock.Tap("F9")
assert(not ring:IsShown(), "the old route lasts until the fight ends")
mock.SetCombat(false)
assert(mock.Override("F10") == route and not mock.Override("F9"))
Bind(nil)
assert(#mock.overrides == 0)

-- Ineligible launches are quiet, except without a controller or right stick.
local function Refused()
    Launch()
    H.Closed()
end
mock.Engine(H.blocker.Show, H.blocker)
Refused()
mock.Engine(H.blocker.Hide, H.blocker)
assert(#chat == 0, "another UI's input stays quiet")
mock.pad = false
Refused()
assert(#chat == 1 and chat[1] == ns.labels.wheelNoController, "one message without a controller")
mock.SetCombat(true)
Refused()
mock.SetCombat(false)
mock.Engine(H.blocker.Show, H.blocker)
Refused()
mock.Engine(H.blocker.Hide, H.blocker)
assert(#chat == 1, "quiet refusals take precedence over a missing controller")
mock.pad = true
-- The mapping loses its Camera stick while the old index still holds another
-- one: neither launcher may use the index it had before.
Bind("F8")
local name = C_GamePad.StickIndexToConfigName
C_GamePad.StickIndexToConfigName = function() return "Movement" end
mock.Event("GAME_PAD_CONFIGS_CHANGED")
for said, launch in ipairs({ Launch, function() mock.Tap("F8") end }) do
    local writes = #mock.writes
    launch()
    assert(not ring:IsShown() and not H.Drawn(), "opened without a right stick")
    assert(#mock.overrides == 1 and mock.Override("F8") == route, "a control was taken")
    assert(#mock.writes == writes and mock.cvars[AXIS] == "0")
    assert(#chat == 1 + said, "a pad without a right stick is reported")
end
-- A fight starting with no mapped state to read leaves the last answer alone.
C_GamePad.StickIndexToConfigName = name
mock.Event("GAME_PAD_CONFIGS_CHANGED")
local state = C_GamePad.GetDeviceMappedState
C_GamePad.GetDeviceMappedState = function() end
mock.SetCombat(true)
C_GamePad.GetDeviceMappedState = state
Launch()
assert(ring:IsShown(), "the right stick is back")
Launch()
mock.SetCombat(false)
Bind(nil)
H.Closed()
-- A key press sends two clicks; one message.
Bind("F8")
mock.pad = false
mock.Tap("F8")
mock.pad = true
assert(#chat == 4)
Bind(nil)
H.Closed()

-- Registered windows are listed by title, one of them disabled by its addon.
local opened = {}
local function Window(id, more)
    local spec = { version = 1, id = id, title = id, icon = 1,
        open = function() opened[#opened + 1] = id end }
    for key, value in pairs(more or {}) do spec[key] = value end
    return DeckCentered:RegisterWindow(spec)
end
-- A page macro without its page says why and changes nothing. There are no
-- windows yet, and the item pages are switched off.
local CONSUMABLES = "DeckCenteredQuickWheelConsumables"
local QUEST = "DeckCenteredQuickWheelQuestItems"
local ADDONS = "DeckCenteredQuickWheelAddonWindows"
local german = Labels("deDE")
assert(german.wheelNoWindows ~= ns.labels.wheelNoWindows
    and german.wheelPageOff.consumables ~= ns.labels.wheelPageOff.consumables
    and german.wheelPageOff.quest ~= ns.labels.wheelPageOff.quest)
local missing = { { ADDONS, ns.labels.wheelNoWindows }, { CONSUMABLES, ns.labels.wheelPageOff.consumables },
    { QUEST, ns.labels.wheelPageOff.quest } }
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    for _, case in ipairs(missing) do
        local said = #chat
        mock.Macro(case[1])
        H.Closed()
        assert(#chat == said + 1 and chat[#chat] == case[2], case[1])
        Launch()
        local page = ring:GetAttribute("page")
        mock.Macro(case[1])
        assert(ring:IsShown() and ring:GetAttribute("page") == page and #chat == said + 2
            and chat[#chat] == case[2], "an open wheel changed: " .. case[1])
        Launch()
        H.Closed()
    end
    mock.SetCombat(false)
end
for index = #chat, 1, -1 do chat[index] = nil end

-- A first window registered in a fight gets its page when the fight ends;
-- until then there is nothing to explain.
mock.SetCombat(true)
Example("DeckStatus")
mock.Macro(ADDONS)
H.Closed()
assert(#chat == 0, chat[1])
mock.SetCombat(false)
mock.Macro(ADDONS)
assert(ring:IsShown() and H.Shown("Deck Status"))
mock.Macro(ADDONS)
H.Closed()
Example("DeckNotes")
assert(Window("Alpha", { disabled = true }))
assert(not Window("Alpha"), "duplicate window")
assert(not DeckCentered:SetWindowDisabled("Missing", true))
assert(not DeckCentered:SetWindowDisabled("Alpha", "yes"))

local function Titles()
    local data = {}
    for slot = 1, 3 do data[slot] = tostring(ring:GetAttribute("w0-1-" .. slot .. "-kind")) end
    return table.concat(data, " ")
end
assert(Titles() == "nil activate activate", "alphabetical, the disabled one without action: " .. Titles())

for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    Launch()
    assert(ring:IsShown() and H.Shown("Alpha") and H.Shown("Deck Notes") and H.Shown("Deck Status"))
    assert(Grey() == 1)
    -- The disabled window keeps the top slot: nothing opens.
    Aim(0, 1)
    LetGo()
    assert(ring:IsShown() and #opened == 0)
    -- The second slot opens Deck Notes, once.
    Aim(0.7, 0.7)
    LetGo("PADRSTICKRIGHT")
    mock.Update()
    assert(#H.errors == 0, H.errors[1])
    assert(DeckNotesExampleWindow:IsShown() and not rawget(_G, "DeckStatusExampleWindow"))
    mock.Engine(DeckNotesExampleWindow.Hide, DeckNotesExampleWindow)
    H.Closed()
    assert(mock.cvars[AXIS] == "0")
end
mock.SetCombat(false)

-- The third slot is the other enabled window.
mock.SetCombat(true)
Launch()
Aim(1, 0)
LetGo("PADRSTICKRIGHT")
mock.Update()
assert(#H.errors == 0 and DeckStatusExampleWindow:IsShown())
mock.Engine(DeckStatusExampleWindow.Hide, DeckStatusExampleWindow)
H.Closed()
mock.SetCombat(false)

-- A fight starting with the Quick wheel open keeps the aim; letting go opens it once.
local function NotesAimed()
    Launch()
    Aim(0.7, 0.7)
end
NotesAimed()
mock.SetCombat(true)
assert(ring:IsShown() and H.Shown("Deck Notes"))
LetGo("PADRSTICKRIGHT")
mock.Update()
assert(DeckNotesExampleWindow:IsShown())
mock.Engine(DeckNotesExampleWindow.Hide, DeckNotesExampleWindow)
H.Closed()
-- B or the launcher while aimed: letting go picks nothing.
for _, cancel in ipairs({ function() mock.Tap("PAD2") end, Launch }) do
    NotesAimed()
    cancel()
    LetGo("PADRSTICKRIGHT")
    mock.Update()
    H.Closed()
    assert(not DeckNotesExampleWindow:IsShown())
end
-- Launched in combat with a dialog already open: nothing drawn or picked.
mock.Engine(H.blocker.Show, H.blocker)
NotesAimed()
assert(ring:IsShown() and not H.Drawn())
mock.Engine(H.blocker.Hide, H.blocker)
LetGo("PADRSTICKRIGHT")
mock.Update()
assert(not H.Drawn() and not DeckNotesExampleWindow:IsShown())
mock.Tap("PAD2")
H.Closed()
assert(mock.cvars[AXIS] == "0")
mock.SetCombat(false)

-- Changes apply at once outside combat...
assert(DeckCentered:SetWindowDisabled("Alpha", false))
assert(Titles() == "activate activate activate")
Launch()
assert(Grey() == 0)
Aim(0, 1)
LetGo()
assert(#opened == 1 and opened[1] == "Alpha")
H.Closed()
Launch()
assert(DeckCentered:SetWindowDisabled("Alpha", true))
H.Closed()
assert(Titles() == "nil activate activate", "an open Quick wheel closes to take the change")

-- ...and after the fight otherwise, also for windows registered during it.
mock.SetCombat(true)
assert(DeckCentered:SetWindowDisabled("Alpha", false))
assert(Window("Aardvark"))
assert(Titles() == "nil activate activate")
Launch()
assert(ring:IsShown() and Grey() == 1 and not H.Shown("Aardvark"))
mock.SetCombat(false)
assert(not ring:IsShown() and Titles() == "activate activate activate")
assert(ring:GetAttribute("w0-1-4-kind") == "activate")
Launch()
assert(H.Shown("Aardvark") and Grey() == 0)
Cancel()

-- A mapping that changes during a fight cannot be written to the ring any more:
-- a launch whose stick index went stale draws and picks nothing.
assert(DeckCentered:RegisterWheel(H.Spec("Spells", { { title = "Spell", icon = 1, spell = 7 } })))
Bind("F8")
local stickName = C_GamePad.StickIndexToConfigName
local function Remap(camera)
    C_GamePad.StickIndexToConfigName = function(index)
        if camera == "kept" then return stickName(index) end
        return index + 1 == camera and "Camera" or "Movement"
    end
    mock.Event("GAME_PAD_CONNECTED")
    mock.Event("GAME_PAD_CONFIGS_CHANGED")
end
-- Pushes right and lets go; returns how many windows and actions came of it.
local function Flick()
    local before, cast = #opened, #mock.actions
    local notes = rawget(_G, "DeckNotesExampleWindow")
    Stick(1, 0)
    mock.Press("PADRSTICKRIGHT")
    Stick(0.9, 0)
    mock.Update()
    LetGo("PADRSTICKRIGHT")
    mock.Update()
    return #opened - before + #mock.actions - cast + (notes and notes:IsShown() and 1 or 0)
end
local launchers = { Launch, function() mock.Tap("F8") end,
    function() mock.Macro("DeckCenteredWheel_Spells") end }
for _, camera in ipairs({ false, 1 }) do
    for index, launch in ipairs(launchers) do
        local case = ("launcher %d, camera %s"):format(index, tostring(camera))
        mock.SetCombat(true)
        mock.pad = false
        mock.Event("GAME_PAD_DISCONNECTED")
        mock.pad = true
        Remap(camera)
        launch()
        assert(not H.Drawn(), "drew " .. case)
        assert(mock.cvars[AXIS] == "0", case)
        assert(Flick() == 0, "picked " .. case)
        mock.Tap("PAD2")
        assert(not ring:IsShown() and #mock.overrides == 1, case)
        mock.SetCombat(false)
        Remap("kept")
    end
end
-- An open wheel loses its input the same way, with or without the event.
for _, notify in ipairs({ true, false }) do
    mock.SetCombat(true)
    Launch()
    assert(H.Drawn())
    local camera = C_GamePad.StickIndexToConfigName
    if not notify then
        -- A pick is armed: the next frame has to notice.
        mock.stick = { x = 0, y = 1 }
        mock.Press("PADRSTICKUP")
        assert(ring:GetAttribute("aimed"))
    end
    C_GamePad.StickIndexToConfigName = function() return "Movement" end
    if notify then mock.Event("GAME_PAD_CONFIGS_CHANGED") else mock.Update() end
    assert(ring:IsShown() and not H.Drawn() and mock.cvars[AXIS] == "0")
    if not notify then
        mock.stick = { x = 0, y = 0.3 }
        mock.Release("PADRSTICKUP")
    end
    assert(Flick() == 0)
    C_GamePad.StickIndexToConfigName = camera
    mock.Tap("PAD2")
    assert(not ring:IsShown())
    -- With the mapping back, the next launch works, still in the same fight.
    Launch()
    assert(H.Drawn())
    mock.Tap("PAD2")
    mock.SetCombat(false)
end
assert(#H.errors == 0, H.errors[1])
Bind(nil)

-- The launcher's own key is not taken from it as a wheel control.
for index = 1, 8 do assert(Window("Page" .. index)) end
Bind("PADRSHOULDER")
mock.Tap("PADRSHOULDER")
assert(ring:IsShown() and ring:GetAttribute("page") == 1)
-- The launcher holds the right shoulder, so only its left prompt shows.
assert(Top() == 5 and H.Shown(ns.labels.wheelAddonWindows .. "  1/2") and not H.Shown(ns.labels.wheelQuick)
    and not H.Shown("RB"), "no top block: " .. Top())
assert(mock.Override("PADRSHOULDER") == route and mock.Override("PADLSHOULDER") ~= nil)
mock.Tap("PADLSHOULDER")
assert(ring:GetAttribute("page") == 2)
mock.Tap("PADRSHOULDER")
assert(not ring:IsShown())
Bind(nil)

-- The Quick wheel's own groups: one page of fixed slots with gaps, each page
-- with its own empty text.
local function Item(id)
    return { title = "Item " .. id, icon = id, item = id }
end
local function Pages(groups)
    ns.SetQuickWheel({ version = 1, title = "Quick", groups = groups },
        "DeckCenteredQuickWheel", BINDING)
end
-- Pushes the stick at a slot and lets go.
local function PickSlot(slot)
    local angle = math.pi / 2 - (slot - 1) * math.pi / 4
    local x, y = math.cos(angle), math.sin(angle)
    local key = math.abs(x) > math.abs(y) and (x > 0 and "PADRSTICKRIGHT" or "PADRSTICKLEFT")
        or (y > 0 and "PADRSTICKUP" or "PADRSTICKDOWN")
    Stick(x, y)
    mock.Press(key)
    LetGo(key)
end
-- Which side of the middle the label of a title is drawn on.
local function Where(title)
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            if frame:IsVisible() and region.shown and region.text == title then
                local x, y = region.point[4], region.point[5]
                return (x > 1 and 1 or x < -1 and -1 or 0) .. " " .. (y > 1 and 1 or y < -1 and -1 or 0)
            end
        end
    end
end
Pages({
    { title = "Fixed", fixed = true, emptyText = "Nothing fixed", entries = { [1] = Item(11), [3] = Item(13),
        [8] = Item(18) } },
    { title = "Empty", fixed = true, emptyText = "Nothing here", entries = {} },
    { title = "Listed", emptyText = "Nothing listed", entries = {} },
    -- With the first slot free, "#" would call this page empty.
    { title = "Late", fixed = true, emptyText = "Nothing late", entries = { [3] = Item(23) } },
})
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    Launch()
    assert(Where("Item 11") == "0 1" and Where("Item 13") == "1 0" and Where("Item 18") == "-1 1")
    assert(not H.Shown("Nothing fixed"), "a page with gaps counts as empty")
    local used = #mock.actions
    for _, slot in ipairs({ 2, 4, 5, 6, 7 }) do
        PickSlot(slot)
        assert(ring:IsShown() and #mock.actions == used, "an empty slot picked: " .. slot)
    end
    for _, slot in ipairs({ 1, 3, 8 }) do
        if not ring:IsShown() then Launch() end
        PickSlot(slot)
        H.Closed()
        local action = mock.actions[#mock.actions]
        assert(#mock.actions == used + 1 and action.value == "item:1" .. slot, "slot " .. slot)
        used = #mock.actions
    end
    Launch()
    mock.Tap("PADRSHOULDER")
    assert(H.Shown("Nothing here") and not H.Shown("Item 11"))
    mock.Tap("PADRSHOULDER")
    assert(H.Shown("Nothing listed") and not H.Shown("Nothing here"))
    mock.Tap("PADRSHOULDER")
    assert(H.Shown("Item 23") and not H.Shown("Nothing late") and not H.Shown("Nothing listed"))
    mock.Tap("PAD2")
    H.Closed()
end
mock.SetCombat(false)
assert(#H.errors == 0, H.errors[1])

-- A launcher per content: it opens there, turns an open wheel there, and
-- closes a wheel that shows it.
local function Group(title, key, from, to)
    local entries = {}
    for id = from, to do entries[#entries + 1] = Item(id) end
    return { title = title, key = key, entries = entries }
end
local CONTENTS = { Group("Eats", "consumables", 31, 31), Group("Errands", "quest", 41, 49),
    Group("Windows", "windows", 51, 51) }
Pages(CONTENTS)
assert(DeckCentered:RegisterWheel(H.Spec("Other", { { title = "Other entry", icon = 1, spell = 9 } })))
local function Page() return ring:GetAttribute("page") end
local function Shoulder(key, page)
    mock.Tap(key)
    assert(Page() == page, "shoulder to " .. page .. ", got " .. Page())
end
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    local used = #mock.actions
    -- Each opens its page, and the shoulders reach the others.
    for _, case in ipairs({ { CONSUMABLES, 1, "Item 31" }, { QUEST, 2, "Item 41" }, { ADDONS, 4, "Item 51" } }) do
        mock.Macro(case[1])
        assert(ring:IsShown() and Page() == case[2] and H.Shown(case[3]), case[1])
        Shoulder("PADRSHOULDER", case[2] % 4 + 1)
        Shoulder("PADLSHOULDER", case[2])
        Shoulder("PADLSHOULDER", (case[2] - 2) % 4 + 1)
        mock.Tap("PAD2")
        H.Closed()
    end
    -- Another content's launcher turns the page and drops the aim.
    mock.Macro(CONSUMABLES)
    Aim(0, 1)
    assert(ring:GetAttribute("aimed"))
    mock.Macro(QUEST)
    assert(ring:IsShown() and Page() == 2 and H.Shown("Item 41") and not H.Shown("Item 31"))
    assert(not ring:GetAttribute("aimed") and not ring:GetAttribute("sticky"), "the aim stayed")
    LetGo()
    assert(ring:IsShown() and #mock.actions == used, "the dropped aim picked")
    -- Its own closes it from either of its pages, without a pick.
    Aim(0, 1)
    mock.Macro(QUEST)
    LetGo()
    H.Closed()
    mock.Macro(QUEST)
    Shoulder("PADRSHOULDER", 3)
    mock.Macro(QUEST)
    H.Closed()
    assert(#mock.actions == used)
    -- The first page's launchers close any page.
    mock.Macro(ADDONS)
    Launch()
    H.Closed()
    -- A page launcher replaces another wheel, without a pick.
    H.Open("Other")
    Aim(0, 1)
    mock.Macro(QUEST)
    assert(ring:IsShown() and ring:GetAttribute("active") == 0 and Page() == 2 and H.Shown("Item 41"))
    LetGo()
    assert(#mock.actions == used)
    mock.Tap("PAD2")
    H.Closed()
    -- A registered wheel's launcher works as before, also over the Quick wheel.
    mock.Macro(QUEST)
    H.Open("Other")
    assert(ring:GetAttribute("active") ~= 0 and Page() == 1 and H.Shown("Other entry"))
    H.Open("Other")
    H.Closed()
    mock.SetCombat(false)
end
-- Content that is gone leaves no page behind.
Pages({ CONTENTS[1], CONTENTS[3] })
assert(not ring:GetAttribute("w0-quest-first") and not ring:GetAttribute("w0-quest-last"))
assert(ring:GetAttribute("w0-windows-first") == 2 and ring:GetAttribute("w0-windows-last") == 2)
mock.Macro(QUEST)
H.Closed()
mock.Macro(CONSUMABLES)
mock.Macro(QUEST)
assert(ring:IsShown() and Page() == 1, "a missing page changed an open wheel")
mock.Macro(CONSUMABLES)
H.Closed()
assert(#H.errors == 0, H.errors[1])

-- The item pages, from the bags: the windows, consumables, then quest items.
DeckCenteredDB.quickWheel = nil
local function Potion(name, level)
    return { name = name, level = level, sub = 1, spell = "Potion", lines = { "Use: Restores health." } }
end
mock.items[1] = { name = "Bread", spell = "food", sub = 5 }
mock.items[2] = Potion("Weak Potion", 10)
mock.items[3] = Potion("Strong Potion", 20)
mock.items[4] = { name = "Flare", class = 12, spell = "Flare" }
for id = 11, 20 do mock.items[id] = { name = "Errand " .. id, class = 12, spell = "Use" } end
local function Bags(...)
    mock.bag = { ... }
    mock.Event("BAG_UPDATE_DELAYED")
end
local function Settle(...)
    Bags(...)
    mock.Update()
end
local FOOD, HEALING = 1, 3
Settle(1, 2)
assert(ring:GetAttribute("w0-windows-first") == 1 and ring:GetAttribute("w0-consumables-first") == 3
    and ring:GetAttribute("w0-quest-first") == 4)
local function Used(id, count)
    local action = mock.actions[#mock.actions]
    return #mock.actions == count and action.kind == "item" and action.value == "item:" .. id and not action.unit
end
-- A pick uses exactly the shown item once, food in combat included: whether
-- the game allows it there is the game's to say.
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    for slot, id in pairs({ [FOOD] = 1, [HEALING] = 2 }) do
        mock.Macro(CONSUMABLES)
        assert(H.Shown("Bread") and H.Shown("Weak Potion") and Grey() == 0)
        local used = #mock.actions
        PickSlot(slot)
        mock.Update()
        H.Closed()
        assert(Used(id, used + 1), "slot " .. slot)
    end
    mock.SetCombat(false)
end

-- Loot outside combat shows at the next opening.
Settle(1, 2, 3)
mock.Macro(CONSUMABLES)
assert(H.Shown("Strong Potion") and not H.Shown("Weak Potion"))
mock.Macro(CONSUMABLES)

-- With the wheel open the page, items and aim stay, and the change waits.
Settle(1, 2)
mock.Macro(CONSUMABLES)
Stick(1, -1)
mock.Press("PADRSTICKDOWN")
assert(ring:GetAttribute("sticky") == 4)
local reads = mock.reads
Settle(1, 2, 3, 4)
mock.Update()
assert(mock.reads == reads, "bags read with the wheel open")
assert(ring:IsShown() and Page() == 3 and ring:GetAttribute("sticky") == 4 and H.Shown("Weak Potion")
    and not H.Shown("Strong Potion"))
mock.Tap("PAD2")
mock.Release("PADRSTICKDOWN")
Stick(0, 0)
H.Closed()
mock.Update(0.1)
assert(mock.reads == reads + 1)
mock.Macro(CONSUMABLES)
assert(H.Shown("Strong Potion") and ring:GetAttribute("w0-4-1-value") == "item:4")
mock.Macro(CONSUMABLES)

-- A window picked while a refresh waits runs as picked, although the refresh
-- moves its page: gear with a use goes before consumables.
mock.items[605] = { name = "Band", spell = "Use", equip = "INVTYPE_TRINKET" }
Settle(4)
local errands = { 4 }
for id = 11, 20 do errands[#errands + 1] = id end
for _, combat in ipairs({ false, true }) do
    Settle(4)
    mock.Macro(ADDONS)
    assert(Page() == 1 and H.Shown("Aardvark"))
    mock.worn = { [13] = 605 }
    mock.Event("PLAYER_EQUIPMENT_CHANGED", 13, true)
    Bags(unpack(errands))
    mock.SetCombat(combat)
    local before = #opened
    Aim(0, 1)
    LetGo()
    mock.Update()
    assert(#H.errors == 0, H.errors[1])
    assert(#opened == before + 1 and opened[#opened] == "Aardvark", "not the picked window")
    mock.SetCombat(false)
    mock.Update(0.1)
    assert(ring:GetAttribute("w0-windows-first") == 5)
    mock.worn = {}
    mock.Event("PLAYER_EQUIPMENT_CHANGED", 13, true)
    mock.Update(0.1)
end

-- Loot during a fight shows when it is over.
Settle(1)
mock.SetCombat(true)
reads = mock.reads
Settle(1, 3, 4)
mock.Update()
assert(mock.reads == reads, "bags read in combat")
mock.Macro(QUEST)
assert(not H.Shown("Flare") and H.Shown(ns.labels.wheelNoQuestItems))
mock.Macro(QUEST)
mock.SetCombat(false)
mock.Update(0.1)
mock.Macro(QUEST)
assert(H.Shown("Flare"))
mock.Macro(QUEST)

-- A fight starting right after a bag change has the new items.
Settle(1)
Bags(1, 3)
mock.SetCombat(true)
mock.Macro(CONSUMABLES)
assert(H.Shown("Strong Potion"), "the fight started with old items")
mock.Macro(CONSUMABLES)
mock.SetCombat(false)
mock.Update(0.1)

-- Several events in a frame cost one read, and none is made unasked.
reads = mock.reads
for _ = 1, 5 do mock.Event("BAG_UPDATE_DELAYED") end
mock.Event("QUEST_LOG_UPDATE")
mock.Event("PLAYER_LEVEL_UP", 61)
assert(mock.reads == reads, "read before the next frame")
mock.Update()
mock.Update()
assert(mock.reads == reads + 1, "reads: " .. mock.reads - reads)
for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD" }) do
    mock.Event(event)
    mock.Update()
    reads = reads + 1
    assert(mock.reads == reads + 1, "no read after " .. event)
end

-- An item whose data is missing appears once it arrives.
mock.items[3].unloaded = true
Settle(1, 3)
assert(mock.requested[3] == 1)
mock.Macro(CONSUMABLES)
assert(not H.Shown("Strong Potion"))
mock.Macro(CONSUMABLES)
reads = mock.reads
mock.Event("ITEM_DATA_LOAD_RESULT", 2, true)
mock.Event("ITEM_DATA_LOAD_RESULT", 3, false)
mock.Update()
assert(mock.reads == reads, "read for another item or a failed load")
mock.items[3].unloaded = nil
mock.Event("ITEM_DATA_LOAD_RESULT", 3, true)
mock.Update()
mock.Macro(CONSUMABLES)
assert(H.Shown("Strong Potion"))
mock.Macro(CONSUMABLES)
H.Closed()
assert(#H.errors == 0, H.errors[1])

-- Count and cooldown on item icons, followed while the wheel is open.
local BREAD, BANDAGE, FLARE = 1, 21, 4
mock.items[BANDAGE] = { name = "Bandage", spell = "firstAid", sub = 7 }
local function Icon(id) return mock.items[id].icon or 1000 + id end
-- The drawn count, cooldown and greyness of an item's slot.
local function Detail(id)
    local count, cooldown, grey
    for _, frame in ipairs(mock.frames) do
        if frame:IsVisible() then
            for _, region in ipairs(frame.regions) do
                local point = rawget(region, "point")
                if region.shown and point and point[1] == "BOTTOMRIGHT" and type(point[2]) == "table"
                    and rawget(point[2], "texture") == Icon(id) then count = region.text end
                if region.shown and rawget(region, "texture") == Icon(id) then grey = region.desaturated or false end
            end
            local over = frame.template == "CooldownFrameTemplate" and rawget(frame, "allPoints")
            if over and over.texture == Icon(id) and frame.shown then cooldown = rawget(frame, "cooldown") end
        end
    end
    return count, cooldown, grey
end
-- The disabled art now showing.
local function DisabledArt()
    local found = 0
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            if frame:IsVisible() and region.shown and rawget(region, "atlas") == "gamepad-radial-menu-disabled" then
                found = found + 1
            end
        end
    end
    return found
end
local function Shows(id, count, start, grey, case)
    local drawn, cooldown, greyed = Detail(id)
    assert(drawn == count, case .. ": count " .. tostring(drawn))
    assert((cooldown and cooldown[1]) == start, case .. ": cooldown " .. tostring(cooldown and cooldown[1]))
    assert(greyed == grey, case .. ": grey " .. tostring(greyed))
    assert(DisabledArt() == 0, case .. ": disabled art on an item")
end
-- No count, cooldown or greyed item anywhere in what is drawn.
local function Bare(case)
    for _, frame in ipairs(mock.frames) do
        if frame:IsVisible() then
            assert(not (frame.template == "CooldownFrameTemplate" and rawget(frame, "cooldown")), case .. ": cooldown")
            for _, region in ipairs(frame.regions) do
                local point = rawget(region, "point")
                assert(not (region.shown and point and point[1] == "BOTTOMRIGHT" and type(point[2]) == "table"
                    and region.text ~= ""), case .. ": count")
                assert(not (region.shown and rawget(region, "desaturated")), case .. ": grey")
            end
        end
    end
end
local function Change(event, combat)
    mock.Event(event)
    mock.Update(combat and 0.02 or 0.1)
end
local addon = CreateFrame("Button", "PartyCaster", UIParent, "SecureHandlerClickTemplate")
addon:RegisterForClicks("AnyDown")
assert(DeckCentered:RegisterWheel({ version = 1, id = "Group", title = "Group", layout = "party" }))
SecureHandlerSetFrameRef(addon, "wheel", DeckCenteredWheel_Group)
addon:SetAttribute("_onclick", [[ self:GetFrameRef("wheel"):RunAttribute("cast", 2061) ]])
mock.group, mock.units.party1 = "party", true

for _, combat in ipairs({ false, true }) do
    local case = combat and "in combat" or "outside combat"
    mock.items[BREAD].uses, mock.items[BANDAGE].uses = nil, 3
    mock.items[BREAD].cooldown, mock.items[BANDAGE].cooldown = { 100, 60, 1 }, nil
    Settle({ BREAD, 5 }, BANDAGE, FLARE)
    mock.SetCombat(combat)
    mock.Macro(CONSUMABLES)
    -- A stack, and a bandage with charges; one cooling down, one not.
    Shows(BREAD, "5", 100, false, case)
    Shows(BANDAGE, "3", nil, false, case)
    -- Both follow while the wheel is open.
    mock.items[BREAD].cooldown, mock.items[BANDAGE].cooldown = nil, { 200, 30, 1 }
    Change("BAG_UPDATE_COOLDOWN", combat)
    Shows(BREAD, "5", nil, false, case .. ", finished")
    Shows(BANDAGE, "3", 200, false, case .. ", started")
    -- A cooldown still waiting to start is not running yet.
    mock.items[BANDAGE].cooldown = { 200, 30, 0 }
    Change("BAG_UPDATE_COOLDOWN", combat)
    Shows(BANDAGE, "3", nil, false, case .. ", waiting")
    -- The last one used: the slot stays, greyed, with the count 0.
    mock.bag = { { BREAD, 4 }, false, FLARE }
    Change("BAG_UPDATE_DELAYED", combat)
    assert(ring:IsShown())
    Shows(BREAD, "4", nil, false, case)
    Shows(BANDAGE, "0", nil, true, case .. ", run out")
    assert(H.Shown("Bandage") and ring:GetAttribute("w0-3-5-value") == "item:21", "the slot went")
    mock.Macro(CONSUMABLES)
    if combat then
        mock.Macro(CONSUMABLES)
        Shows(BANDAGE, "0", nil, true, "opened again in the fight")
        mock.Macro(CONSUMABLES)
    end
    -- A quest item has them too.
    mock.items[FLARE].cooldown = { 300, 10, 1 }
    mock.Macro(QUEST)
    Shows(FLARE, "1", 300, false, case .. ", quest item")
    -- Nothing of it is left on a window page, a registered or a party wheel.
    mock.Macro(ADDONS)
    Bare(case .. ", window page")
    Change("BAG_UPDATE_DELAYED", combat)
    Bare(case .. ", window page after an event")
    mock.Macro(QUEST)
    H.Open("Other")
    assert(H.Shown("Other entry"))
    Bare(case .. ", registered wheel")
    mock.Macro(QUEST)
    mock.Click("PartyCaster", "LeftButton", true)
    assert(ring:IsShown() and ring:GetAttribute("active") ~= 0)
    Bare(case .. ", party wheel")
    mock.Tap("PAD2")
    mock.SetCombat(false)
    mock.items[FLARE].cooldown = nil
end

-- A withheld or failing answer leaves out that detail alone, and the item can
-- still be picked.
local cooldownOf, countOf = C_Container.GetItemCooldown, C_Item.GetItemCount
local function Fails() error("no answer") end
local function Withheld() return mock.Secret(100), mock.Secret(60), mock.Secret(1) end
mock.items[BREAD].cooldown, mock.items[BANDAGE].uses = { 100, 60, 1 }, nil
Settle({ BREAD, 5 })
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    for _, broken in ipairs({ Fails, Withheld }) do
        for _, which in ipairs({ "cooldown", "count" }) do
            local case = which .. (broken == Fails and " fails" or " is withheld")
            mock.Macro(CONSUMABLES)
            Shows(BREAD, "5", 100, false, case)
            if which == "cooldown" then
                C_Container.GetItemCooldown = broken
            else
                C_Item.GetItemCount = broken
            end
            Change("BAG_UPDATE_COOLDOWN", combat)
            Shows(BREAD, which == "count" and "" or "5", which == "count" and 100 or nil, false, case)
            local used = #mock.actions
            PickSlot(1)
            assert(Used(BREAD, used + 1), case .. ": not pickable")
            C_Container.GetItemCooldown, C_Item.GetItemCount = cooldownOf, countOf
        end
    end
    mock.SetCombat(false)
end
mock.items[BREAD].cooldown = nil
mock.group, mock.units.party1 = nil, nil
H.Closed()
assert(#H.errors == 0, H.errors[1])

-- A tooltip whose text comes after the name fills its slot when it arrives.
-- The event for every tooltip issued so far, the wheel's own included.
local function Updates()
    for instance = 1, #mock.tooltips do mock.Event("TOOLTIP_DATA_UPDATE", instance) end
    mock.Update()
end
mock.items[3].late = true
Settle(1, 3)
mock.Macro(CONSUMABLES)
assert(not H.Shown("Strong Potion"))
mock.Macro(CONSUMABLES)
reads = mock.reads
Updates()
mock.Event("TOOLTIP_DATA_UPDATE")
mock.Event("TOOLTIP_DATA_UPDATE", #mock.tooltips + 100)
mock.Update()
assert(mock.reads == reads, "read for an unchanged text, no ID or an unknown one")
mock.items[3].late = nil
Updates()
mock.Macro(CONSUMABLES)
assert(mock.reads == reads + 1 and H.Shown("Strong Potion"))
mock.Macro(CONSUMABLES)
-- The event again after every read.
for _ = 1, 5 do Updates() end
assert(mock.reads == reads + 1, "reads: " .. mock.reads - reads)
-- A text that differs every time is looked at once, not without end.
mock.items[2].ticking = true
Settle(1, 2)
reads = mock.reads
for _ = 1, 10 do Updates() end
assert(mock.reads == reads + 1, "reads: " .. mock.reads - reads)
mock.items[2].ticking = nil

-- A wheel hidden in combat: launched while another UI has the input.
Settle(1, 4)
local function Hidden()
    mock.SetCombat(true)
    H.blocker:Show()
    Launch()
    assert(ring:IsShown() and not H.Drawn() and mock.cvars[AXIS] == "0", "not hidden")
    H.blocker:Hide()
    mock.Update()
    assert(not H.Drawn(), "the other UI's end drew it")
end
local function Over()
    mock.Tap("PAD2")
    mock.SetCombat(false)
    mock.Update(0.1)
    H.Closed()
end
-- Another page's macro shows it there at once, ready to pick.
Hidden()
mock.Macro(QUEST)
assert(ring:IsShown() and Page() == 4 and H.Drawn() and H.Shown("Flare") and mock.cvars[AXIS] == "1")
local used = #mock.actions
PickSlot(1)
mock.Update()
assert(Used(4, used + 1), "the drawn wheel does not pick")
mock.SetCombat(false)
mock.Update(0.1)
-- The hidden page's macro releases it, and the next press shows it.
Hidden()
mock.Macro(CONSUMABLES)
H.Closed()
mock.Macro(CONSUMABLES)
assert(ring:IsShown() and Page() == 3 and H.Drawn() and H.Shown("Bread"))
Over()
-- While the other UI is there, it stays hidden; a later press still shows it.
mock.SetCombat(true)
H.blocker:Show()
Launch()
mock.Macro(QUEST)
assert(ring:IsShown() and Page() == 4 and not H.Drawn() and mock.cvars[AXIS] == "0")
H.blocker:Hide()
mock.Macro(ADDONS)
assert(Page() == 1 and H.Drawn() and H.Shown("Aardvark"))
Over()
-- The general launcher still only releases it.
Hidden()
Launch()
H.Closed()
mock.SetCombat(false)
mock.Update(0.1)
assert(#H.errors == 0, H.errors[1])

-- An addon's own wheel cannot ask for a bag item's count or cooldown.
assert(DeckCentered:RegisterWheel(H.Spec("Counted", { { title = "Not an item", icon = 1, spell = 9, itemID = 1 } })))
mock.counted, mock.cooled = {}, {}
H.Open("Counted")
assert(H.Shown("Not an item") and not next(mock.counted) and not next(mock.cooled), "a public itemID counted")
H.Open("Counted")
H.Closed()

-- A read held back is tried again after a tenth of a second, not every frame.
Settle(1)
mock.Macro(CONSUMABLES)
reads = mock.reads
Settle(1, 3)
mock.Macro(CONSUMABLES)
mock.Update(0.05)
assert(mock.reads == reads, "looked again too soon")
mock.Update(0.06)
assert(mock.reads == reads + 1)

-- The block above the ring as GamepadRadial's: the page's title in the place of
-- "Main Menu", nothing else written, and the prompts in Blizzard's size.
do
    local info = C_Texture.GetAtlasInfo
    C_Texture.GetAtlasInfo = function(atlas)
        if atlas == "prompt-PADLSHOULDER" then return { width = 76, height = 75 } end
        if atlas == "prompt-PADRSHOULDER" then return { width = 64, height = 64 } end
        return info(atlas)
    end
    InputIconTextureSetUtility = { GetNormalActiveInputIconButtonTexture = function(key)
        return "prompt-" .. key
    end }
    local function Visible(wanted)
        local found = {}
        for _, frame in ipairs(mock.frames) do
            for _, region in ipairs(frame.regions) do
                if frame:IsVisible() and region.shown and wanted(region) then found[#found + 1] = region end
            end
        end
        return found
    end
    local function Titled(title)
        local found = Visible(function(region) return region.text == title end)
        assert(#found == 1, title .. ": " .. #found)
        local header, point = found[1], found[1].point
        assert(point[1] == "BOTTOM" and point[2] == header.frame and point[3] == "CENTER"
            and point[4] == 0 and point[5] == 310, "title position")
        assert(table.concat(header.textColor, ",") == "1,1,1", "title color")
        assert(#Visible(function(region) return region.text == ns.labels.wheelQuick end) == 0)
        return header
    end
    local function Prompt(key, size, x)
        local found = Visible(function(region) return rawget(region, "atlas") == "prompt-" .. key end)
        assert(#found == 1, key)
        local icon, frame = found[1], found[1].frame
        assert(icon.width == size and icon.height == size, key .. " size " .. tostring(icon.width))
        assert(frame.width == 26 and frame.height == 26)
        local point = frame.point
        assert(point[1] == "CENTER" and point[3] == "CENTER" and point[4] == x and point[5] == -2,
            key .. " at " .. tostring(point[4]))
        return point[2]
    end
    mock.Macro(CONSUMABLES)
    local header = Titled(ns.labels.wheelConsumables)
    -- Four dots, 20 apart: the outer ones 30 from the middle.
    local row = Prompt("PADLSHOULDER", 36, -53.5)
    assert(Prompt("PADRSHOULDER", 26, 53.5) == row)
    assert(row.point[1] == "TOP" and row.point[2] == header and row.point[3] == "BOTTOM"
        and row.point[5] == -24, "dot row")
    mock.Tap("PADRSHOULDER")
    Titled(ns.labels.wheelQuestItems)
    mock.Tap("PADRSHOULDER")
    Titled(ns.labels.wheelAddonWindows .. "  1/2")
    mock.Tap("PADRSHOULDER")
    Titled(ns.labels.wheelAddonWindows .. "  2/2")
    mock.Tap("PAD2")
    H.Closed()
    InputIconTextureSetUtility, C_Texture.GetAtlasInfo = nil, info
end

-- The equipment page: worn items with a use, picked by their inventory slot.
local EQUIPMENT = "DeckCenteredQuickWheelEquipment"
local function Gear(worn)
    mock.worn = worn
    mock.Event("PLAYER_EQUIPMENT_CHANGED", 13, true)
    mock.Update()
end
local function Says(label)
    local before = #chat
    mock.Macro(EQUIPMENT)
    assert(not ring:IsShown() and #chat == before + 1 and chat[#chat] == label,
        tostring(chat[#chat]))
end
mock.items[601] = { name = "Charm", spell = "Use", equip = "INVTYPE_TRINKET" }
mock.items[602] = { name = "Sword", spell = "Use" }
mock.items[603] = { name = "Club" }
Says(ns.labels.wheelNoEquipment)
assert(ring:GetAttribute("w0-equipment-first") == nil)
-- Gear put on in a fight shows after it; meanwhile the macro stays quiet.
mock.SetCombat(true)
Gear({ [13] = 601, [14] = 601, [16] = 602 })
assert(ring:GetAttribute("w0-equipment-first") == nil)
local before = #chat
mock.Macro(EQUIPMENT)
assert(not ring:IsShown() and #chat == before, "no reason to give yet")
mock.SetCombat(false)
mock.Update(0.2)
assert(ring:GetAttribute("w0-equipment-first") == 1 and ring:GetAttribute("w0-consumables-first") == 2
    and ring:GetAttribute("w0-quest-first") == 3 and ring:GetAttribute("w0-windows-first") == 4)
-- Each pick uses its own slot, also of two identical trinkets, and equips
-- nothing: the macro "/use" never does.
local function Picks(x, y, slot)
    mock.Macro(EQUIPMENT)
    local count = #mock.actions
    Aim(x, y)
    LetGo()
    local action = mock.actions[count + 1]
    assert(#mock.actions == count + 1 and action.kind == "macro" and action.value == "/use " .. slot,
        tostring(action and action.value))
end
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    Picks(0, 1, 13)
    Picks(0.7, 0.7, 14)
    Picks(1, 0, 16)
    mock.SetCombat(false)
end
local function Icon(title)
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            if frame:IsVisible() and region.shown and region.text == title then return region end
        end
    end
end
local function Grey()
    local count = 0
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            if frame:IsVisible() and region.shown and rawget(region, "desaturated") then count = count + 1 end
        end
    end
    return count
end
-- A weapon swapped in a fight: the open wheel follows what the slot holds.
mock.SetCombat(true)
mock.wornCooldown[16] = { 100, 30, 1 }
mock.cooled = {}
mock.Macro(EQUIPMENT)
assert(H.Shown("Sword") and H.Shown("Charm") and Grey() == 0 and not next(mock.cooled))
local function Cooling()
    local found = 0
    for _, frame in ipairs(mock.frames) do
        if frame.template == "CooldownFrameTemplate" and frame:IsVisible() and rawget(frame, "cooldown") and frame.cooldown[1] == 100 and frame.cooldown[2] == 30 then found = found + 1 end
    end
    return found
end
assert(Cooling() == 1, "cooldown of the worn weapon")
mock.wornCooldown[16] = nil
mock.worn[16] = 603
mock.Event("PLAYER_EQUIPMENT_CHANGED", 16, true)
assert(H.Shown("Club") and not H.Shown("Sword") and Grey() == 1 and Cooling() == 0)
assert(DisabledArt() == 0, "a worn item without a use is not disabled")
assert(table.concat(Icon("Club").textColor, ",") == "0.5,0.5,0.5", "label of a swapped item without a use")
-- The grey of a worn slot does not stay with its place on the next page.
mock.Macro(ADDONS)
local third = assert(Icon("Deck Notes"), "no window in the third slot")
assert(table.concat(third.textColor, ",") ~= "0.5,0.5,0.5", "grey left behind")
mock.Macro(EQUIPMENT)
assert(H.Shown("Club"))
mock.worn[16] = nil
mock.Event("PLAYER_EQUIPMENT_CHANGED", 16, false)
assert(not H.Shown("Club") and Grey() == 1 and DisabledArt() == 0, "an emptied slot is not disabled")
-- It keeps its action.
assert(ring:GetAttribute("w0-1-3-kind") == "macro" and ring:GetAttribute("w0-1-3-value") == "/use 16")
mock.worn[16] = 602
mock.Event("PLAYER_EQUIPMENT_CHANGED", 16, true)
assert(H.Shown("Sword") and Grey() == 0 and table.concat(Icon("Sword").textColor, ",") ~= "0.5,0.5,0.5")
-- Restricted cooldowns show none and leave the pick.
local cooldown = GetInventoryItemCooldown
GetInventoryItemCooldown = function() return mock.Secret(100), 30, 1 end
mock.Event("BAG_UPDATE_COOLDOWN")
assert(Cooling() == 0 and #H.errors == 0 and H.Shown("Sword"))
GetInventoryItemCooldown = cooldown
mock.Macro(EQUIPMENT)
H.Closed()
mock.SetCombat(false)
assert(#H.errors == 0, H.errors[1])
-- Taking everything off removes the page.
Gear({})
assert(ring:GetAttribute("w0-equipment-first") == nil)
Says(ns.labels.wheelNoEquipment)
-- A name still loading joins the page when it arrives.
mock.items[601].unloaded = true
Gear({ [13] = 601 })
assert(ring:GetAttribute("w0-equipment-first") == nil)
-- The page is on its way, so there is no reason to give.
local said = #chat
mock.Macro(EQUIPMENT)
assert(not ring:IsShown() and #chat == said, "a reason while a name loads")
mock.items[601].unloaded = nil
mock.Event("ITEM_DATA_LOAD_RESULT", 601, true)
mock.Update()
assert(ring:GetAttribute("w0-equipment-first") ~= nil)
-- Switched off, the page goes and its macro says so.
DeckCenteredDB.quickWheel = { equipment = false }
ns.PublishQuickWheel()
assert(ring:GetAttribute("w0-equipment-first") == nil)
Says(ns.labels.wheelPageOff.equipment)
DeckCenteredDB.quickWheel = nil
-- With only the lower trinket usable, the first place stays empty.
Gear({ [14] = 601 })
local page = ring:GetAttribute("w0-equipment-first")
assert(page and ring:GetAttribute("w0-" .. page .. "-1-kind") == nil)
Picks(0.7, 0.7, 14)
Gear({})

-- The switches on the wheel's settings subpage, through the core's own loader.
DeckCenteredDB.quickWheel = { consumables = false }
ns.CreateSettingsPages = function() end
assert(loadfile("DeckCentered/DeckCentered.lua"))("DeckCentered", ns)
mock.Event("ADDON_LOADED", "DeckCentered")
-- A saved switch applies at login.
assert(ring:GetAttribute("w0-consumables-first") == nil and ring:GetAttribute("w0-quest-first") == 1)
local switches = {}
for _, provider in ipairs(ns.providers) do
    if provider.id == "QuickWheel" then
        for _, control in ipairs(provider.controls) do switches[control.key] = control end
    end
end
Settle(1, 4)
switches.consumables.set(true)
mock.Macro(CONSUMABLES)
assert(ring:IsShown() and Page() == 3 and H.Shown("Bread"))
mock.Macro(CONSUMABLES)
-- Outside combat: the next opening is without the page, and its macro says why.
switches.consumables.set(false)
Launch()
assert(H.Shown("Flare") and not H.Shown("Bread") and ring:GetAttribute("w0-windows-first") == 2)
Cancel()
for index = #chat, 1, -1 do chat[index] = nil end
mock.Macro(CONSUMABLES)
H.Closed()
assert(#chat == 1 and chat[1] == ns.labels.wheelPageOff.consumables, "a switched off page is not explained")
switches.consumables.set(true)
-- In combat: after the fight.
mock.SetCombat(true)
switches.quest.set(false)
mock.Macro(QUEST)
assert(ring:IsShown() and H.Shown("Flare"), "a switch applied during the fight")
mock.Macro(QUEST)
mock.SetCombat(false)
mock.Update(0.1)
assert(ring:GetAttribute("w0-quest-first") == nil and ring:GetAttribute("w0-windows-first") == 2)
for index = #chat, 1, -1 do chat[index] = nil end
mock.Macro(QUEST)
H.Closed()
assert(#chat == 1 and chat[1] == ns.labels.wheelPageOff.quest)
switches.quest.set(true)
assert(ring:GetAttribute("w0-quest-first") == 4)
assert(#H.errors == 0, H.errors[1])

-- The examples still open their own windows without the host.
DeckCentered = nil
SlashCmdList.DECKNOTES()
SlashCmdList.DECKSTATUS()
assert(DeckNotesExampleWindow:IsShown() and DeckStatusExampleWindow:IsShown())
assert(#H.errors == 0)
host("secure quick: ok")
