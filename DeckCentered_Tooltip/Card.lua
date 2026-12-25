local _, ns = ...

-- Adapted from ImprovedForever_Immersion 0.16.1 HeaderSlot.lua:Tile and
-- Card.lua:New/Row/Layout/Apply (markg; see IMPROVEDFOREVER-MIT.txt).
local TILE, BADGE, PAD = 32, 18, 12
local MAX_WIDTH = 340

local function Tile(parent, size)
    local tile = CreateFrame("Frame", nil, parent)
    tile:EnableMouse(false)
    tile:SetSize(size, size)
    local side = size * 1.2
    tile.across = side * math.sqrt(2)
    local bg = tile:CreateTexture(nil, "BACKGROUND")
    bg:SetAtlas("gamepad-actionbar-squareslot-bg")
    bg:SetPoint("CENTER")
    bg:SetSize(side, side)
    bg:SetRotation(math.pi / 4)
    local icon = tile:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("CENTER")
    icon:SetSize(tile.across * 0.72, tile.across * 0.72)
    local mask = tile:CreateMaskTexture()
    mask:SetAtlas("progress-bar-diamond-pip-mask")
    mask:SetPoint("CENTER")
    mask:SetSize(tile.across * 0.94, tile.across * 0.94)
    icon:AddMaskTexture(mask)
    local border = tile:CreateTexture(nil, "OVERLAY")
    border:SetAtlas("gamepad-actionbar-squareslot-border-normal")
    border:SetPoint("CENTER")
    border:SetSize(size * 64 / 46, size * 64 / 46)
    border:SetRotation(math.pi / 4)
    tile.icon, tile.bg, tile.border = icon, bg, border
    return tile
end

function ns.CreateCard()
    local panel = CreateFrame("Frame", nil, UIParent)
    panel:SetFrameStrata("LOW")
    panel:EnableMouse(false)
    panel:Hide()

    local bg = panel:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.035, 0.03, 0.025, 0.91)
    local rule = panel:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("TOPLEFT")
    rule:SetPoint("TOPRIGHT")
    rule:SetHeight(1)
    rule:SetColorTexture(0.78, 0.60, 0.28, 1)

    local tile = Tile(panel, TILE)
    local artWidth = math.ceil(TILE * 64 / 46 * math.sqrt(2))
    tile:SetPoint("CENTER", panel, "TOPLEFT", PAD + artWidth / 2, -PAD - artWidth / 2)
    local badge = tile:CreateTexture(nil, "OVERLAY", nil, 2)
    badge:SetAtlas("UI-HUD-UnitFrame-SmallCircle")
    badge:SetSize(BADGE, BADGE)
    badge:SetPoint("CENTER", tile, "CENTER", 0, -tile.across / 2)
    local level = tile:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    level:SetDrawLayer("OVERLAY", 3)
    level:SetPoint("CENTER", badge, "CENTER", 0, -0.5)

    local rows = {}
    local function Row(i)
        if rows[i] then return rows[i] end
        local template = i == 1 and "GameFontNormalLarge" or "GameFontHighlight"
        local row = { left = panel:CreateFontString(nil, "OVERLAY", template),
            right = panel:CreateFontString(nil, "OVERLAY", template) }
        row.left:SetJustifyH("LEFT")
        row.right:SetJustifyH("RIGHT")
        for _, fs in pairs(row) do
            fs:SetWordWrap(true)
            fs:SetNonSpaceWrap(true)
            fs:SetShadowColor(0, 0, 0, 1)
            fs:SetShadowOffset(1, -1)
        end
        rows[i] = row
        return row
    end

    local function SetText(fs, part)
        fs:SetWidth(0)
        fs:SetText(part and part.text or "")
        if part then fs:SetTextColor(part.r, part.g, part.b) end
        fs:SetShown(part ~= nil)
        return part and fs:GetUnboundedStringWidth() or 0
    end

    local function Layout(snapshot, saved)
        tile.icon:SetTexture(nil)
        if snapshot.unit then
            pcall(SetPortraitTexture, tile.icon, snapshot.unit, true)
            tile.icon:SetTexCoord(0, 1, 0, 1)
        end
        local texture = tile.icon:GetTexture()
        local portrait = not issecretvalue(texture) and texture ~= nil
        local showArt = portrait or snapshot.level ~= nil
        tile:SetShown(showArt)
        tile.icon:SetShown(portrait)
        tile.bg:SetShown(portrait)
        tile.border:SetShown(portrait)
        badge:SetShown(snapshot.level ~= nil)
        level:SetText(snapshot.level or "")
        level:SetTextColor(1, 0.82, 0)

        local textX = showArt and 2 * PAD + artWidth or PAD
        local placement = DeckCentered.ScreenPlacement.resolve(ns.placementDefaults, saved)
        local width, height = 0, showArt and (artWidth + 2 * PAD + BADGE / 2) or 2 * PAD
        for i, line in ipairs(snapshot.lines) do
            local row = Row(i)
            row.leftWidth = SetText(row.left, line.left)
            row.rightWidth = SetText(row.right, line.right)
            local gap = row.leftWidth > 0 and row.rightWidth > 0 and PAD or 0
            width = math.max(width, row.leftWidth + gap + row.rightWidth)
        end
        for i = #snapshot.lines + 1, #rows do
            SetText(rows[i].left)
            SetText(rows[i].right)
        end

        local size = { width = math.min(MAX_WIDTH, width + textX + PAD), height = height }
        size.minWidth = math.min(size.width, textX + PAD + 110)
        local fitted = DeckCentered.ScreenPlacement.apply(panel, placement, size)
        if not fitted or fitted < size.minWidth then return false end
        local room, y = fitted - textX - PAD, PAD
        for i, line in ipairs(snapshot.lines) do
            local row = rows[i]
            local right = line.right and math.min(room * 0.45, row.rightWidth + 1) or 0
            if not line.left then right = room end
            local left = room - right - (line.left and line.right and PAD or 0)
            row.left:ClearAllPoints()
            row.right:ClearAllPoints()
            row.left:SetPoint("TOPLEFT", panel, "TOPLEFT", textX, -y)
            row.right:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -PAD, -y)
            row.left:SetWidth(left)
            row.right:SetWidth(right)
            if (line.left and row.left:IsTruncated()) or (line.right and row.right:IsTruncated()) then
                return false
            end
            local lh = line.left and row.left:GetStringHeight() or 0
            local rh = line.right and row.right:GetStringHeight() or 0
            y = y + math.max(lh, rh) + (i == 1 and 5 or 3)
        end
        -- All art, including the rotated border, badge and text shadow, is inside these bounds.
        size.width = fitted
        size.height = math.max(height, y + PAD)
        local _, fittedHeight = DeckCentered.ScreenPlacement.apply(panel, placement, size)
        return fittedHeight == size.height
    end

    return panel, Layout
end
