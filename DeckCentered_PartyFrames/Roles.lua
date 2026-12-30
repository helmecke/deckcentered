-- Leader and role icons on the party frames, as Blizzard's PartyMemberFrame
-- chooses them. The game's answers may be secret: each is checked with
-- issecretvalue before anything tests or looks it up, and an unknown one shows
-- no icon.
local _, ns = ...
local Roles = {}
ns.Roles = Roles

local LEADER = "UI-HUD-UnitFrame-Player-Group-LeaderIcon"
local GUIDE = "UI-HUD-UnitFrame-Player-Group-GuideIcon"

-- Each part only with the calls it needs: without them the frames work as before.
local leads = UnitIsGroupLeader
local assigned = UnitGroupRolesAssignedEnum and Enum and Enum.LFGRole
local atlases = {}    -- Enum.LFGRole -> atlas
if assigned then
    atlases[Enum.LFGRole.Tank] = "roleicon-tiny-tank"
    atlases[Enum.LFGRole.Healer] = "roleicon-tiny-healer"
    atlases[Enum.LFGRole.Damage] = "roleicon-tiny-dps"
end

local overlays = {}

local function Icon(overlay, size)
    local icon = overlay:CreateTexture(nil, "OVERLAY")
    icon:SetSize(size, size)
    icon:Hide()
    return icon
end

-- One frame per button above the frame art. Unlike the status marks it fades
-- with the button, as Blizzard's overlay does.
function Roles.Attach(button, level)
    local overlay = CreateFrame("Frame", nil, button)
    overlay:SetAllPoints(button)
    overlay:SetFrameLevel(level)
    overlay:EnableMouse(false)
    -- On the portrait's upper left, mirroring the aggro badge. Blizzard's own
    -- place, above the frame's top, lies under the row's debuffs.
    overlay.leader = Icon(overlay, 16)
    overlay.leader:SetPoint("TOPLEFT", button, "TOPLEFT", -2, -3)
    -- Blizzard's place and size.
    overlay.role = Icon(overlay, 12)
    overlay.role:SetPoint("TOPRIGHT", button, "TOPRIGHT", -5, -7)
    button.roles = overlay
    overlays[#overlays + 1] = overlay
end

local function Show(icon, atlas)
    if atlas then icon:SetAtlas(atlas) end
    icon:SetShown(atlas ~= nil)
end

local function Leader(unit)
    if not leads then return end
    local is = UnitIsGroupLeader(unit)
    if issecretvalue(is) or not is then return end
    local restricted = HasLFGRestrictions and HasLFGRestrictions()
    return not issecretvalue(restricted) and restricted and GUIDE or LEADER
end

local function Role(unit)
    if not assigned then return end
    local role = UnitGroupRolesAssignedEnum(unit)
    if not issecretvalue(role) then return atlases[role] end
end

function Roles.Refresh(button)
    Show(button.roles.leader, Leader(button.unit))
    Show(button.roles.role, Role(button.unit))
end

-- Not protected, so also in combat and under open party targeting.
function Roles.SetShown(shown)
    for _, overlay in ipairs(overlays) do overlay:SetShown(shown) end
end
