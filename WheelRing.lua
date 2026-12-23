-- Adapted from ImprovedForever_Wheel 0.13.4, Ring.lua (markg).
-- See IMPROVEDFOREVER-MIT.txt and DEVELOPMENT.md for source lineage.
local _, ns = ...

-- Measured from GamepadRadial with /if probe.
local WHEEL_WIDTH, WHEEL_HEIGHT = 540, 541
-- GamepadRadial.xml: frame center +312 right, Background +10 up. Used when the
-- live wheel cannot be read.
local RADIAL_X, RADIAL_Y = 312, 10
-- Include the header, footer and labels in the fit, not just the artwork.
local FIT_HALF_WIDTH, FIT_TOP, FIT_BOTTOM = 295, 350, 385
local SLOT_RADIUS = 150  -- highlight wedge
local ICON_SIZE = 38     -- as the native menu's (texture) icons
local SLOTS_PER_PAGE = 8
local GOLD = { 1, 0.82, 0 }
local GREY = { 0.5, 0.5, 0.5 }  -- disabled, as the native menu's labels

-- A slot's icon and label, as Forever's radial lays its segments out
-- (GamepadRadial): segments 150 out (112, 112 on a diagonal), an icon 20
-- in from there, its label off the icon by 60 straight out (sides) or
-- 30 across and 45 up / down (diagonals). dx, dy: the slot's direction (y
-- up); returns icon x, y and label x, y from the wheel's centre.
local function SlotLayout(dx, dy)
    local diagonal = math.abs(dx) > 0.3 and math.abs(dy) > 0.3
    local reach = (diagonal and 112 * math.sqrt(2) or 150) - 20
    local ix, iy = dx * reach, dy * reach
    local lx, ly
    if diagonal then
        lx, ly = (dx > 0 and 30 or -30), (dy > 0 and 45 or -45)
    else
        lx, ly = dx * 60, dy * 60
    end
    return ix, iy, ix + lx, iy + ly
end

local function HasAtlas(atlas)
    return C_Texture.GetAtlasInfo(atlas) ~= nil
end

local function Title(entry)
    return entry.title or UnitName(entry.unit) or ""
end

local function Atlas(texture, atlas, fallback)
    if HasAtlas(atlas) then
        texture:SetAtlas(atlas)
    elseif fallback then
        texture:SetColorTexture(unpack(fallback))
    end
end

-- Slot i (1..8): 1 at the top, then clockwise, 45 degrees apart.
local function SlotAngle(index)
    return math.pi / 2 - (index - 1) * 2 * math.pi / SLOTS_PER_PAGE
end

-- Without the icon's own square frame (ConfigKit's SetIcon).
local function SetSlotIcon(texture, icon)
    if type(icon) == "string" and HasAtlas(icon) then
        texture:SetAtlas(icon, false, nil, true)
    else
        texture:SetTexture(icon)
        texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    end
end

-- Where Blizzard's wheel art is now, as an offset from the screen center in
-- UIParent units. Other addons may have moved it. Read only.
local function RadialCenter()
    local background = GamepadRadial and GamepadRadial.Background
    if not background then return RADIAL_X, RADIAL_Y end
    local x, y = background:GetCenter()
    local centerX, centerY = UIParent:GetCenter()
    local scale, parentScale = background:GetEffectiveScale(), UIParent:GetEffectiveScale()
    for _, value in ipairs({ x or false, y or false, centerX or false, centerY or false,
        scale or false, parentScale or false }) do
        if issecretvalue(value) or not value then return RADIAL_X, RADIAL_Y end
    end
    return x * scale / parentScale - centerX, y * scale / parentScale - centerY
end

