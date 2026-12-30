local _, ns = ...
local windows = {}
-- The items as last read: consumables by slot, quest items, worn items by
-- place, and those whose data is still to come.
local consumables, quests, worn, waiting = {}, {}, {}, {}

-- The crossbar macro and the key binding click this secure button.
local LAUNCHER = "DeckCenteredQuickWheel"
-- The wheel's name before it was the Quick wheel. It stays a second launcher so
-- that the macros players made with it keep working.
local OLD_LAUNCHER = "DeckCenteredCustomWheelLauncher"
-- Besides the old one, a launcher for each content, named by its page key so
-- that a macro keeps its meaning when pages are added or switched off.
local OTHERS = {
    { OLD_LAUNCHER },
    { "DeckCenteredQuickWheelConsumables", "consumables" },
    { "DeckCenteredQuickWheelQuestItems", "quest" },
    { "DeckCenteredQuickWheelEquipment", "equipment" },
    { "DeckCenteredQuickWheelAddonWindows", "windows" },
}
-- The binding keeps the old name: renaming it would drop the player's key.
local BINDING = "DECKCENTERED_CUSTOM_WHEEL"

-- The item pages' switches: on unless switched off.
local function Switched(key)
    local saved = DeckCenteredDB and DeckCenteredDB.quickWheel
    return not (saved and saved[key] == false)
end

