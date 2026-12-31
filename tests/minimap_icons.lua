-- DeckCentered_Minimap: which addon icons leave the minimap for the drawer, the
-- entries added for them and how everything comes back. Simulation only: see
-- tests/lib/minimap_drawer_mock.lua.
local World = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()

local function Switch(M, on)
    DeckMinimapDB.hideIcons = on
    M.ns.RefreshIcons()
    M.Settle()
end
-- Every entry's text once.
local function Once(M)
    local seen = {}
    for _, data in ipairs(M.drawer.registeredAddons) do
        assert(not seen[data.text], "listed twice: " .. data.text)
        seen[data.text] = true
    end
end
local function Count(M) return #M.drawer.registeredAddons end

-- Matching ------------------------------------------------------------------

local buttons = {}
local M = World({
    addons = {
        -- Matched by folder name, as Forever Dungeon Journal.
        { name = "ForeverDungeonJournal", title = "DungeonJournal", compartment = true },
        -- Matched by its title with color codes, spaces and case.
        { name = "Naowh_Forever", title = "|cff0091edNaowh|r Forever", compartment = true },
        { name = "Green", title = "|cnGREEN_FONT_COLOR:Green|r", compartment = true },
        -- A TOC field but no entry in the drawer.
        { name = "Unlisted", title = "Unlisted" },
        { name = "Recount", title = "Recount Classic", compartment = true },
    },
    icons = {
        { name = "Questie", compartment = true },
        { name = "ForeverDungeonJournal" },
        { name = "NaowhForever" },
        { name = "Green" },
    },
    setup = function(W)
        for _, name in ipairs({ "LibDBIcon10_DungeonJournal", "NaowhForeverMinimapButton",
            "LibDBIcon10_Unlisted", "Recount", "LibDBIcon10_Recoun", "RecountClassicExtraMinimapButton",
            "MiniMapTracking", "ExpansionLandingPageMinimapButton" }) do
            buttons[name] = W.Button(name)
        end
        buttons.frame = W.CreateFrame("Frame", Minimap)
        buttons.frame.name = "RecountMinimapButton"
    end,
})
assert(Count(M) == 5, "four TOC entries and Questie, none added")
Once(M)
for _, name in ipairs({ "Questie", "ForeverDungeonJournal", "NaowhForever", "Green" }) do
    assert(not M.lib.objects[name]:IsShown(), name)
end
assert(M.Listed("ForeverDungeonJournal") == 0 and M.Listed("NaowhForever") == 0 and M.Listed("Green") == 0)
-- Self-built buttons: with an entry hidden, everything else stays.
assert(not buttons.LibDBIcon10_DungeonJournal:IsShown() and not buttons.NaowhForeverMinimapButton:IsShown())
for _, name in ipairs({ "LibDBIcon10_Unlisted", "Recount", "LibDBIcon10_Recoun",
    "RecountClassicExtraMinimapButton", "MiniMapTracking", "ExpansionLandingPageMinimapButton", "frame" }) do
    assert(buttons[name]:IsShown(), name)
end
assert(M.drawer:IsShown())

-- Adding entries ------------------------------------------------------------

M = World({ icons = { { name = "Lonely" }, { name = "Off", hide = true } } })
local lonely, lonelyDB = M.lib.objects.Lonely, M.lib.objects.Lonely.db
local count, entry = M.Listed("Lonely")
assert(count == 1 and entry.icon == "icon-Lonely" and entry.registerForAnyClick and M.drawer:IsShown())
assert(not lonely:IsShown())
-- Its clicks are the icon's clicks.
M.drawer:OpenMenu()
for _, buttonName in ipairs({ "LeftButton", "RightButton" }) do
    assert(M.Mouse("Lonely", buttonName).second == buttonName)
end
M.menuOpen = false
assert(M.ns.OpenAddonList())
assert(M.Choose("Lonely").second == "LeftButton")
-- Switched off in its addon: neither on the minimap nor added.
assert(M.Listed("Off") == 0 and not M.lib.objects.Off:IsShown())
assert(Count(M) == 1)
-- The addon switches its icon off later, then on again.
lonelyDB.hide = true
M.lib:Hide("Lonely")
M.Settle()
assert(Count(M) == 0 and not lonely:IsShown() and not M.drawer:IsShown())
lonelyDB.hide = false
M.lib:Show("Lonely")
M.Settle()
assert(M.Listed("Lonely") == 1 and not lonely:IsShown())
-- Switched off without a saved setting, as a module of Naowh Forever is.
M.lib:Hide("Lonely")
M.Settle()
assert(Count(M) == 0)
M.lib:Show("Lonely")
M.Settle()
assert(M.Listed("Lonely") == 1)
-- The library's own entry replaces ours, and ours returns without it.
M.lib:AddButtonToCompartment("Lonely")
M.Settle()
assert(M.Listed("Lonely") == 1 and select(2, M.Listed("Lonely")) == lonely.compartmentData)
M.lib:RemoveButtonFromCompartment("Lonely")
M.Settle()
assert(M.Listed("Lonely") == 1 and not lonely:IsShown(), "still reachable")
-- An entry the addon registers itself replaces ours too.
M.drawer:RegisterAddon({ text = "Lonely", func = function() end })
M.Settle()
assert(M.Listed("Lonely") == 1 and not lonely:IsShown())
Once(M)

