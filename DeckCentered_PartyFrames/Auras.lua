-- Aura icons on the party frames. The game's own aura container selects and
-- draws them, so they follow secret auras in combat. Addon code never reads
-- aura data, and cannot touch an icon once it is set up.
local _, ns = ...
local Auras = {}
ns.Auras = Auras

-- What is shown, and only here. The game evaluates the filters: the buffs you
-- (or your pet or vehicle) cast, the debuffs you can remove and Weakened Soul.
local BUFFS, DEBUFFS = "HELPFUL|PLAYER", "HARMFUL|RAID"
-- A teammate's debuffs cannot be picked by spell, so Weakened Soul (6788, 15
-- seconds, no dispel type; build 71619) is any short debuff a player cast.
-- Forbearance and Recently Bandaged last 60.
local LOCKOUT = "HARMFUL|!RAID|!CROWD_CONTROL"
local LOCKOUT_FILTERS = { isFromPlayerOrPlayerPet = true, maxDuration = 15,
    excludeDispelTypes = { Magic = true, Curse = true, Disease = true, Poison = true, Bleed = true } }
local SIZE, GAP, LIMIT = 20, 2, 5
-- The debuff line holds LIMIT icons too. The game limits only each group, so
-- one is set aside for the lockout.
local LOCKOUTS = 1
-- The frame art's visible edges, in units inside the button: its ring and bar
-- frame start this far below the button's top and end this far above its
-- bottom (measured on atlas UI-HUD-UnitFrame-Party-PortraitOn, build 71619).
local ART_TOP, ART_BOTTOM = 5, 8
-- How close the row may come to the screen's bottom and top. More than the
-- lines need, kept so that a row already placed there does not move.
Auras.ROOM = 22

local LOOK = 0.5    -- seconds between two looks at whether a member is seen

local containers = {}    -- button -> its two containers
local watched = {}       -- buff container -> its unit, debuff container and whether it is seen

-- The game knows who cast an aura only for a member the client sees. For one in
-- another zone, continent or instance the own-cast filter lets every buff pass,
-- so the buffs are off then, and the lockout, which asks for a caster too.
-- Removable debuffs need no caster.
local function Look(container)
    local state = watched[container]
    local seen = UnitIsVisible(state.unit)
    seen = not issecretvalue(seen) and seen and true or false
    if seen == state.seen then return end
    state.seen = seen
    container:SetAuraGroupEnabled("buffs", seen)
    state.debuffs:SetAuraGroupEnabled("lockout", seen)
end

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

local function Group(container, key, filter, options)
    options.layout = { elementSpacing = GAP }
    container:AddAuraGroup(key, filter, options)
end

-- A container with its first group, growing right and up. It is not protected.
local function Line(button, unit, key, filter, options)
    local container = CreateFrame("AuraContainer", nil, button, "CustomAuraContainerTemplate")
    container:SetSize(1, 1)
    container:SetUnit(unit)
    container:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
    container:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Up)
    Group(container, key, filter, options)
    return container
end

-- Two containers per button, for its unit, so that the lines can be placed
-- apart: one for the buffs, one for the debuffs.
function Auras.Attach(button, unit)
    -- Without the game's aura container the frames work as before.
    -- A global of Blizzard_AuraContainerShared.lua that the linter does not know.
    ---@diagnostic disable-next-line: undefined-global
    local sortMethod = AuraContainerSortMethod
    if not sortMethod then return end
    local buffs = Line(button, unit, "buffs", BUFFS, {
        -- Permanent ones last, so they are the first left out.
        sortMethod = sortMethod.ExpirationOnly,
        maxFrameCount = LIMIT,
        initializeFrame = Setup,
    })
    local debuffs = Line(button, unit, "debuffs", DEBUFFS,
        { maxFrameCount = LIMIT - LOCKOUTS, initializeFrame = SetupDebuff })
    -- After them in the same line. The one lasting longest first: a new
    -- Weakened Soul has the most time left of all that pass.
    Group(debuffs, "lockout", LOCKOUT, {
        candidateFilters = LOCKOUT_FILTERS,
        sortMethod = sortMethod.ExpirationOnly,
        -- A global of the same file.
        ---@diagnostic disable-next-line: undefined-global
        sortDirection = AuraContainerSortDirection.Reverse,
        maxFrameCount = LOCKOUTS,
        initializeFrame = SetupDebuff,
    })
    containers[button] = { buffs = buffs, debuffs = debuffs }
    watched[buffs] = { unit = unit, debuffs = debuffs, seen = true }
    Look(buffs)

    -- No event tells reliably that a member came into sight or left it, so look
    -- regularly. A child of the button, so only while the frame shows.
    local watch, waited = CreateFrame("Frame", nil, button), 0
    watch:SetScript("OnShow", function() Look(buffs) end)
    watch:SetScript("OnUpdate", function(_, elapsed)
        waited = waited + elapsed
        if waited < LOOK then return end
        waited = 0
        Look(buffs)
    end)
    -- Also at once when the auras change, without waiting for the next look.
    watch:RegisterUnitEvent("UNIT_AURA", unit)
    watch:SetScript("OnEvent", function() Look(buffs) end)
end

-- In the row the debuffs above the frame and the buffs below it, each line
-- centered. In the column both beside it, since neighbors are only 4 apart, the
-- debuffs resting on the buffs: an empty container is 1 high, so they move down
-- when there are no buffs. Only a frame with the container's aspect
-- UntrustedLayoutScriptExecution, as another container with a group has, may be
-- anchored to it. Called in the layout step, so the icons move with their
-- frames.
function Auras.Place(button, vertical)
    local pair = containers[button]
    if not pair then return end
    local buffs, debuffs = pair.buffs, pair.debuffs
    buffs:ClearAllPoints()
    debuffs:ClearAllPoints()
    if vertical then
        buffs:SetPoint("BOTTOMLEFT", button, "BOTTOMRIGHT", 4, 5)
        debuffs:SetPoint("BOTTOMLEFT", buffs, "TOPLEFT", 0, GAP)
    else
        buffs:SetPoint("TOP", button, "BOTTOM", 0, ART_BOTTOM - GAP)
        debuffs:SetPoint("BOTTOM", button, "TOP", 0, GAP - ART_TOP)
    end
end

-- Not protected, so also in combat and under open party targeting.
function Auras.SetShown(shown)
    for _, pair in pairs(containers) do
        pair.buffs:SetShown(shown)
        pair.debuffs:SetShown(shown)
    end
end

-- The container does not notice by itself that a unit is now someone else.
function Auras.Update()
    for _, pair in pairs(containers) do
        Look(pair.buffs)
        pair.buffs:UpdateAllAuras()
        pair.debuffs:UpdateAllAuras()
    end
end
