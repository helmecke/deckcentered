local _, ns = ...

-- Rows, their layout and their reuse adapted from ImprovedForever_Immersion
-- 0.16.1 Card.lua:New/Row/Layout/Apply (markg; see IMPROVEDFOREVER-MIT.txt).
-- The look is DeckCentered's "Controller plate": the button hints' plate, a
-- round ringed portrait with the level at its foot, the name on the target
-- frame's strip over a gold line.
local PLATE, BORDER = "gamepad-footer-slot-bg", "gamepad-footer-slot-framefocused"
local RING, LINE = "UI-HUD-UnitFrame-SmallCircle", "UI-World-Quest-golden-line"
local MASK = "CircleMask"
local STRIP = "UI-HUD-UnitFrame-Target-PortraitOn-Type"

local MAX_WIDTH, MIN_WIDTH, MIN_PLAIN = 340, 230, 190  -- with and without a portrait
local TEXT, TEXT_ART, RIGHT = 22, 86, 22  -- the text's left edge, and its right margin
local TOP, NAME, BOTTOM = 14, 22, 12  -- NAME is the height over the gold line
-- The portrait's ring, its centre and the level's ring on its foot.
local SIZE, PORTRAIT, BADGE, CENTER_X, CENTER_Y = 68, 48, 26, 45, 42
local ART_HEIGHT = 92

local function HasAtlas(atlas) return C_Texture ~= nil and C_Texture.GetAtlasInfo(atlas) ~= nil end

-- True if the client lets the addon read all three.
local function Readable(r, g, b)
    for _, value in ipairs({ r, g, b }) do
        if issecretvalue(value) then return false end
    end
    return type(r) == "number" and type(g) == "number" and type(b) == "number"
end

-- The reaction as TargetFrameMixin:CheckFaction tints it. Untinted where the
-- client does not tell.
local function Reaction(unit)
    local ok, r, g, b = pcall(function()
        local controlled, denied = UnitPlayerControlled(unit), UnitIsTapDenied(unit)
        if issecretvalue(controlled) or issecretvalue(denied) then return end
        if not controlled and denied then return 0.5, 0.5, 0.5 end
        return UnitSelectionColor(unit)
    end)
    if ok and Readable(r, g, b) then return r --[[@as number]], g --[[@as number]], b --[[@as number]] end
    return 1, 1, 1
end

-- The level as TargetFrameMixin:CheckLevel colors it: by difficulty for a unit
-- the player can attack, else the gold of the game's labels.
local function Difficulty(unit)
    local ok, r, g, b = pcall(function()
        local attackable = UnitCanAttack("player", unit)
        if issecretvalue(attackable) or not attackable then return end
        local difficulty = C_PlayerInfo.GetContentDifficultyCreatureForPlayer(unit)
        -- The game's color function has one for no answer too.
        if issecretvalue(difficulty) or difficulty == nil then return end
        local color = GetDifficultyColor(difficulty)
        if issecretvalue(color) then return end
        return color.r, color.g, color.b
    end)
    if ok and Readable(r, g, b) then return r --[[@as number]], g --[[@as number]], b --[[@as number]] end
    return 1, 0.82, 0
end

