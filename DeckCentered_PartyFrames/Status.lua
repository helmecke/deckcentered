-- Range fading on the party frames. The game's answers may be secret: range
-- results only pass into the curve call and on to SetAlpha, which nothing reads
-- back, and every other answer is checked with issecretvalue before use.
local _, ns = ...
local Status = {}
ns.Status = Status

local FADED = 0.5
-- Each part only with the calls it needs: without them the frames work as before.
local curve = C_CurveUtil and C_CurveUtil.EvaluateColorValueFromBoolean
local ranged = UnitInRange and curve
local phased = UnitPhaseReason

local buttons = {}
local fading = true

-- Faded in another phase, or when the range was checked and is too far.
local function Alpha(unit)
    local online = UnitIsConnected(unit)
    if not fading or not issecretvalue(online) and not online then return 1 end
    if phased then
        local reason = UnitPhaseReason(unit)
        if not issecretvalue(reason) and reason ~= nil then return FADED end
    end
    if not ranged then return 1 end
    local inRange, checked = UnitInRange(unit)
    return curve(checked, curve(inRange, 1, FADED), 1)
end

function Status.Refresh(button)
    if not UnitExists(button.unit) then return end
    button:SetAlpha(Alpha(button.unit))
end

-- A frame of its own hears the unit's events and repaints only its button.
function Status.Attach(button, unit)
    local events = CreateFrame("Frame", nil, button)
    if ranged then events:RegisterUnitEvent("UNIT_IN_RANGE_UPDATE", unit) end
    if phased then events:RegisterUnitEvent("UNIT_PHASE", unit) end
    events:SetScript("OnEvent", function() Status.Refresh(button) end)
    buttons[#buttons + 1] = button
end

-- SetAlpha is not protected, so also in combat and under open party targeting.
function Status.SetRange(shown)
    fading = shown
    for _, button in ipairs(buttons) do Status.Refresh(button) end
end
