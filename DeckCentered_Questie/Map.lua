-- My Journey is shown above the world map, so it makes way for a map that was
-- opened from it, and comes back when that map is closed. The map is only
-- watched.
local _, ns = ...

-- How long after a press the map may take to appear.
local WAIT = 1

local function MapShown()
    return WorldMapFrame ~= nil and WorldMapFrame:IsVisible()
end

local function ShowAgain(window)
    -- Questie's own way brings the content up to date.
    local journey = _G.QuestieLoader:ImportModule("JourneyWindow")
    if journey.ShowAgain then xpcall(journey.ShowAgain, geterrorhandler()) end
    if not window:IsShown() then window:Show() end
end

-- Returns a function to call before a press clicks a control. "shows": the
-- control is a Show Map button, which may change a map that is open already.
function ns.NewMapReturn(window, enabled)
    local watcher = CreateFrame("Frame")
    -- The press whose map is awaited, and whether the window waits for its end.
    local pressed, away
    watcher:Hide()

    watcher:SetScript("OnUpdate", function(_, elapsed)
        if not enabled() then
            pressed, away = nil, nil
        elseif pressed then
            -- A press that closed the window, as on the settings tab, opens no
            -- map of its own to come back from.
            if not window:IsShown() then
                pressed = nil
            elseif MapShown() and (pressed.shows or not pressed.open) then
                pressed, away = nil, true
                window:Hide()
            else
                pressed.left = pressed.left - elapsed
                if pressed.left <= 0 then pressed = nil end
            end
        elseif away and not MapShown() and not InCombatLockdown() then
            away = nil
            ShowAgain(window)
        end
        if not (pressed or away) then watcher:Hide() end
    end)
    -- The player opened My Journey again: nothing is left to do.
    window:HookScript("OnShow", function() pressed, away = nil, nil end)

    return function(shows)
        pressed = { left = WAIT, shows = shows, open = MapShown() }
        watcher:Show()
    end
end
