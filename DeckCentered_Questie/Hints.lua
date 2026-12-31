-- The button icons at the tabs and at the search field. The side tabs' are
-- placed as the game's GamepadTabIndicatorsTemplate places them; the template
-- itself would activate the game's bindings.
local _, ns = ...

-- The game's talents draw LB and RB 30 and Select 22 wide, smaller on screen
-- as that window is scaled to fit it. Questie leaves 18 between the search
-- field and the first zone tab, so all are 16 here.
local SIZE = 16
-- Some sets draw their buttons with a margin, which the game lets reach 5
-- beyond its 22 on every side.
local MARGIN_SIZE = 23
local hints = {}

local function Hint(key)
    local hint = hints[key]
    if not hint then
        hint = CreateFrame("Frame", nil, UIParent)
        hint:SetFrameStrata("FULLSCREEN_DIALOG")
        -- Above the window's own frames.
        hint:SetFrameLevel(600)
        hint:SetSize(SIZE, SIZE)
        hint.icon = hint:CreateTexture(nil, "OVERLAY")
        hint.icon:SetPoint("CENTER")
        hints[key] = hint
    end
    return hint
end

-- place: { key, point, to, relativePoint, x, y, grey }
local function Show(place)
    local key = place[1]
    local utility = InputIconTextureSetUtility
    local atlas = utility and utility.GetNormalActiveInputIconButtonTexture(key)
    if type(atlas) ~= "string" or atlas == "" then return end
    local info = C_Texture.GetAtlasInfo(atlas)
    local size = info and info.width == 76 and info.height == 75 and MARGIN_SIZE or SIZE
    local hint = Hint(key)
    hint.icon:SetAtlas(atlas)
    hint.icon:SetSize(size, size)
    hint.icon:SetDesaturated(place.grey and true or false)
    hint:ClearAllPoints()
    hint:SetPoint(place[2], place[3], place[4], place[5], place[6])
    hint:Show()
    return true
end

-- Shows exactly these.
function ns.ShowHints(places)
    local shown = {}
    for _, place in ipairs(places) do
        if Show(place) then shown[place[1]] = true end
    end
    for key, hint in pairs(hints) do
        if not shown[key] then hint:Hide() end
    end
end