-- The wheel's contents follow the registry and the bags; in combat they wait
-- for its end.
local function Publish()
    local entries = {}
    for _, window in pairs(windows) do
        entries[#entries + 1] = window
    end
    table.sort(entries, function(a, b)
        local left, right = a.title:lower(), b.title:lower()
        if left ~= right then return left < right end
        return a.id < b.id
    end)
    local labels, groups = ns.labels, {}
    if Switched("consumables") then
        groups[#groups + 1] = { title = labels.wheelConsumables, key = "consumables", fixed = true,
            emptyText = labels.wheelNoConsumables, entries = consumables }
    end
    if Switched("quest") then
        groups[#groups + 1] = { title = labels.wheelQuestItems, key = "quest",
            emptyText = labels.wheelNoQuestItems, entries = quests }
    end
    -- The equipment and window pages exist only with something to show.
    if Switched("equipment") and next(worn) then
        groups[#groups + 1] = { title = labels.wheelEquipment, key = "equipment", fixed = true, entries = worn }
    end
    if #entries > 0 then
        groups[#groups + 1] = { title = labels.wheelAddonWindows, key = "windows", entries = entries }
    end
    -- A wheel needs a page, if only to say that there is nothing.
    if #groups == 0 then
        groups[1] = { title = labels.wheelQuick, emptyText = labels.wheelNothing, entries = {} }
    end
    -- The first of them opens the wheel from the middle of the page row: the
    -- others go after and before it in turn.
    groups[1].start = true
    local row = {}
    for index, group in ipairs(groups) do
        table.insert(row, index % 2 == 0 and #row + 1 or 1, group)
    end
    ns.SetQuickWheel({ version = 1, title = labels.wheelQuick, groups = row }, LAUNCHER, BINDING, OTHERS)
end

ns.PublishQuickWheel = Publish

function DeckCentered:RegisterWindow(spec)
    if type(spec) ~= "table" or spec.version ~= 1 then return false, "Unsupported version" end
    if type(spec.id) ~= "string" or not spec.id:match("^[%w_%-]+$")
        or not ns.WheelText(spec.title) or not ns.WheelIcon(spec.icon)
        or (spec.disabled ~= nil and type(spec.disabled) ~= "boolean")
        or type(spec.open) ~= "function" then return false, "Invalid window" end
    if windows[spec.id] then return false, "Duplicate window" end
    windows[spec.id] = { id = spec.id, title = spec.title, icon = spec.icon,
        activate = spec.open, disabled = spec.disabled }
    Publish()
    return true
end

-- Outside combat at once; in combat when the fight ends.
function DeckCentered:SetWindowDisabled(id, disabled)
    local window = windows[id]
    if not window then return false, "Unknown window" end
    if type(disabled) ~= "boolean" then return false, "Invalid disabled state" end
    window.disabled = disabled
    Publish()
    return true
end

BINDING_NAME_DECKCENTERED_CUSTOM_WHEEL = ns.labels.wheelBinding
Publish()

-- Events only mark the items as outdated. They are read once, on the next frame
-- outside combat with the Quick wheel closed: rewriting an open wheel would
-- close it. Not from the ring's OnHide, after which a picked callback is still
-- looked up.
local refresher = CreateFrame("Frame")
refresher:Hide()  -- shown while outdated
local wait = 0  -- until the next look, while a fight or the open wheel holds it
local function Refresh()
    if InCombatLockdown() or ns.QuickWheelOpen() then
        wait = 0.1
        return
    end
    refresher:Hide()
    wait = 0
    consumables, quests, waiting = ns.ReadBagItems()
    local loading
    worn, loading = ns.ReadWornItems()
    for itemID in pairs(loading) do waiting[itemID] = true end
    Publish()
end
refresher:SetScript("OnUpdate", function(_, elapsed)
    wait = wait - elapsed
    if wait <= 0 then Refresh() end
end)
refresher:SetScript("OnEvent", function(self, event, itemID, success)
    if event == "PLAYER_REGEN_DISABLED" then
        -- Still before the lockdown: the last chance before the fight.
        if self:IsShown() then Refresh() end
        return
    end
    -- A failed load must not ask again and again.
    if event == "ITEM_DATA_LOAD_RESULT" and not (success and waiting[itemID]) then return end
    -- Text that came after an item's name.
    if event == "TOOLTIP_DATA_UPDATE" and not ns.BagTooltipChanged(itemID) then return end
    self:Show()
end)
for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "PLAYER_LEVEL_UP", "ITEM_DATA_LOAD_RESULT",
    "TOOLTIP_DATA_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED" }) do
    refresher:RegisterEvent(event)
end

local function HasRightStick()
    if not C_GamePad.IsEnabled() or #C_GamePad.GetAllDeviceIDs() == 0 then return false end
    local state = C_GamePad.GetDeviceMappedState(C_GamePad.GetActiveDeviceID())
    if not state then return false end
    for index = 1, state.stickCount do
        if C_GamePad.StickIndexToConfigName(index - 1) == "Camera" then return state.sticks[index] ~= nil end
    end
    return false
end

-- The snippet refuses a launch without a controller silently; say why. Combat
-- and another UI's input stay quiet.
-- Why there is no page for a key; nothing while one that should be there
-- waits for the end of a fight.
local function Missing(key)
    if key == "windows" then return next(windows) == nil and ns.labels.wheelNoWindows or nil end
    if not Switched(key) then return ns.labels.wheelPageOff[key] end
    if key == "equipment" then
        local found, loading = ns.ReadWornItems()
        return not (next(found) or next(loading)) and ns.labels.wheelNoEquipment or nil
    end
end

local function Say(message)
    if message and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(message) end
end

local function Explain(self, button, down)
    -- The same clicks the launcher acts on.
    if (button == "Macro") == down then return end
    local key = self:GetAttribute("start")
    if key and not ns.QuickWheelHasPage(key) then return Say(Missing(key)) end
    -- A page macro turns the page also of a wheel hidden in combat: draw it.
    -- The other launchers close it, which leaves nothing to draw.
    ns.ReviveQuickWheel()
    if not ns.WheelBlocked() and not HasRightStick() then Say(ns.labels.wheelNoController) end
end
_G[LAUNCHER]:SetScript("PostClick", Explain)
for _, other in ipairs(OTHERS) do _G[other[1]]:SetScript("PostClick", Explain) end

-- A binding's own script cannot open a wheel in combat, so the keys the player
-- assigned click the secure button instead. No binding is saved.
local router = CreateFrame("Frame", nil, UIParent)
local routed = ""
local function Route()
    if InCombatLockdown() then return end
    local keys = { GetBindingKey(BINDING) }
    -- Our own overrides raise UPDATE_BINDINGS again, with the same keys.
    local wanted = table.concat(keys, " ")
    if wanted == routed then return end
    routed = wanted
    ClearOverrideBindings(router)
    for _, key in ipairs(keys) do
        SetOverrideBindingClick(router, false, key, LAUNCHER, "LeftButton")
    end
end
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "UPDATE_BINDINGS", "PLAYER_REGEN_ENABLED" }) do
    router:RegisterEvent(event)
end
router:SetScript("OnEvent", Route)
