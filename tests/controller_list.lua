-- DeckCentered/List.lua: the controller list that looks like the drawer menu.
-- Simulation only: see tests/lib/list_mock.lua.
local World = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()

local M, ns, anchor, log, errors
local function Fresh(setup)
    M = World({ setup = setup })
    ns, errors = M.core, M.errors
    anchor = M.CreateFrame("Button", UIParent)
    log = {}
end

local function Rows(count, extra)
    local rows = {}
    for index = 1, count do
        local name = "Row" .. index
        rows[index] = { text = name, icon = "atlas-" .. index,
            activate = function(list) log[#log + 1] = "activate " .. name assert(list and not list.shown) end,
            enter = function(row) log[#log + 1] = "enter " .. name assert(row.label.text == name) end,
            leave = function() log[#log + 1] = "leave " .. name end }
    end
    for key, value in pairs(extra or {}) do rows[1][key] = value end
    return rows
end
local function Open(count, extra)
    return DeckCentered:OpenList({ anchor = anchor, rows = Rows(count or 3, extra) })
end
local function Selected()
    local _, selected = M.Shown()
    return selected
end
local function Count(text)
    local count = 0
    for _, entry in ipairs(log) do
        if entry:find(text, 1, true) == 1 then count = count + 1 end
    end
    return count
end
local function Gone(step)
    M.Frame()
    assert(not M.List(), step .. ": still shown")
    assert(M.Bound() == 0, step .. ": bound")
    assert(#M.Glows() == 0, step .. ": glows")
    assert(Count("activate") == 0, step .. ": activated")
end

-- The look: the menu's background and sizes, name left, icon right, the
-- highlight, the pointer and the two hints.
Fresh()
assert(Open())
local list, rows = M.List()
assert(list.strata == "FULLSCREEN_DIALOG" and list.parent == UIParent)
assert(list.background.atlas == "common-dropdown-bg", "the client's menu style draws the background")
-- "Row1" is 28 wide, with 16 for the icon and the 15 it reaches further.
assert(rows[1].width == 28 + 16 + 15 + 20 and rows[1].height == 20)
assert(list.width == rows[1].width + 16 and list.height == 3 * 20 + 8 + 15)
for index, row in ipairs(rows) do
    assert(row.point[4] == 8 and row.point[5] == -8 - (index - 1) * 20, "row place")
    assert(row.label.point[1] == "LEFT" and row.label.text == "Row" .. index and row.label.height == 20)
    assert(row.icon.point[1] == "RIGHT" and row.icon.width == 16 and row.icon.atlas == "atlas-" .. index)
    assert(row.highlight.texture == "Interface\\QuestFrame\\UI-QuestTitleHighlight" and row.highlight.blend == "ADD")
end
assert(list.pointer.strata == "TOOLTIP" and list.pointer.point[1] == "RIGHT" and list.pointer.point[2] == rows[1]
    and list.pointer.point[3] == "LEFT", "the pointer is left of the selected row")
local cursor = list.pointer.children[1]
assert(cursor.atlas == "gamepad-largecursor-white" and cursor.width == 40 and cursor.height == 32)
local footer = list.footer
assert(footer.point[1] == "TOPLEFT" and footer.point[3] == "BOTTOMLEFT" and footer.height == 44)
assert(footer.children[1].atlas:find("gamepad%-footer%-slot") and footer.children[2].atlas:find("gamepad%-footer%-slot"))
local select, close = footer.prompts[1], footer.prompts[2]
assert(select.label.text == "Select" and select.icon.atlas == "xbox-PAD1")
assert(close.label.text == "Close" and close.icon.atlas == "xbox-PAD2")
-- 10 + (24 + 4 + label) + 15 + (24 + 4 + label) + 10.
assert(footer.width == 10 + 28 + 42 + 15 + 28 + 35 + 10)
assert(list.point[1] == "TOPRIGHT" and list.point[2] == anchor and list.point[3] == "BOTTOMLEFT",
    "where the game opens the drawer")
assert(list.clamped and footer.clamped)
assert(list.clampInsets[1] == -32 and list.clampInsets[4] == -44, "pointer and hints stay on screen")
assert(M.sounds[1] == "open" and Selected() == "Row1" and log[1] == "enter Row1")

-- It glows as a game menu does, in the colour and opacity of the game's
-- Gamepad settings.
local glows = M.Glows()
assert(#glows == 1 and glows[1].parent.point[2] == list, "not marked")
local glow = glows[1]
assert(glow.GlowTexture.atlas == "gamepad-menuproxy-focus-prototype")
assert(glow.GlowTexture.color[1] == 1 and glow.GlowTexture.color[3] == 0.4 and glow.alpha == 0.8)
assert(glow.level == 599 and glow.strata == list.strata, "behind the list")
M.SetCVar("GamepadFocusStateColor", "3")
M.SetCVar("GamepadFocusStateOpacity", "0.5")
assert(glow.GlowTexture.color[1] == 0.3 and glow.alpha == 0.5, "followed at once")

-- D-pad moves, wraps at both ends and never reaches the game.
M.Tap("PADDDOWN")
assert(Selected() == "Row2" and log[2] == "leave Row1" and log[3] == "enter Row2")
M.Tap("PADDDOWN")
M.Tap("PADDDOWN")
assert(Selected() == "Row1", "past the last row")
M.Tap("PADDUP")
assert(Selected() == "Row3", "past the first row")
assert(list.pointer.point[2] == rows[3])
assert(#M.game == 0 and #M.fell == 0)

-- A closes at the press; the keys stay bound until the release, and only then
-- the row runs, without any binding left.
log = {}
M.Press("PAD1")
M.Frame()
M.Frame()
assert(not M.List() and M.Bound() == 4 and Count("activate") == 0, "still held")
assert(#M.Glows() == 0, "no glow after the pick")
assert(log[1] == "leave Row3")
assert(M.sounds[#M.sounds - 1] == "pick" and M.sounds[#M.sounds] == "close")
M.Release("PAD1")
assert(Count("activate") == 0)
M.Frame()
assert(M.Bound() == 0 and log[#log] == "activate Row3" and Count("activate") == 1)
assert(#M.game == 0 and #M.fell == 0, "nothing fell through")
for _, key in ipairs({ "PADDUP", "PADDDOWN", "PAD1", "PAD2" }) do M.Tap(key) end
assert(#M.game == 4, "the game has its buttons back")

-- B closes the same way and opens nothing.
Fresh()
assert(Open())
M.Press("PAD2")
M.Frame()
assert(not M.List() and M.Bound() == 4 and #M.Glows() == 0)
M.Release("PAD2")
M.Frame()
M.Frame()
assert(M.Bound() == 0 and Count("activate") == 0 and #M.game == 0 and #M.fell == 0)

-- Every key that is bound and held is waited for, not only the pressed one.
Fresh()
assert(Open())
M.Press("PADDDOWN")
M.Press("PAD1")
M.Release("PAD1")
M.Frame()
M.Frame()
assert(M.Bound() == 4 and Count("activate") == 0)
M.Release("PADDDOWN")
M.Frame()
assert(M.Bound() == 0 and log[#log] == "activate Row2" and #M.fell == 0)

-- A key held while opening stays with the game until it is let go.
Fresh()
M.Press("PAD1")
M.game = {}
assert(Open())
assert(M.Bound() == 3)
M.Frame()
assert(M.Bound() == 3)
M.Release("PAD1")
M.Frame()
assert(M.Bound() == 4 and M.List() and #M.fell == 0)

-- Another override on a key: the list does not open, and one that appears
-- later closes it.
Fresh()
M.foreign.PAD2 = "OTHER"
assert(Open() == false)
assert(not M.List() and M.Bound() == 0 and #M.sounds == 0 and #log == 0)
M.foreign.PAD2 = nil
assert(Open())
M.foreign.PADDUP = "OTHER"
Gone("taken over")

-- A mouse click picks its row; hovering selects it.
Fresh()
assert(Open())
list, rows = M.List()
rows[2].scripts.OnEnter(rows[2])
assert(Selected() == "Row2")
rows[3].scripts.OnClick(rows[3], "LeftButton")
assert(not M.List() and Count("activate") == 0)
M.Frame()
assert(M.Bound() == 0 and log[#log] == "activate Row3")

-- More rows than fit: the rows scroll with the selection, and every one is
-- reached.
Fresh()
UIParent:SetSize(1280, 200)
assert(Open(10))
list, rows = M.List()
assert(#rows == 6 and list.height == 6 * 20 + 23)
local function Visible()
    local texts, selected = M.Shown()
    return texts[1] .. "-" .. texts[#texts] .. " " .. selected
end
for _ = 1, 5 do M.Tap("PADDDOWN") end
assert(Visible() == "Row1-Row6 Row6")
M.Tap("PADDDOWN")
assert(Visible() == "Row2-Row7 Row7")
for _ = 1, 3 do M.Tap("PADDDOWN") end
assert(Visible() == "Row5-Row10 Row10")
M.Tap("PADDDOWN")
assert(Visible() == "Row1-Row6 Row1")
M.Tap("PADDUP")
assert(Visible() == "Row5-Row10 Row10")
for _ = 1, 6 do M.Tap("PADDUP") end
assert(Visible() == "Row4-Row9 Row4")
list.scripts.OnMouseWheel(list, -1)
assert(Selected() == "Row5")
for _ = 1, 20 do list.scripts.OnMouseWheel(list, 1) end
assert(Visible() == "Row1-Row6 Row1", "the wheel stops at the ends")
M.Tap("PAD2")
assert(Open(2))
local _, two = M.List()
assert(#two == 2 and Selected() == "Row1", "a shorter list afterwards")

-- At the Steam Deck's size (768 units high) the longest list leaves room for the
-- hints below it.
Fresh()
assert(Open(100))
list, rows = M.List()
assert(#rows == 35 and list.height + list.footer.height <= 768)

-- A row without an icon, and a controller with other button art.
Fresh()
M.iconSet = "playstation"
assert(DeckCentered:OpenList({ anchor = anchor, rows = { { text = "Bare", activate = function() end } } }))
list, rows = M.List()
assert(not rows[1].icon.shown and rows[1].width == 50 + 20, "the menu's smallest row")
assert(list.footer.prompts[1].icon.atlas == "playstation-PAD1")

-- What an addon raises leaves the list closed and the keys free.
Fresh()
assert(Open(2, { activate = function() error("broken addon") end }))
M.Tap("PAD1")
assert(not M.List() and M.Bound() == 0 and #errors == 1 and errors[1]:find("broken addon"))
Fresh()
assert(Open(2, { enter = function() error("broken enter") end, leave = function() error("broken leave") end }))
assert(M.List() and #errors == 1)
M.Tap("PADDDOWN")
assert(Selected() == "Row2" and #errors == 2)

-- The list gives way: it closes, opens nothing and leaves no binding, and it
-- does not open while the reason lasts.
local cases = {
    { "combat", function() M.Combat(true) end, function() M.Combat(false) end },
    { "radial", function() M.radial:Show() M.Trigger("Gamepad.ShowMainMenu") end, function() M.radial:Hide() end },
    { "native focus", function() M.focused = true M.Trigger("Gamepad.RefreshFrameFocus") end,
        function() M.focused = false end },
    { "native focus without an event", function() M.focused = true end, function() M.focused = false end },
    { "game menu", function() M.menuOpen = true M.Trigger("MenuProxy.OnShow") end,
        function() M.menuOpen = false end },
    { "blocking window", function() StaticPopup1:Show() end, function() StaticPopup1:Hide() end },
    { "controller interface off", function() M.gamepad = false end, function() M.gamepad = true end },
    { "controller disabled", function() M.pad = false end, function() M.pad = true end },
    { "disconnect", function() M.devices = {} M.Fire("GAME_PAD_DISCONNECTED") end, function() M.devices = { 1 } end },
    { "interface hidden", function() UIParent:Hide() end, function() UIParent:Show() end },
    { "wheel", function() ns.WheelIsOpen = function() return true end ns.ClaimInput("wheel") end,
        function() ns.WheelIsOpen = function() return false end end },
    { "combat-safe wheel",
        function() ns.SecureWheelShown = function() return true end ns.ClaimInput("securewheel") end,
        function() ns.SecureWheelShown = nil end },
}
Fresh()
for _, case in ipairs(cases) do
    local name, block, unblock = case[1], case[2], case[3]
    log = {}
    assert(Open() and #M.Glows() == 1, name)
    block()
    Gone(name)
    assert(Open() == false, name .. ": opened")
    assert(M.Bound() == 0 and not M.List(), name)
    unblock()
    assert(#M.Glows() == 0, name .. ": left behind")
    assert(Open() and #M.Glows() == 1, name .. ": again")
    M.Tap("PAD2")
    assert(M.Bound() == 0 and #M.fell == 0, name)
end
assert(#M.errors == 0)

-- Closed by another reason while a key is still held: at once, and the chosen
-- row is dropped.
for _, case in ipairs({ cases[1], cases[2], cases[6] }) do
    Fresh()
    assert(Open())
    M.Press("PAD1")
    case[2]()
    M.Frame()
    M.Release("PAD1")
    case[3]()
    M.Frame()
    M.Frame()
    assert(M.Bound() == 0 and Count("activate") == 0, case[1] .. " after A")
end

-- A press that arrives after another UI took over, before the next frame.
Fresh()
assert(Open())
M.focused = true
M.Press("PAD1")
M.Release("PAD1")
Gone("late press")

-- A missing part of the client: reported, and nothing half drawn.
Fresh()
M.missing["gamepad-footer-slot-bg"] = true
local usable, reason = DeckCentered:CanUseList()
assert(usable == false and reason:find("gamepad-footer-slot-bg", 1, true))
assert(Open() == false and not M.List() and M.Bound() == 0)
M.missing = {}
assert(DeckCentered:CanUseList() and Open())
Fresh()
MenuVariants.GetDefaultMenuMixin = function() return { Generate = function(self) self:Unknown() end } end
local opened, why = Open()
assert(opened == false and why and not M.List() and M.Bound() == 0)

-- The game's words for the hints, and the list's own where it has none: a
-- missing word does not keep the list from opening.
local function Words()
    local footer = M.List().footer
    return footer.prompts[1].label.text .. ", " .. footer.prompts[2].label.text
end
for _, case in ipairs({
    { "enUS", "Choisir", "Fermer", "Choisir, Fermer" },
    { "enUS", nil, nil, "Select, Close" },
    { "deDE", nil, nil, "Auswählen, Schließen" },
    { "deDE", "Choisir", nil, "Choisir, Schließen" },
}) do
    M = World({ locale = case[1] })
    anchor = M.CreateFrame("Button", UIParent)
    ACTION_LABEL_SELECT, FRAME_ACTION_CLOSE = case[2], case[3]
    assert(DeckCentered:CanUseList() and Open(), "refused without a word")
    assert(Words() == case[4], Words())
    assert(#M.errors == 0, M.errors[1])
end

-- Without the game's glow template or its art the list works without a glow.
for _, lack in ipairs({
    function() M.noGlowTemplate = true end,
    function() M.missing["gamepad-menuproxy-focus-prototype"] = true end,
}) do
    Fresh()
    lack()
    assert(Open() and M.List() and #M.Glows() == 0)
    M.Tap("PAD2")
    assert(M.Bound() == 0 and #M.errors == 0)
end

-- A row with a blank name is listed, as the drawer menu lists it, and does not
-- keep the others from opening.
Fresh()
assert(DeckCentered:OpenList({ anchor = anchor, rows = { { text = "", activate = function() end }, Rows(1)[1] } }))
assert(#M.Shown() == 2)

-- An icon drawn after an atlas in the same row gets the whole texture again.
Fresh()
UIParent:SetSize(1280, 87)
assert(DeckCentered:OpenList({ anchor = anchor, rows = { { text = "Atlas", icon = "atlas-1", activate = function() end },
    { text = "File", icon = 134400, activate = function() end } } }))
list, rows = M.List()
assert(#rows == 1 and rows[1].icon.atlas == "atlas-1")
M.Tap("PADDDOWN")
assert(rows[1].icon.texture == 134400 and rows[1].icon.coords[2] == 1 and not rows[1].icon.atlas)

-- Rows are checked.
Fresh()
for _, spec in ipairs({ false, {}, { anchor = anchor }, { anchor = anchor, rows = {} },
    { rows = Rows(1) }, { anchor = anchor, rows = { { text = 1, activate = function() end } } },
    { anchor = anchor, rows = { { text = "No action" } } } }) do
    assert(DeckCentered:OpenList(spec) == false)
end
assert(not M.List() and M.Bound() == 0)

io.write("controller list: ok\n")
