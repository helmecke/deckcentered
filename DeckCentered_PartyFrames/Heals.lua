-- Incoming heals on the party frames' health bars. Health and heals may be
-- secret: the results only pass into widgets and are never compared, tested,
-- computed with or formatted.
local _, ns = ...
local Heals = {}
ns.Heals = Heals

local ATLAS = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Status"
local bars = {}
local calculator

-- Without the game's prediction the frames work as before. The colors are
-- globals the game makes from its color data, which the linter does not know.
---@diagnostic disable-next-line: undefined-global
local myColor, otherColor = HEALTHBAR_MY_HEAL_PREDICTION_COLOR, HEALTHBAR_OTHER_HEAL_PREDICTION_COLOR
local clamp = Enum and Enum.UnitIncomingHealClampMode and Enum.UnitIncomingHealClampMode.MissingHealth
if CreateUnitHealPredictionCalculator and UnitGetDetailedHealPrediction and clamp and myColor and otherColor then
    local made = CreateUnitHealPredictionCalculator()
    if made and made.GetIncomingHeals and made.SetIncomingHealClampMode and made.SetIncomingHealOverflowPercent then
        calculator = made
        calculator:SetIncomingHealClampMode(clamp)
        calculator:SetIncomingHealOverflowPercent(1.0)
        -- What to refresh a frame for.
        Heals.event = "UNIT_HEAL_PREDICTION"
    end
end

-- A bar that starts where the health fill ends, cut to the art by the health
-- mask. No clip frame: the fill's geometry is secret.
local function Bar(button, level, color)
    local health = button.health
    local bar = CreateFrame("StatusBar", nil, health)
    bar:SetSize(70, 10)
    bar:SetFrameLevel(health:GetFrameLevel() + level)
    bar:EnableMouse(false)
    bar:SetStatusBarTexture(ATLAS)
    bar:SetStatusBarColor(color:GetRGB())
    bar:GetStatusBarTexture():AddMaskTexture(button.healthMask)
    local fill = health:GetStatusBarTexture()
    bar:SetPoint("TOPLEFT", fill, "TOPRIGHT", 0, 0)
    bar:SetPoint("BOTTOMLEFT", fill, "BOTTOMRIGHT", 0, 0)
    bars[#bars + 1] = bar
    return bar
end

-- Both start at the health fill, the player's own heals over all heals: what
-- shows is the own ones first, then those of others.
function Heals.Attach(button)
    if not calculator then return end
    button.healAll = Bar(button, 1, otherColor)
    button.healMine = Bar(button, 2, myColor)
end

function Heals.Refresh(button, dead, offline)
    if not calculator then return end
    local unit = button.unit
    local max = UnitHealthMax(unit)
    button.healAll:SetMinMaxValues(0, max)
    button.healMine:SetMinMaxValues(0, max)
    if dead or offline then
        button.healAll:SetValue(0)
        button.healMine:SetValue(0)
    else
        UnitGetDetailedHealPrediction(unit, "player", calculator)
        local all, mine = calculator:GetIncomingHeals()
        button.healAll:SetValue(all)
        button.healMine:SetValue(mine)
    end
end

-- Not protected, so also in combat and under open party targeting.
function Heals.SetShown(shown)
    for _, bar in ipairs(bars) do bar:SetShown(shown) end
end