function ns.CreateCard()
    local panel = CreateFrame("Frame", nil, UIParent)
    panel:SetFrameStrata("LOW")
    panel:EnableMouse(false)
    panel:Hide()

    -- The plate and its frame carry their own slice margins. Without the plate
    -- a flat backdrop keeps the text readable.
    local bg = panel:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("TOPLEFT", panel, "TOPLEFT", 3, -3)
    bg:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -3, 3)
    if HasAtlas(PLATE) then bg:SetAtlas(PLATE) else bg:SetColorTexture(0.035, 0.03, 0.025, 0.91) end
    if HasAtlas(BORDER) then
        local border = panel:CreateTexture(nil, "BORDER")
        border:SetAllPoints()
        border:SetAtlas(BORDER)
    end

    -- The strip is faint on its own, so it lies twice.
    local strips = {}
    if HasAtlas(STRIP) then
        for i = 1, 2 do
            strips[i] = panel:CreateTexture(nil, "ARTWORK")
            strips[i]:SetAtlas(STRIP)
        end
    end

    local rule = panel:CreateTexture(nil, "ARTWORK", nil, 1)
    if HasAtlas(LINE) then
        rule:SetAtlas(LINE)
        rule:SetHeight(3)
    else
        rule:SetColorTexture(0.78, 0.60, 0.28, 1)
        rule:SetHeight(1)
    end

    -- The ring is an opaque disc, so the portrait lies on it.
    local function Ring(size, layer)
        local ring = panel:CreateTexture(nil, layer, nil, 1)
        ring:SetSize(size, size)
        if HasAtlas(RING) then ring:SetAtlas(RING) end
        return ring
    end
    local ring = Ring(SIZE, "ARTWORK")
    local icon = panel:CreateTexture(nil, "ARTWORK", nil, 2)
    icon:SetSize(PORTRAIT, PORTRAIT)
    icon:SetPoint("CENTER", ring, "CENTER")
    if HasAtlas(MASK) then
        local mask = panel:CreateMaskTexture()
        mask:SetAtlas(MASK)
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end
    local badge = Ring(BADGE, "OVERLAY")
    local level = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    level:SetDrawLayer("OVERLAY", 3)
    level:SetPoint("CENTER", badge, "CENTER", 0, -0.5)

    local rows = {}
    local function Row(i)
        if rows[i] then return rows[i] end
        local template = i == 1 and "GameFontNormalLarge" or "GameFontHighlightMedium"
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

    -- A line from the text's left edge to inside the plate's right.
    local function Across(region, x, y)
        region:ClearAllPoints()
        region:SetPoint("TOPLEFT", panel, "TOPLEFT", x - 6, -y)
        region:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -14, -y)
    end

    local function Layout(snapshot, saved)
        icon:SetTexture(nil)
        if snapshot.unit then
            pcall(SetPortraitTexture, icon, snapshot.unit, true)
            icon:SetTexCoord(0, 1, 0, 1)
        end
        local texture = icon:GetTexture()
        local portrait = not issecretvalue(texture) and texture ~= nil
        local showArt = portrait or snapshot.level ~= nil
        icon:SetShown(portrait)
        ring:SetShown(portrait and HasAtlas(RING))
        badge:SetShown(snapshot.level ~= nil and HasAtlas(RING))
        level:SetShown(snapshot.level ~= nil)
        level:SetText(snapshot.level or "")
        if snapshot.level then level:SetTextColor(Difficulty(snapshot.unit)) end

        local textX = showArt and TEXT_ART or TEXT
        local placement = DeckCentered.ScreenPlacement.resolve(ns.placementDefaults, saved)
        local width = 0
        for i, line in ipairs(snapshot.lines) do
            local row = Row(i)
            row.leftWidth = SetText(row.left, line.left)
            row.rightWidth = SetText(row.right, line.right)
            local gap = row.leftWidth > 0 and row.rightWidth > 0 and TOP or 0
            width = math.max(width, row.leftWidth + gap + row.rightWidth)
        end
        -- White on the strip, whatever the game colored the unit's name.
        if snapshot.isUnit and snapshot.lines[1].left then rows[1].left:SetTextColor(1, 1, 1) end
        for i = #snapshot.lines + 1, #rows do
            SetText(rows[i].left)
            SetText(rows[i].right)
        end

        -- The floor is for looks: a narrow screen goes by the text alone.
        local natural = width + textX + RIGHT
        local size = { width = math.min(MAX_WIDTH, math.max(natural, showArt and MIN_WIDTH or MIN_PLAIN)),
            height = showArt and ART_HEIGHT or TOP + NAME + BOTTOM }
        size.minWidth = math.min(natural, textX + RIGHT + 110, MAX_WIDTH)
        local fitted = DeckCentered.ScreenPlacement.apply(panel, placement, size)
        if not fitted or fitted < size.minWidth then return false end

        -- Heights first: the text is centred beside a taller portrait.
        local room, y, name = fitted - textX - RIGHT, 3, NAME
        for i, line in ipairs(snapshot.lines) do
            local row = rows[i]
            local right = line.right and math.min(room * 0.45, row.rightWidth + 1) or 0
            if not line.left then right = room end
            local left = room - right - (line.left and line.right and TOP or 0)
            row.left:SetWidth(left)
            row.right:SetWidth(right)
            if (line.left and row.left:IsTruncated()) or (line.right and row.right:IsTruncated()) then
                return false
            end
            local lh = line.left and row.left:GetStringHeight() or 0
            local rh = line.right and row.right:GetStringHeight() or 0
            row.y = y
            if i == 1 then
                name = math.max(NAME, math.max(lh, rh) + 6)
                y = name + 7
            else
                y = y + math.max(lh, rh) + 3
            end
        end

        local body = TOP + y + BOTTOM
        size.width = fitted
        size.height = math.max(body, showArt and ART_HEIGHT or 0)
        local offset = (size.height - body) / 2 + TOP
        for i = 1, #snapshot.lines do
            local row = rows[i]
            row.left:ClearAllPoints()
            row.right:ClearAllPoints()
            row.left:SetPoint("TOPLEFT", panel, "TOPLEFT", textX, -(offset + row.y))
            row.right:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -RIGHT, -(offset + row.y))
        end
        local r, g, b = 1, 1, 1
        if snapshot.unit then r, g, b = Reaction(snapshot.unit) end
        for _, strip in ipairs(strips) do
            Across(strip, textX, offset)
            strip:SetHeight(name)
            strip:SetVertexColor(r, g, b)
            strip:SetShown(snapshot.isUnit)
        end
        Across(rule, textX, offset + name)
        local drop = (size.height - ART_HEIGHT) / 2
        ring:ClearAllPoints()
        ring:SetPoint("CENTER", panel, "TOPLEFT", CENTER_X, -(CENTER_Y + drop))
        badge:ClearAllPoints()
        badge:SetPoint("CENTER", panel, "TOPLEFT", CENTER_X, -(CENTER_Y + drop + 31))

        -- All art, the level's ring and the text's shadow lie inside these bounds.
        local _, fittedHeight = DeckCentered.ScreenPlacement.apply(panel, placement, size)
        return fittedHeight == size.height
    end

    return panel, Layout
end
