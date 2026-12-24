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

-- A restricted name may only be passed on to a font string, not tested.
local function UnitLabel(unit)
    local name = UnitName(unit)
    if issecretvalue(name) then return name end
    return name or ""
end

local function Title(entry)
    return entry.title or UnitLabel(entry.unit)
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

-- Party wheels: even shares of the full circle, the first centered at the top
-- and the rest clockwise. The stock wedge only covers an eighth.
local SHARE_RADIUS = 232  -- the wheel art's disc
local SHARE_CENTER = 140  -- portrait, name and health bar
local SHARE_ROW = 4       -- height of one strip of the highlight
local DEAD = { 1, 0.3, 0.3 }

local function ShareAngle(index, count)
    return math.pi / 2 - (index - 1) * 2 * math.pi / count
end

-- Where the horizontal line at y crosses a share of at most half the disc: it
-- lies between the two edge angles and inside the circle.
local function ShareStrip(low, high, y)
    local half = math.sqrt(SHARE_RADIUS * SHARE_RADIUS - y * y)
    local left, right = -half, half
    -- Each edge is a * x + b >= 0.
    for _, edge in ipairs({
        { -math.sin(low), math.cos(low) * y },
        { math.sin(high), -math.cos(high) * y },
    }) do
        local a, b = edge[1], edge[2]
        if a > 1e-6 then
            left = math.max(left, -b / a)
        elseif a < -1e-6 then
            right = math.min(right, -b / a)
        elseif b < -1e-6 then
            return
        end
    end
    if right > left then return left, right end
end

