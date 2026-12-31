-- Controller support for Questie's My Journey window. The module acts only
-- through the window's own controls; Controls.lua reads them.
local ADDON_NAME, ns = ...

local WINDOW = "QuestieJourneyFrame"
-- The side tabs' buttons, by which the window is recognized.
local TABS = { "quests", "history", "settings" }

local window, input
local initialized = false

local function Attach()
    local function None() end
    input = DeckCentered:NewWindowInput({
        frame = window,
        press = {
            [GAMEPAD_DPAD_TOP] = None,
            [GAMEPAD_DPAD_BOTTOM] = None,
            [GAMEPAD_DPAD_LEFT] = None,
            [GAMEPAD_DPAD_RIGHT] = None,
            [GAMEPAD_FACE_BOTTOM] = None,
        },
        enabled = function() return DeckQuestieDB.journeyController end,
        -- Questie Gamepad's buttons while its tracker or map journal is active.
        yieldTo = "^CLICK QuestieForeverGamepad",
    })
end

local function RegisterSettings()
    local de = GetLocale() == "deDE"
    DeckCentered:RegisterSettings({
        version = 1,
        id = "DeckQuestie",
        name = "Questie",
        settings = {
            {
                id = "journeyController",
                type = "toggle",
                category = "display",
                label = de and "Questies Fenster Meine Reise mit dem Controller bedienen"
                    or "Use Questie's My Journey window by controller",
                tooltip = de and "Solange Meine Reise offen ist, wählt das Steuerkreuz und A wirkt wie ein "
                    .. "Linksklick. Ausgeschaltet bleibt das Fenster bei der Maus."
                    or "While My Journey is open, the D-pad moves and A works as a left click does. Switched "
                    .. "off, the window is left to the mouse.",
                default = true,
                get = function() return DeckQuestieDB.journeyController end,
                set = function(enabled) DeckQuestieDB.journeyController = enabled end,
            },
        },
    })
end

-- The parts the module relies on: the side tabs, a list and its details.
local function HasParts(frame)
    for _, tab in ipairs(TABS) do
        if not _G[WINDOW .. "_Tab_" .. tab .. "_Button"] then return false end
    end
    local _, boxes = ns.ReadControls(frame)
    return #boxes >= 2
end

-- Questie creates the window when it is first opened; nothing announces that.
local function AwaitWindow()
    local waiting = CreateFrame("Frame")
    waiting:SetScript("OnUpdate", function()
        local frame = _G[WINDOW]
        if not frame or not frame:IsVisible() then return end
        waiting:SetScript("OnUpdate", nil)
        window = frame
        -- A window built otherwise is left to the mouse for the session.
        if HasParts(frame) then Attach() end
    end)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, addonName)
    if initialized or addonName ~= ADDON_NAME then return end
    initialized = true
    DeckQuestieDB = type(DeckQuestieDB) == "table" and DeckQuestieDB or {}
    DeckQuestieDB.journeyController = DeckQuestieDB.journeyController ~= false
    RegisterSettings()
    -- Questie is loaded before this addon, if it is there at all.
    if _G.QuestieLoader then AwaitWindow() end
end)