-- No other addon's settings change.
M = World({ icons = { { name = "Lonely" }, { name = "Kept", compartment = true } } })
local function Settings()
    local parts = {}
    for _, name in ipairs({ "Lonely", "Kept" }) do
        local db = M.lib.objects[name].db
        local keys = {}
        for key, value in pairs(db) do keys[#keys + 1] = key .. "=" .. tostring(value) end
        table.sort(keys)
        parts[#parts + 1] = name .. " " .. table.concat(keys, ",")
    end
    return table.concat(parts, "; ")
end
local before = Settings()
Switch(M, false)
Switch(M, true)
assert(Settings() == before, Settings())
assert(M.lib.objects.Lonely.db.showInCompartment == nil)

-- Hiding and keeping hidden -------------------------------------------------

M = World({ addons = { { name = "Late", title = "Late", compartment = true },
    { name = "Demand", title = "Demand", compartment = true, loaded = false } } })
-- Created after login, with and without a drawer entry of its own.
local later = M.Icon("Later", { compartment = true })
local added = M.Icon("Added")
M.Settle()
assert(not later:IsShown() and not added:IsShown() and M.Listed("Added") == 1 and M.Listed("Later") == 1)
-- Shown again by their addon, in any way.
M.lib:Show("Later")
added:SetShown(true)
M.lib:Refresh("Added")
assert(not later:IsShown() and not added:IsShown())
-- The minimap comes back.
M.holder:Hide()
later:Show()
M.holder:Show()
assert(not later:IsShown())
-- A new icon is handled by the next frame, without waiting for the ticker.
M.Settle()
local prompt = M.Icon("Prompt")
M.Frame()
assert(not prompt:IsShown() and M.Listed("Prompt") == 1)
M.Settle()
-- A self-built button of an addon loaded on demand.
local demand = M.Button("DemandMinimapButton")
M.Fire("ADDON_LOADED", "Demand")
M.Frame()
assert(not demand:IsShown())
-- One made later without any event.
local late = M.Button("LibDBIcon10_Late")
M.Settle()
assert(not late:IsShown())
late:Show()
assert(not late:IsShown())

-- Restoring -----------------------------------------------------------------

local self_built = {}
M = World({
    addons = { { name = "Shown", compartment = true }, { name = "Hidden", compartment = true },
        { name = "Meanwhile", compartment = true }, { name = "Protected", compartment = true } },
    icons = { { name = "Lonely" }, { name = "Kept", compartment = true }, { name = "Off", hide = true },
        { name = "Turned", compartment = true }, { name = "Code", compartment = true } },
    setup = function(W)
        for _, name in ipairs({ "Shown", "Hidden", "Meanwhile", "Protected" }) do
            self_built[name] = W.Button(name .. "MinimapButton")
        end
        self_built.Hidden:Hide()
        self_built.Protected.protected = true
    end,
})
for _, button in pairs(self_built) do assert(not button:IsShown()) end
-- Meanwhile: one addon switches its icon off, one hides it, one button is shown.
M.lib.objects.Turned.db.hide = true
M.lib:Refresh("Turned")
M.lib:Hide("Code")
self_built.Hidden:Show()
self_built.Hidden:Hide()
self_built.Meanwhile:Hide()
M.Settle()
Switch(M, false)
assert(M.lib.objects.Lonely:IsShown() and M.lib.objects.Kept:IsShown())
assert(not M.lib.objects.Off:IsShown() and not M.lib.objects.Turned:IsShown() and not M.lib.objects.Code:IsShown())
assert(self_built.Shown:IsShown() and self_built.Protected:IsShown())
assert(not self_built.Hidden:IsShown() and not self_built.Meanwhile:IsShown())
assert(M.Listed("Lonely") == 0 and Count(M) == 7, "only what is there without this module")
Switch(M, true)
assert(not M.lib.objects.Kept:IsShown() and M.Listed("Lonely") == 1 and not self_built.Shown:IsShown())
-- A button that was hidden before and whose addon never showed it stays so.
local quiet
M = World({ addons = { { name = "Quiet", compartment = true } }, setup = function(W)
    quiet = W.Button("QuietMinimapButton")
    quiet:Hide()
end })
Switch(M, false)
assert(not quiet:IsShown())
Switch(M, true)
quiet:Show()
Switch(M, false)
assert(quiet:IsShown(), "its addon tried to show it meanwhile")

-- A protected button changes only after combat, in both directions.
M = World({ addons = { { name = "Protected", compartment = true } }, setup = function(W)
    self_built.Protected = W.Button("ProtectedMinimapButton")
    self_built.Protected.protected = true
end })
M.Combat(true)
Switch(M, false)
assert(not self_built.Protected:IsShown())
M.Combat(false)
M.Settle()
assert(self_built.Protected:IsShown())
M.Combat(true)
Switch(M, true)
assert(self_built.Protected:IsShown())
M.Combat(false)
M.Settle()
assert(not self_built.Protected:IsShown())

-- Switched off from the start: nothing changes until it is switched on.
M = World({ saved = { hideIcons = false }, icons = { { name = "Lonely" } } })
assert(M.lib.objects.Lonely:IsShown() and Count(M) == 0)
Switch(M, true)
assert(not M.lib.objects.Lonely:IsShown() and Count(M) == 1)

-- SetShown tells what the addon wants as well as Show and Hide do.
M = World({ icons = { { name = "Lonely" }, { name = "Kept", compartment = true } } })
M.lib.objects.Kept:SetShown(false)
Switch(M, false)
assert(not M.lib.objects.Kept:IsShown() and M.lib.objects.Lonely:IsShown())

-- Switched off by the saved setting alone, the icon is not added.
M = World({ icons = { { name = "Lonely" } } })
M.lib.objects.Lonely.db.hide = true
M.ns.RefreshIcons()
assert(Count(M) == 0)

-- An entry taken out of the drawer by someone else is no way to the addon.
M = World({ icons = { { name = "Kept", compartment = true } } })
table.remove(M.drawer.registeredAddons)
M.drawer:UpdateDisplay()
M.Settle()
assert(M.Listed("Kept") == 1 and not M.lib.objects.Kept:IsShown())

-- A skin keeps the drawer button shown but parks it under a hidden frame.
local parked
M = World({ addons = { { name = "Notes", compartment = true } }, icons = { { name = "Lonely" } },
    setup = function(W) parked = W.Button("NotesMinimapButton") end })
assert(not M.lib.objects.Lonely:IsShown() and not parked:IsShown())
local nowhere = M.CreateFrame("Frame", UIParent)
nowhere:Hide()
M.drawer:SetParent(nowhere)
M.Frame()
assert(M.drawer:IsShown() and not M.drawer:IsVisible())
assert(M.lib.objects.Lonely:IsShown() and parked:IsShown(), "the icons come back")
M.OpenRadial()
assert(not M.Entry())
M.radial:Hide()
M.drawer:SetParent(M.holder)
M.Frame()
assert(not M.lib.objects.Lonely:IsShown() and not parked:IsShown())

-- Missing parts -------------------------------------------------------------

local function Both(W)
    self_built.Notes = W.Button("NotesMinimapButton")
end
local NOTES = { { name = "Notes", compartment = true } }
M = World({ addons = NOTES, setup = Both, without = { drawer = true }, icons = { { name = "Lonely" } } })
assert(M.lib.objects.Lonely:IsShown() and self_built.Notes:IsShown() and #M.errors == 0)
M.OpenRadial()
assert(not M.Entry())

-- The game has switched the drawer off.
M = World({ addons = NOTES, icons = { { name = "Lonely" } }, setup = function(W)
    Both(W)
    W.ruleOff = true
end })
assert(not M.drawer:IsShown() and M.lib.objects.Lonely:IsShown() and self_built.Notes:IsShown())
-- Switched off later, by the game or another addon: the icons come back.
M.ruleOff = false
M.drawer:UpdateDisplay()
M.Settle()
assert(not M.lib.objects.Lonely:IsShown() and not self_built.Notes:IsShown())
M.drawer:Hide()
M.Settle()
assert(M.lib.objects.Lonely:IsShown() and self_built.Notes:IsShown())

-- Without the library, TOC entries and self-built buttons are still handled.
M = World({ addons = NOTES, setup = Both, without = { library = true } })
assert(not self_built.Notes:IsShown() and #M.errors == 0)

-- Without Menu.ModifyMenu icons are handled as usual.
M = World({ addons = NOTES, without = { modifyMenu = true }, icons = { { name = "Lonely" } } })
assert(not M.lib.objects.Lonely:IsShown() and M.Listed("Lonely") == 1 and #M.errors == 0)

io.write("minimap icons: ok\n")
