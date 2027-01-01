-- Incoming heals and absorb shields on the party frames' health bars. Health,
-- heals and shields may be secret: the results only pass into widgets and are
-- never compared, tested, computed with or formatted.
local _, ns = ...
local Heals = {}
ns.Heals = Heals

local ATLAS = "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Status"
-- The shield's stripes and the glow for more shield than missing health.
local STRIPES = "Interface\\RaidFrame\\Shield-Overlay"
local GLOW = "Interface\\RaidFrame\\Shield-Overshield"
local bars = {}
local calculator, shields

-- The game makes these color globals from its color data, so they may be
-- missing; the linter does not know them. The fallbacks stand out from the green
-- health fill: pale cyan for the player's heals, blue for the others'.
---@diagnostic disable-next-line: undefined-global
local myColor = HEALTHBAR_MY_HEAL_PREDICTION_COLOR or CreateColor(0.6, 1, 1)
---@diagnostic disable-next-line: undefined-global
local otherColor = HEALTHBAR_OTHER_HEAL_PREDICTION_COLOR or CreateColor(0.1, 0.45, 0.9)
---@diagnostic disable-next-line: undefined-global
local shieldColor = HEALTHBAR_TOTAL_ABSORB_COLOR or CreateColor(1, 1, 1)
-- Without the game's prediction the frames work as before.
local clamp = Enum and Enum.UnitIncomingHealClampMode and Enum.UnitIncomingHealClampMode.MissingHealth
if CreateUnitHealPredictionCalculator and UnitGetDetailedHealPrediction and clamp then
    local made = CreateUnitHealPredictionCalculator()
    if made and made.GetIncomingHeals and made.SetIncomingHealClampMode and made.SetIncomingHealOverflowPercent then
        calculator = made
        calculator:SetIncomingHealClampMode(clamp)
        calculator:SetIncomingHealOverflowPercent(1.0)
        -- What to refresh a frame for. A heal absorb lowers the amounts.
        Heals.events = { "UNIT_HEAL_PREDICTION", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED" }
        -- The shield is cut to the health missing after incoming heals.
        local absorbClamp = Enum.UnitDamageAbsorbClampMode and Enum.UnitDamageAbsorbClampMode.MissingHealth
        if absorbClamp and made.GetDamageAbsorbs and made.SetDamageAbsorbClampMode then
            shields = true
            calculator:SetDamageAbsorbClampMode(absorbClamp)
            Heals.events[#Heals.events + 1] = "UNIT_ABSORB_AMOUNT_CHANGED"
        end
    end
end

-- A bar that starts where another bar's fill ends, cut to the art by the health
-- mask. No clip frame: the fill's geometry is secret.
local function Bar(button, level, after, texture, color)
    local health = button.health
    local bar = CreateFrame("StatusBar", nil, health)
    bar:SetSize(70, 10)
    bar:SetFrameLevel(health:GetFrameLevel() + level)
    bar:EnableMouse(false)
    bar:SetStatusBarTexture(texture)
    if color then bar:SetStatusBarColor(color:GetRGB()) end
    bar:GetStatusBarTexture():AddMaskTexture(button.healthMask)
    local fill = after:GetStatusBarTexture()
    bar:SetPoint("TOPLEFT", fill, "TOPRIGHT", 0, 0)
    bar:SetPoint("BOTTOMLEFT", fill, "BOTTOMRIGHT", 0, 0)
    bars[#bars + 1] = bar
    return bar
end

-- The heals start at the health fill, the player's own over all heals: what
-- shows is the own ones first, then those of others. The shield follows the end
-- of all heals, its stripes on a bar of their own, so that no shield draws none.
function Heals.Attach(button)
    if not calculator then return end
    local health = button.health
    button.healAll = Bar(button, 1, health, ATLAS, otherColor)
    button.healMine = Bar(button, 2, health, ATLAS, myColor)
    if not shields then return end
    button.absorb = Bar(button, 3, button.healAll, ATLAS, shieldColor)
    button.absorbStripes = Bar(button, 4, button.healAll, STRIPES)
    local stripes = button.absorbStripes:GetStatusBarTexture()
    -- A tiled file has to repeat.
    stripes:SetTexture(STRIPES, "REPEAT", "REPEAT")
    stripes:SetHorizTile(true)
    stripes:SetVertTile(true)
    -- Blizzard's place and size, at the health bar's right end.
    local glow = button.absorbStripes:CreateTexture(nil, "OVERLAY")
    glow:SetTexture(GLOW)
    glow:SetBlendMode("ADD")
    glow:SetSize(16, 10)
    glow:SetPoint("TOPLEFT", health, "TOPRIGHT", -7, 0)
    glow:SetPoint("BOTTOMLEFT", health, "BOTTOMRIGHT", -7, 0)
    glow:AddMaskTexture(button.healthMask)
    glow:SetAlpha(0)
    button.overAbsorb = glow
end

function Heals.Refresh(button, dead, offline)
    if not calculator then return end
    local unit = button.unit
    local max = UnitHealthMax(unit)
    button.healAll:SetMinMaxValues(0, max)
    button.healMine:SetMinMaxValues(0, max)
    if shields then
        button.absorb:SetMinMaxValues(0, max)
        button.absorbStripes:SetMinMaxValues(0, max)
    end
    if dead or offline then
        button.healAll:SetValue(0)
        button.healMine:SetValue(0)
        if shields then
            button.absorb:SetValue(0)
            button.absorbStripes:SetValue(0)
            button.overAbsorb:SetAlpha(0)
        end
    else
        UnitGetDetailedHealPrediction(unit, "player", calculator)
        local all, mine = calculator:GetIncomingHeals()
        button.healAll:SetValue(all)
        button.healMine:SetValue(mine)
        if shields then
            local shield, over = calculator:GetDamageAbsorbs()
            button.absorb:SetValue(shield)
            button.absorbStripes:SetValue(shield)
            button.overAbsorb:SetAlphaFromBoolean(over, 1, 0)
        end
    end
end

-- Not protected, so also in combat and under open party targeting.
function Heals.SetShown(shown)
    for _, bar in ipairs(bars) do bar:SetShown(shown) end
end
