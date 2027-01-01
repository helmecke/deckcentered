-- The button icons at the tabs and at the search field. The side tabs' are
-- placed as the game's GamepadTabIndicatorsTemplate places them; the template
-- itself would activate the game's bindings.
local _, ns = ...

-- The sizes of the game's own icons, at the scale of the Character window:
-- GamepadTabIndicatorsTemplate's at its side tabs and other tabs, and the one
-- at the talents' search field.
local TAB, SEARCH = 26, 22
local SIZES = {
    [GAMEPAD_MENU_LEFT] = SEARCH,
}
-- Some sets draw their buttons with a margin, which the game lets reach this far
-- beyond the icon on every side.
local MARGIN = 5
local hints = {}

local function Hint(key)
    local hint = hints[key]
    if not hint then
        hint = CreateFrame("Frame", nil, UIParent)
        hint:SetFrameStrata("FULLSCREEN_DIALOG")
        -- Above the window's own frames.
        hint:SetFrameLevel(600)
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
    local side = SIZES[key] or TAB
    local size = info and info.width == 76 and info.height == 75 and side + 2 * MARGIN or side
    local hint = Hint(key)
    hint:SetSize(side, side)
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
