-- DeckCentered_Minimap with DeckCentered's settings through one session: the
-- experience is always shown once, as the ring or as the game's bar. Simulation
-- only: see tests/lib/minimap_mock.lua and tests/lib/settings_mock.lua.
local M = assert(loadfile("tests/lib/minimap_mock.lua"))()
local panel = assert(loadfile("tests/lib/settings_mock.lua"))()
SlashCmdList = {}

M.Load({ loading = true, core = function(ns)
    panel.Install()
    InCombatLockdown = function() return M.combat end
    ns.PublishQuickWheel = function() end
    for _, file in ipairs({ "Locales", "ScreenPlacement", "SettingsRegistry", "SettingsPages", "DeckCentered" }) do
        assert(loadfile("DeckCentered/" .. file .. ".lua"))("DeckCentered", ns)
    end
    M.Fire("ADDON_LOADED", "DeckCentered")
end })

-- Below the maximum level and outside Edit Mode, one of the two and never both.
local function Check(step, ringExpected)
    local ring, bar = M.Ring().frame:IsVisible(), M.BarSeen(M.EXPERIENCE)
    if M.level < M.maxLevel and not M.xpDisabled and not M.editing then
        assert(ring ~= bar, step .. ": ring " .. tostring(ring) .. ", bar " .. tostring(bar))
        assert(ring == ringExpected, step .. ": ring " .. tostring(ring))
    end
    assert(#M.errors == 0, step .. ": " .. tostring(M.errors[1]))
end
local function Run()
    for _ = 1, 30 do M.Tick(0.05) end
    assert(not M.Updating())
end

Check("before the world", false)
M.Fire("PLAYER_ENTERING_WORLD", true, false)
Check("login", true)

M.xp, M.rested = 600, 100
M.Fire("UPDATE_EXHAUSTION")
M.Fire("PLAYER_XP_UPDATE", "player")
M.UpdateBars()
Check("gain", true)
Run()
assert(M.Ring().fill.value == 0.6 and math.abs(M.Ring().rested.value - 0.7) < 1e-9)

M.level, M.xp, M.max, M.rested = 11, 50, 2000, nil
M.Fire("PLAYER_LEVEL_UP", 11)
M.Fire("PLAYER_XP_UPDATE", "player")
M.UpdateBars()
assert(M.Ring().sweep.shown)
Check("level up", true)
Run()
assert(M.Ring().fill.value == 0.025 and M.Ring().rested.value == 0)

M.reputation = true
M.UpdateBars()
Check("reputation tracked", true)
assert(M.BarSeen(M.REPUTATION) and M.containers[1].BarFrameTexture.alpha == 1)

local page = panel.Display(panel.Page("DeckCentered: Minimap"))
local checkbox = page["Show experience ring around the minimap"]
assert(#page == 1 and checkbox.value == true)
checkbox:Click()
Check("switch off", false)
assert(M.BarSeen(M.REPUTATION) and DeckMinimapDB.enabled == false)
M.reputation = false
M.UpdateBars()
Check("reputation dropped, ring off", false)
assert(not M.BarSeen(M.REPUTATION))
M.Combat(true)
checkbox:Click()
Check("switch on in combat", true)
M.Combat(false)

M.EditMode(true)
assert(M.BarSeen(M.EXPERIENCE) and M.Ring().frame:IsVisible())
M.EditMode(false)
Check("Edit Mode closed", true)
M.holder:Hide()
Check("minimap hidden", false)
M.holder:Show()
Check("minimap back", true)

M.xpDisabled = true
M.Fire("DISABLE_XP_GAIN")
M.UpdateBars()
assert(not M.Ring().frame:IsVisible() and not M.BarSeen(M.EXPERIENCE), "nothing to show")
M.xpDisabled = false
M.Fire("ENABLE_XP_GAIN")
M.UpdateBars()
Check("experience gain on again", true)

M.level = 60
M.Fire("PLAYER_LEVEL_UP", 60)
M.Fire("UNIT_LEVEL", "player")
M.UpdateBars()
assert(not M.Ring().frame:IsVisible() and not M.BarSeen(M.EXPERIENCE) and not M.Updating(), "maximum level")
assert(#M.errors == 0)

io.write("minimap session: ok\n")
