-- DeckCentered_FiveSecondRule with DeckCentered's settings through one session.
-- Simulation only: see tests/lib/five_second_mock.lua and
-- tests/lib/settings_mock.lua.
local M = assert(loadfile("tests/lib/five_second_mock.lua"))()
local panel = assert(loadfile("tests/lib/settings_mock.lua"))()
SlashCmdList = {}

M.Load({ loading = true, core = function(ns)
    local newTimer = C_Timer.NewTimer
    panel.Install()
    C_Timer.NewTimer = newTimer
    ns.PublishQuickWheel = function() end
    for _, file in ipairs({ "Locales", "ScreenPlacement", "SettingsRegistry", "SettingsPages", "DeckCentered" }) do
        assert(loadfile("DeckCentered/" .. file .. ".lua"))("DeckCentered", ns)
    end
    M.Fire("ADDON_LOADED", "DeckCentered")
end })

local untouched = M.BarState()
-- The marker's place as a share of the mana bar, or none.
local function Check(step, expected)
    local marker = M.Marker()
    if expected then
        assert(marker and math.abs(marker - expected) < 1e-9, step .. ": " .. tostring(marker))
    else
        assert(not marker, step .. ": " .. tostring(marker))
    end
    assert(M.BarState() == untouched, step .. ": mana bar changed")
end

Check("before the world")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
Check("login")
M.Cast(M.Mana())
Check("first spell", 1)
M.Advance(2.5)
Check("halfway", 0.5)
M.Cast(M.Mana(M.Secret()))
Check("second spell", 1)
M.Advance(1)
M.Cast(M.Mana(0))
Check("free spell", 0.8)

-- Cat form: the shift costs mana, three seconds pass, and back.
M.Cast(M.Mana())
M.Power(M.ENERGY)
Check("cat form")
M.Advance(3)
M.Power(M.MANA)
Check("left cat form", 0.4)

local page = panel.Display(panel.Page("DeckCentered: Five Second Rule"))
local checkbox = page["Show the five second rule on the mana bar"]
assert(#page == 1 and checkbox.value == true)
checkbox:Click()
Check("switch off")
assert(DeckFiveSecondRuleDB.enabled == false)
M.Cast(M.Mana())
Check("spell with the switch off")
M.Advance(1)
checkbox:Click()
Check("switch on", 0.8)
M.Advance(4)
Check("five seconds")
M.Cast(M.Mana())
Check("the next spell", 1)
M.Advance(5)
Check("the end")

io.write("five second session: ok\n")
