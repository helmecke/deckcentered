-- Questie's header row, moved aside while the game's controller interface is
-- active, so that the button icons fit beside it at the sizes the game gives
-- them. Questie anchors the search field and the bar of the zone tabs once, when
-- it builds the quests page, and lays the tabs out along the bar, again whenever
-- the bar's width changes. So moving those anchors once lasts through every tab
-- added, closed or switched and every resize.
local _, ns = ...

-- Added to Questie 12.23.1's anchors, by their points. Select, 22 wide with art
-- that may reach 5 further, hangs 7 left of the search field, which starts 66
-- from the window's left: 93 keeps it 2 clear of the portrait, which ends at 57.
local SEARCH = { LEFT = 27 }
-- The tabs start at 204. LT, 26 wide with 7 on both sides, needs 40 between the
-- field, then ending at 213, and the first tab. Behind the plus RT needs as much,
-- so the bar ends 40 short of the window instead of 26.
local BAR = { BOTTOMLEFT = 49, BOTTOMRIGHT = -14 }

local function Points(frame)
    local points = {}
    for index = 1, frame:GetNumPoints() do points[index] = { frame:GetPoint(index) } end
    return points
end

-- Without "by" the anchors are Questie's own again.
local function Anchor(frame, points, by)
    for _, point in ipairs(points) do
        local name, to, relativePoint, x, y = unpack(point)
        frame:SetPoint(name, to, relativePoint, x + (by and by[name] or 0), y)
    end
end

--   wanted  function(); whether the row is to make room
--   built   function(); whether the quests page is shown, which has the row
function ns.NewHeader(window, wanted, built)
    local watcher = CreateFrame("Frame")
    local search, bar, searchPoints, barPoints
    local moved = false

    local function Update()
        if not search then
            if not (window:IsVisible() and built()) then return end
            local _, _, parts = ns.ReadControls(window)
            -- The plus sits on a tab of its own, which the bar holds.
            local plusTab = parts.plus and parts.plus:GetParent()
            local found = plusTab and plusTab:GetParent()
            if not (parts.search and found) then return end
            search, bar = parts.search, found
            searchPoints, barPoints = Points(search), Points(bar)
        end
        local want = wanted()
        if want == moved then return end
        moved = want
        Anchor(search, searchPoints, want and SEARCH)
        Anchor(bar, barPoints, want and BAR)
    end

    watcher:SetScript("OnUpdate", function()
        -- A row built otherwise is left where it is.
        if not xpcall(Update, geterrorhandler()) then watcher:SetScript("OnUpdate", nil) end
    end)
end
