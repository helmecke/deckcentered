-- DeckCentered_Minimap with DeckCentered through one session of the addon
-- list: after every step each addon is on the minimap or in the list, unless
-- its player switched it off. Simulation only: see
-- tests/lib/minimap_drawer_mock.lua and tests/lib/settings_mock.lua.
local World = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()
local panel = assert(loadfile("tests/lib/settings_mock.lua"))()
SlashCmdList = {}

local own, mine, recount, world
local M = World({
    addons = { { name = "ForeverDungeonJournal", title = "DungeonJournal", compartment = true } },
    icons = { { name = "Questie", compartment = true }, { name = "ForeverDungeonJournal" },
        { name = "NaowhForever" }, { name = "Off", hide = true } },
    loading = true,
    setup = function(W)
        world = W
        -- Self-built buttons: with a drawer entry's name from the TOC, with one
        -- that the addon registers itself, and without any.
        own = W.Button("LibDBIcon10_DungeonJournal")
        recount = W.Button("RecountMinimapButton")
        mine = W.Button("BagginsMinimapButton")
    end,
    core = function(ns)
        local timer = C_Timer
        panel.Install()
        C_Timer = timer
        -- The panel is closed whenever the list is used.
        SettingsPanel.IsVisible = function() return false end
        SettingsPanel.HookScript = function() end
        ns.PublishQuickWheel = function() end
        for _, file in ipairs({ "Locales", "ScreenPlacement", "SettingsRegistry", "InputState", "BindingOwner",
            "Wheel", "List", "SettingsPages", "DeckCentered" }) do
            assert(loadfile("DeckCentered/" .. file .. ".lua"))("DeckCentered", ns)
        end
        world.Fire("ADDON_LOADED", "DeckCentered")
    end,
})
InCombatLockdown = function() return M.combat end

local recountEntry = { text = "Recount", func = function() end }
M.drawer:RegisterAddon(recountEntry)

-- Where each addon can be reached: its own icon or button, or a drawer entry,
-- which is a row of the list.
local ADDONS = {
    Questie = { "Questie" },
    ForeverDungeonJournal = { "ForeverDungeonJournal", "DungeonJournal" },
    NaowhForever = { "NaowhForever" },
}
local function Check(step, hidden)
    assert(#M.errors == 0, step .. ": " .. tostring(M.errors[1]))
    for name, texts in pairs(ADDONS) do
        local icon = M.lib.objects[name]:IsShown()
        local listed = 0
        for _, text in ipairs(texts) do listed = listed + M.Listed(text) end
        assert(listed <= 1, step .. ": listed twice " .. name)
        assert(icon or listed == 1, step .. ": unreachable " .. name)
        if hidden ~= nil then assert(icon == not hidden, step .. ": icon " .. name) end
    end
    assert(M.Listed("Off") == 0 and not M.lib.objects.Off:IsShown(), step .. ": switched off")
    assert(recount:IsShown() or M.Listed("Recount") == 1, step .. ": unreachable Recount")
    assert(mine:IsShown(), step .. ": the button without an entry")
    if hidden ~= nil then
        assert(own:IsShown() == not hidden, step .. ": self-built")
        assert(recount:IsShown() == not (hidden and M.Listed("Recount") == 1), step .. ": registered")
    end
    assert(M.opened == 0, step .. ": the game's drawer stays closed")
    assert(#M.fell == 0, step .. ": a release reached the game")
end

M.lib.Login()
Check("before the world", false)
M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
Check("login", true)

-- How often a radial pick opened the list.
local function Pick()
    M.OpenRadial()
    local lists = M.Lists()
    M.Stick(8)
    M.Stick(0)
    M.Settle()
    return M.Lists() - lists
end
assert(Pick() == 1)
-- The list holds what the drawer holds, in order.
local texts, selected = M.Shown()
assert(table.concat(texts, ",") == "DungeonJournal,NaowhForever,Questie,Recount" and selected == "DungeonJournal")
Check("radial pick", true)

-- Moving stays in the list.
M.Tap("PADDDOWN")
assert(select(2, M.Shown()) == "NaowhForever")
M.Tap("PADDUP")
assert(select(2, M.Shown()) == "DungeonJournal" and #M.game == 0)
Check("moving", true)

-- Opening an addon: a left click on its icon, and the game has its keys back.
local got = M.Choose("Questie")
assert(got.first == M.lib.objects.Questie and got.second == "LeftButton")
assert(M.Bound() == 0)
M.Tap("PAD1")
assert(M.game[#M.game] == "PAD1")
Check("opened an addon", true)

assert(Pick() == 1)
assert(M.Choose("NaowhForever").first == M.lib.objects.NaowhForever)
assert(Pick() == 1)
assert(M.Choose("DungeonJournal").first == M.lib.objects.ForeverDungeonJournal)

-- B closes and nothing opens.
assert(Pick() == 1)
local clicks = #M.clicks
M.Tap("PAD2")
assert(not M.List() and M.Bound() == 0 and #M.clicks == clicks)
Check("B", true)

-- Combat closes the list, and a pick in combat does nothing.
assert(Pick() == 1)
M.Combat(true)
M.Frame()
assert(not M.List() and M.Bound() == 0)
assert(Pick() == 0 and M.radial:IsShown())
Check("combat", true)
M.radial:Hide()

local page = panel.Display(panel.Page("DeckCentered: Minimap"))
local access = page["Use the addon drawer with the controller"]
local icons = page["Move addon icons from the minimap to the drawer"]
icons:Click()
M.Settle()
Check("icons off in combat", false)
icons:Click()
M.Settle()
Check("icons on in combat", true)
M.Combat(false)
M.Settle()
Check("combat over", true)

-- An entry that leaves the drawer brings its button back.
for index, data in ipairs(M.drawer.registeredAddons) do
    if data == recountEntry then
        table.remove(M.drawer.registeredAddons, index)
        M.drawer:UpdateDisplay()
        break
    end
end
M.Settle()
assert(recount:IsShown())
Check("entry removed", true)
M.drawer:RegisterAddon(recountEntry)
M.Settle()
assert(not recount:IsShown())
Check("entry back", true)

access:Click()
M.OpenRadial()
assert(not M.Entry())
M.radial:Hide()
Check("access off", true)

icons:Click()
M.Settle()
Check("both off", false)
assert(#M.drawer.registeredAddons == 3, "the TOC entry, Questie's own and Recount's")
access:Click()
M.Settle()
Check("access on, icons off", false)
assert(Pick() == 1)
assert(M.Choose("Questie").first == M.lib.objects.Questie)
icons:Click()
M.Settle()
assert(Pick() == 1)
M.Tap("PAD2")
Check("both on again", true)

io.write("minimap drawer session: ok\n")