function ns.CreateWheelRing()
    -- Keep native offsets in UIParent units when the ring scales.
    local anchor = CreateFrame("Frame", nil, UIParent)
    anchor:SetSize(1, 1)
    anchor:SetPoint("CENTER", UIParent, "CENTER", RADIAL_X, RADIAL_Y) -- until fitted
    local ring = CreateFrame("Frame", nil, anchor)
    ring:SetSize(WHEEL_WIDTH, WHEEL_HEIGHT)
    ring:SetPoint("CENTER", anchor, "CENTER")
    ring:SetFrameStrata("DIALOG")
    ring:Hide()

    local wheel = ring:CreateTexture(nil, "OVERLAY", nil, -3)
    wheel:SetPoint("CENTER")
    wheel:SetSize(WHEEL_WIDTH, WHEEL_HEIGHT)
    Atlas(wheel, "gamepad-radial-menu-wheelbg", { 0, 0, 0, 0.6 })

    -- The highlight wedge points outward; the art faces down at rotation 0.
    local highlight = ring:CreateTexture(nil, "OVERLAY", nil, -2)
    highlight:SetSize(169, 165)
    Atlas(highlight, "gamepad-radial-menu-selected", { 1, 0.82, 0, 0.25 })
    highlight:Hide()

    local header = ring:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetShadowOffset(1, -1)
    header:SetPoint("BOTTOM", ring, "TOP", 0, 40)
    header:SetWidth(470)
    header:SetWordWrap(false)
    local headerBar = ring:CreateTexture(nil, "OVERLAY", nil, -2)
    headerBar:SetSize(487, 75)
    headerBar:SetPoint("TOP", header, "BOTTOM", 0, 4)
    Atlas(headerBar, "gamepad-radial-menu-toptext", { 0, 0, 0, 0.65 })
    local groupLabel = ring:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    groupLabel:SetPoint("TOP", header, "BOTTOM", 0, -6)
    groupLabel:SetWidth(360)
    groupLabel:SetWordWrap(false)
    local dotRow = CreateFrame("Frame", nil, ring)
    dotRow:SetSize(1, 15)
    dotRow:SetPoint("TOP", header, "BOTTOM", 0, -33)
    local dots = {}
    local pageLeft = ring:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    local pageRight = ring:CreateFontString(nil, "OVERLAY", "GameFontNormal")

    -- Footer: the picked entry's name and the button prompts.
    local footerBar = ring:CreateTexture(nil, "OVERLAY", nil, -1)
    footerBar:SetSize(570, 151)
    footerBar:SetPoint("CENTER", ring, "BOTTOM", 0, -30)
    Atlas(footerBar, "gamepad-radial-menu-bottomtext", { 0, 0, 0, 0.65 })
    local selected = ring:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    selected:SetShadowOffset(1, -1)
    selected:SetTextColor(unpack(GOLD))
    selected:SetPoint("CENTER", footerBar, "CENTER", 0, 14)
    selected:SetWidth(390)
    selected:SetMaxLines(2)
    local prompts = ring:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    prompts:SetShadowOffset(1, -1)
    prompts:SetPoint("TOP", footerBar, "CENTER", 0, -9)

    local slots = {}
    for index = 1, SLOTS_PER_PAGE do
        local angle = SlotAngle(index)
        local dx, dy = math.cos(angle), math.sin(angle)
        local slot = {}
        slot.dx, slot.dy = dx, dy
        slot.icon = ring:CreateTexture(nil, "OVERLAY", nil, 0)
        slot.icon:SetSize(ICON_SIZE, ICON_SIZE)
        local ix, iy, lx, ly = SlotLayout(dx, dy)
        slot.icon:SetPoint("CENTER", ring, "CENTER", ix, iy)
        local mask = ring:CreateMaskTexture()
        mask:SetAllPoints(slot.icon)
        if HasAtlas("CircleMask") then
            mask:SetAtlas("CircleMask")
        else
            mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        end
        slot.icon:AddMaskTexture(mask)
        slot.label = ring:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        slot.label:SetShadowOffset(1, -1)
        slot.label:SetSize(94, 40)
        slot.label:SetMaxLines(2)
        slot.label:SetPoint("CENTER", ring, "CENTER", lx, ly)
        slots[index] = slot
    end

    local function Fit()
        local width, height = UIParent:GetWidth(), UIParent:GetHeight()
        if width > 0 and height > 0 then
            local scale = math.min(1, width / (2 * FIT_HALF_WIDTH), height / (FIT_TOP + FIT_BOTTOM))
            local maxX = math.max(0, width / 2 - FIT_HALF_WIDTH * scale)
            local minY = FIT_BOTTOM * scale - height / 2
            local maxY = height / 2 - FIT_TOP * scale
            local x, y = RadialCenter()
            ring:SetScale(scale)
            anchor:ClearAllPoints()
            anchor:SetPoint("CENTER", UIParent, "CENTER", math.max(-maxX, math.min(x, maxX)),
                math.max(minY, math.min(y, maxY)))
        end
    end

    local function Pick(x, y)
        local best, bestDot
        for index = 1, SLOTS_PER_PAGE do
            local dot = x * slots[index].dx + y * slots[index].dy
            if not bestDot or dot > bestDot then
                best, bestDot = index, dot
            end
        end
        return best
    end

    local function Highlight(entries, pick, emptyText)
        local slot = pick and slots[pick]
        if slot and entries[pick] then
            highlight:ClearAllPoints()
            highlight:SetPoint("CENTER", ring, "CENTER", slot.dx * SLOT_RADIUS, slot.dy * SLOT_RADIUS)
            highlight:SetRotation(SlotAngle(pick) + math.pi / 2)
            highlight:Show()
            selected:SetText(Title(entries[pick]))
        else
            highlight:Hide()
            selected:SetText(#entries == 0 and emptyText or "")
        end
        -- The picked entry's label turns white, like the native menu.
        for index, other in ipairs(slots) do
            local entry = entries[index]
            if entry then
                other.label:SetTextColor(unpack(entry.disabled and GREY or index == pick and { 1, 1, 1 } or GOLD))
            end
        end
    end

    local function Render(data, position, previous, following, close)
        local page = data.pages[position]
        header:SetText(data.title)
        groupLabel:SetText(page.title .. (page.of > 1 and ("  " .. page.number .. "/" .. page.of) or ""))
        for index, slot in ipairs(slots) do
            local entry = page.entries[index]
            -- Like Blizzard's unset segments, leave just the wheel background.
            slot.icon:SetShown(entry ~= nil)
            slot.label:SetShown(entry ~= nil)
            if entry then
                SetSlotIcon(slot.icon, entry.icon)
                slot.icon:SetDesaturated(entry.disabled == true)
                slot.label:SetText(Title(entry))
            end
        end
        local total = math.min(#data.pages, 9)
        local first = math.max(1, math.min(position - 4, #data.pages - total + 1))
        for _, dot in ipairs(dots) do
            dot:Hide()
        end
        for index = 1, total do
            local dot = dots[index]
            if not dot then
                dot = dotRow:CreateTexture(nil, "OVERLAY")
                dot:SetSize(15, 15)
                dots[index] = dot
            end
            dot:ClearAllPoints()
            dot:SetPoint("CENTER", dotRow, "CENTER", (index - (total + 1) / 2) * 20, 0)
            local lit = first + index - 1 == position
            Atlas(dot, lit and "gamepad-radialgamemenu-cursorbg-neutral"
                or "gamepad-radialgamemenu-cursorbg-inactive", lit and { 1, 1, 1, 1 } or { 0.4, 0.4, 0.4, 1 })
            dot:Show()
        end
        local edge = (total - 1) * 10 + 12
        pageLeft:ClearAllPoints()
        pageLeft:SetPoint("RIGHT", dotRow, "CENTER", -edge, -2)
        pageLeft:SetText(previous or "")
        pageRight:ClearAllPoints()
        pageRight:SetPoint("LEFT", dotRow, "CENTER", edge, -2)
        pageRight:SetText(following or "")
        prompts:SetText((#page.entries > 0 and ns.labels.wheelAim .. "     " or "") .. close)
        Highlight(page.entries, nil, data.emptyText)
    end

    return { frame = ring, fit = Fit, render = Render, highlight = Highlight, pick = Pick }
end
