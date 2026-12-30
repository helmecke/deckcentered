-- DeckCentered_Minimap with DeckCentered through one session of the addon
-- drawer: after every step each addon is on the minimap or in the drawer,
-- unless its player switched it off. Simulation only: see
-- tests/lib/minimap_drawer_mock.lua and tests/lib/settings_mock.lua.
local World = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()
local panel = assert(loadfile("tests/lib/settings_mock.lua"))()
SlashCmdList = {}

local own, mine, world
local M = World({
    addons = { { name = "ForeverDungeonJournal", title = "DungeonJournal", compartment = true } },
    icons = { { name = "Questie", compartment = true }, { name = "ForeverDungeonJournal" },
        { name = "NaowhForever" }, { name = "Off", hide = true } },
    loading = true,
    setup = function(W)
        world = W
        -- A self-built button with a drawer entry's name, and one without.
        own = W.Button("LibDBIcon10_DungeonJournal")
        mine = W.Button("RecountMinimapButton")
    end,
    core = function(ns)
        local timer = C_Timer
        panel.Install()
        C_Timer = timer
        ns.PublishQuickWheel = function() end
        for _, file in ipairs({ "Locales", "ScreenPlacement", "SettingsRegistry", "SettingsPages", "DeckCentered" }) do
            assert(loadfile("DeckCentered/" .. file .. ".lua"))("DeckCentered", ns)
        end
        world.Fire("ADDON_LOADED", "DeckCentered")
    end,
})
InCombatLockdown = function() return M.combat end

-- Where each addon can be reached: its own icon or button, or a drawer entry.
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
    assert(mine:IsShown(), step .. ": the button without an entry")
    if hidden ~= nil then assert(own:IsShown() == not hidden, step .. ": self-built") end
end

M.lib.Login()
Check("before the world", false)
M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
Check("login", true)

local function Pick()
    M.OpenRadial()
    local opened = M.opened
    M.Stick(8)
    M.Stick(0)
    M.Settle()
    return M.opened - opened
end
assert(Pick() == 1)
Check("radial pick", true)
assert(M.Select("Questie").second == "RightButton")
assert(M.Select("NaowhForever").second == "RightButton")
assert(M.Select("DungeonJournal").second.buttonName == "RightButton")
assert(M.Mouse("Questie", "LeftButton").second == "LeftButton")
M.Settle()
Check("picks in the drawer", true)

M.Combat(true)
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
assert(Pick() == 1)

access:Click()
M.OpenRadial()
assert(not M.Entry())
M.radial:Hide()
M.drawer:OpenMenu()
assert(M.Select("Questie").second == "LeftButton")
Check("access off", true)

icons:Click()
M.Settle()
Check("both off", false)
assert(#M.drawer.registeredAddons == 2, "the TOC entry and Questie's own")
access:Click()
M.Settle()
Check("access on, icons off", false)
assert(Pick() == 1)
assert(M.Select("Questie").second == "RightButton")
icons:Click()
M.Settle()
Check("both on again", true)

io.write("minimap drawer session: ok\n")
