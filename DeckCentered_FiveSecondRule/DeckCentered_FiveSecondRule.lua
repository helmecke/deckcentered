-- The five second rule: the cast bar's marker crosses the mana bar of the
-- game's player frame while Spirit regeneration is paused.
local ADDON_NAME = ...

local SECONDS = 5
local ATLAS = "ui-castingbar-pip"
-- The picture is 8x20 and the mana bar 10 high; its height comes from the bar.
local WIDTH = 4

local initialized
-- "ending" is the timer of the running five seconds, or nil.
local overlay, duration, ending

local function Update()
    if not overlay then return end
    if ending and DeckFiveSecondRuleDB.enabled and PlayerFrame.unit == "player"
        and UnitPowerType("player") == Enum.PowerType.Mana then
        overlay:Show()
        -- Fills by the time elapsed, so it is right however late it shows.
        overlay:SetTimerDuration(duration)
    else
        overlay:Hide()
    end
end

local function Spend()
    if ending then ending:Cancel() end
    duration:SetTimeFromStart(GetTime(), SECONDS)
    ending = C_Timer.NewTimer(SECONDS, function()
        ending = nil
        Update()
    end)
    Update()
end

-- Never reads an amount of mana. A secret cost of mana counts as a cost.
local function CostsMana(spellID)
    if issecretvalue(spellID) then return end
    local costs = C_Spell.GetSpellPowerCost(spellID)
    if issecretvalue(costs) or not costs then return end
    for _, entry in ipairs(costs) do
        local kind, cost = entry.type, entry.cost
        if not issecretvalue(kind) and kind == Enum.PowerType.Mana
            and (issecretvalue(cost) or cost > 0) then
            return true
        end
    end
end

local function Start()
    if not (PlayerFrame and PlayerFrame_GetManaBar and PlayerFrame_ToVehicleArt and PlayerFrame_ToPlayerArt
        and C_DurationUtil and C_DurationUtil.CreateDuration and C_Spell and C_Spell.GetSpellPowerCost
        and C_Timer and C_Timer.NewTimer and C_Texture and C_Texture.GetAtlasInfo
        and C_Texture.GetAtlasInfo(ATLAS) and UnitPowerType) then
        return
    end
    local bar = PlayerFrame_GetManaBar()
    if not (bar and bar.SetTimerDuration) then return end
    duration = C_DurationUtil.CreateDuration()
    if not duration.SetTimeFromStart then return end

    -- Our own bar over the game's, with an unseen fill that carries the marker.
    -- The mana bar's own Spark belongs to the game.
    overlay = CreateFrame("StatusBar", nil, bar)
    overlay:Hide()
    overlay:SetAllPoints(bar)
    overlay:EnableMouse(false)
    overlay:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    overlay:SetStatusBarColor(0, 0, 0, 0)
    local fill = overlay:GetStatusBarTexture()
    local marker = overlay:CreateTexture(nil, "OVERLAY")
    marker:SetAtlas(ATLAS)
    marker:SetWidth(WIDTH)
    marker:SetPoint("TOP", fill, "TOPRIGHT")
    marker:SetPoint("BOTTOM", fill, "BOTTOMRIGHT")

    local events = CreateFrame("Frame")
    events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    events:RegisterUnitEvent("UNIT_DISPLAYPOWER", "player")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:SetScript("OnEvent", function(_, event, _, _, spellID)
        if event == "UNIT_SPELLCAST_SUCCEEDED" and CostsMana(spellID) then
            Spend()
        else
            Update()
        end
    end)
    -- The player frame changes its unit here, on entering and leaving a
    -- vehicle. A vehicle event could reach us before it reaches the frame.
    hooksecurefunc("PlayerFrame_ToVehicleArt", Update)
    hooksecurefunc("PlayerFrame_ToPlayerArt", Update)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, addonName)
    if initialized or addonName ~= ADDON_NAME then return end
    initialized = true
    DeckFiveSecondRuleDB = type(DeckFiveSecondRuleDB) == "table" and DeckFiveSecondRuleDB or {}
    DeckFiveSecondRuleDB.enabled = DeckFiveSecondRuleDB.enabled ~= false
    Start()
end)