-- The party drawing on ring: show(units) lays the shares out, highlight(pick)
-- fills one. Health is followed while it is visible.
local function CreateShares(ring)
    local frame = CreateFrame("Frame", nil, ring)
    frame:SetAllPoints(ring)
    frame:Hide()

    local strips, dividers, members = {}, {}, {}
    local units, count = {}, 0

    local function Member(index)
        if members[index] then return members[index] end
        local member = {}
        member.icon = frame:CreateTexture(nil, "OVERLAY", nil, 0)
        member.icon:SetSize(48, 48)
        local mask = frame:CreateMaskTexture()
        mask:SetAllPoints(member.icon)
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        member.icon:AddMaskTexture(mask)
        member.name = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        member.name:SetShadowOffset(1, -1)
        member.name:SetSize(120, 16)
        member.name:SetMaxLines(1)
        member.bar = CreateFrame("StatusBar", nil, frame)
        member.bar:SetSize(96, 12)
        member.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
        local empty = member.bar:CreateTexture(nil, "BACKGROUND")
        empty:SetAllPoints()
        empty:SetColorTexture(0.2, 0.05, 0.05, 1)
        member.dead = member.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        member.dead:SetPoint("CENTER")
        member.dead:SetText(ns.labels.wheelDead)
        member.dead:SetTextColor(unpack(DEAD))
        members[index] = member
        return member
    end

    -- Health values go straight to the bar; they may be restricted.
    local function Health(index)
        local member, unit = members[index], units[index] --[[@as string]]
        local exists = UnitExists(unit)
        member.bar:SetShown(exists)
        if not exists then
            -- A member who left: the share stays until the wheel closes.
            member.icon:SetDesaturated(false)
            return
        end
        member.bar:SetMinMaxValues(0, UnitHealthMax(unit))
        member.bar:SetValue(UnitHealth(unit))
        local dead = UnitIsDeadOrGhost(unit)
        if issecretvalue(dead) then dead = false end
        member.dead:SetShown(dead)
        member.icon:SetDesaturated(dead)
        if dead then
            member.bar:SetStatusBarColor(0.4, 0.4, 0.4)
        else
            member.bar:SetStatusBarColor(0.1, 0.8, 0.2)
        end
    end

    frame:SetScript("OnShow", function()
        frame:RegisterEvent("UNIT_HEALTH")
        frame:RegisterEvent("UNIT_MAXHEALTH")
        for index = 1, count do Health(index) end
    end)
    frame:SetScript("OnHide", function()
        frame:UnregisterEvent("UNIT_HEALTH")
        frame:UnregisterEvent("UNIT_MAXHEALTH")
    end)
    frame:SetScript("OnEvent", function(_, _, changed)
        for index = 1, count do
            if units[index] == changed then Health(index) end
        end
    end)

    local function Show(shares)
        count = #shares
        for index = 1, math.max(count, #members) do
            local entry = shares[index]
            units[index] = entry and entry.unit
            local member = entry and Member(index) or members[index]
            member.icon:SetShown(entry ~= nil)
            member.name:SetShown(entry ~= nil)
            member.bar:SetShown(entry ~= nil)
            if entry then
                local angle = ShareAngle(index, count)
                local x, y = math.cos(angle) * SHARE_CENTER, math.sin(angle) * SHARE_CENTER
                member.icon:ClearAllPoints()
                member.icon:SetPoint("CENTER", ring, "CENTER", x, y + 22)
                member.name:ClearAllPoints()
                member.name:SetPoint("CENTER", ring, "CENTER", x, y - 12)
                member.bar:ClearAllPoints()
                member.bar:SetPoint("CENTER", ring, "CENTER", x, y - 30)
                SetPortraitTexture(member.icon, entry.unit)
                member.name:SetText(UnitLabel(entry.unit))
                Health(index)
            end
        end
        -- One divider on each share's clockwise edge.
        for index = 1, math.max(count, #dividers) do
            local line = dividers[index]
            if not line then
                line = frame:CreateLine(nil, "OVERLAY", nil, -1)
                line:SetThickness(3)
                line:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.6)
                dividers[index] = line
            end
            line:SetShown(index <= count)
            if index <= count then
                local angle = ShareAngle(index, count) - math.pi / count
                line:SetStartPoint("CENTER", ring, math.cos(angle) * 40, math.sin(angle) * 40)
                line:SetEndPoint("CENTER", ring, math.cos(angle) * SHARE_RADIUS, math.sin(angle) * SHARE_RADIUS)
            end
        end
        frame:Show()
    end

    local function Highlight(pick)
        local middle = pick and ShareAngle(pick, count)
        local used = 0
        if pick then
            for y = -SHARE_RADIUS + SHARE_ROW / 2, SHARE_RADIUS, SHARE_ROW do
                local left, right = ShareStrip(middle - math.pi / count, middle + math.pi / count, y)
                if left then
                    used = used + 1
                    local strip = strips[used]
                    if not strip then
                        strip = frame:CreateTexture(nil, "OVERLAY", nil, -2)
                        strip:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.25)
                        strips[used] = strip
                    end
                    strip:SetSize(right - left, SHARE_ROW)
                    strip:ClearAllPoints()
                    strip:SetPoint("CENTER", ring, "CENTER", (left + right) / 2, y)
                    strip:Show()
                end
            end
        end
        for index = used + 1, #strips do strips[index]:Hide() end
        for index = 1, count do
            members[index].name:SetTextColor(unpack(index == pick and { 1, 1, 1 } or GOLD))
        end
    end

    return { frame = frame, show = Show, highlight = Highlight }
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

    local shares  -- built with the first party wheel
    local sharing = false

    local function Highlight(entries, pick, emptyText)
        if sharing then
            shares.highlight(pick)
            selected:SetText(pick and Title(entries[pick]) or "")
            return
        end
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

    -- One page of even shares: no slots, dots or page prompts.
    local function Party(data, entries, spellName, close)
        shares = shares or CreateShares(ring)
        sharing = true
        highlight:Hide()
        for _, slot in ipairs(slots) do
            slot.icon:Hide()
            slot.label:Hide()
        end
        for _, dot in ipairs(dots) do
            dot:Hide()
        end
        pageLeft:SetText("")
        pageRight:SetText("")
        header:SetText(data.title)
        groupLabel:SetText(spellName or "")
        prompts:SetText(ns.labels.wheelAim .. "     " .. close)
        shares.show(entries)
        Highlight(entries, nil)
    end

    local function Render(data, position, previous, following, close)
        if sharing then
            sharing = false
            shares.frame:Hide()
        end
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

    return { frame = ring, fit = Fit, render = Render, party = Party, highlight = Highlight, pick = Pick }
end
