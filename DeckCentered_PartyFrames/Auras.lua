-- Aura icons on the party frames. The game's own aura container selects and
-- draws them, so they follow secret auras in combat. Addon code never reads
-- aura data, and cannot touch an icon once it is set up.
local _, ns = ...
local Auras = {}
ns.Auras = Auras

-- What is shown, and only here. The game evaluates the filters: the buffs you
-- (or your pet or vehicle) cast and the debuffs you can remove.
local BUFFS, DEBUFFS = "HELPFUL|PLAYER", "HARMFUL|RAID"
local SIZE, GAP, LIMIT = 20, 2, 5

local containers = {}    -- button -> its container

-- A new icon. Returns the frame for what lies over the cooldown sweep.
local function Setup(icon)
    icon:SetSize(SIZE, SIZE)
    icon:SetMouseClickEnabled(false)
    icon:SetMouseMotionEnabled(false)
    local picture = icon:CreateTexture(nil, "BACKGROUND")
    picture:SetAllPoints(icon)
    icon:SetIcon(picture)
    local sweep = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
    sweep:SetReverse(true)
    sweep:SetHideCountdownNumbers(true)
    icon:SetDurationCooldown(sweep)
    local over = CreateFrame("Frame", nil, icon)
    over:SetAllPoints(icon)
    over:SetFrameLevel(sweep:GetFrameLevel() + 1)
    local count = over:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 0, 0)
    icon:SetApplicationCount(count)
    return over
end

-- A debuff also has a border in the color of its dispel type.
local function SetupDebuff(icon)
    local border = Setup(icon):CreateTexture(nil, "OVERLAY")
    border:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
    icon:AddDispelTypeTexture(border, { style = Enum.CustomAuraButtonDispelTypeTextureStyle.Border })
end

-- One container per button, for its unit, growing right and up: buffs in the
-- lower line, debuffs in a line above. It is not protected.
function Auras.Attach(button, unit)
    -- Without the game's aura container the frames work as before.
    -- A global of Blizzard_AuraContainerShared.lua that the linter does not know.
    ---@diagnostic disable-next-line: undefined-global
    local sortMethod = AuraContainerSortMethod
    if not sortMethod then return end
    local container = CreateFrame("AuraContainer", nil, button, "CustomAuraContainerTemplate")
    container:SetSize(1, 1)
    container:SetUnit(unit)
    container:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
    container:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Up)
    container:AddAuraGroup("buffs", BUFFS, {
        maxFrameCount = LIMIT,
        -- Permanent ones last, so they are the first left out.
        sortMethod = sortMethod.ExpirationOnly,
        initializeFrame = Setup,
        layout = { elementSpacing = GAP },
    })
    container:AddAuraGroup("debuffs", DEBUFFS, {
        maxFrameCount = LIMIT,
        initializeFrame = SetupDebuff,
        -- groupLineSpacing defaults to 0, not to lineSpacing.
        layout = { elementSpacing = GAP, forceNewLine = true, groupLineSpacing = GAP },
    })
    containers[button] = container
end

-- Above the frame in the row, beside it in the column: neighbors are only 4
-- apart along the layout. Called in the layout step, so the icons move with
-- their frames.
function Auras.Place(button, vertical)
    local container = containers[button]
    if not container then return end
    container:ClearAllPoints()
    if vertical then
        container:SetPoint("BOTTOMLEFT", button, "BOTTOMRIGHT", 4, 5)
    else
        container:SetPoint("BOTTOM", button, "TOP", 0, 2)
    end
end

-- Not protected, so also in combat and under open party targeting.
function Auras.SetShown(shown)
    for _, container in pairs(containers) do container:SetShown(shown) end
end

-- The container does not notice by itself that a unit is now someone else.
function Auras.Update()
    for _, container in pairs(containers) do container:UpdateAllAuras() end
end
