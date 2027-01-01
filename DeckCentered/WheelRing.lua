-- Adapted from ImprovedForever_Wheel 0.13.4, Ring.lua (markg).
-- See IMPROVEDFOREVER-MIT.txt and DEVELOPMENT.md for source lineage.
local _, ns = ...

-- Measured from GamepadRadial with /if probe.
local WHEEL_WIDTH, WHEEL_HEIGHT = 540, 541
-- GamepadRadial.xml: frame center +312 right, Background +10 up. Used when the
-- live wheel cannot be read.
local RADIAL_X, RADIAL_Y = 312, 10
-- The fit reserves room for more than the artwork: the header, the labels and a
-- margin below.
local FIT_HALF_WIDTH, FIT_TOP, FIT_BOTTOM = 295, 350, 385
local SLOT_RADIUS = 150  -- highlight wedge
local ICON_SIZE = 38     -- as the native menu's (texture) icons
local SLOTS_PER_PAGE = 8
-- The party wheel's spell, drawn as a round button of Forever's gamepad action
-- bar (Blizzard_GamepadActionBars): a 38 button, its icon masked 3 inside, the
-- rim over the whole button.
local SPELL_SIZE = 47.5  -- the button, for a visible icon of 40
local SPELL_INSET = SPELL_SIZE * 3 / 38
local SPELL_RIM = "gamepad-actionbar-circleslot-border-normal"
local SPELL_GAP = 2      -- between the button and the name
local NAME_HEIGHT, NAME_MAX = 28, 32  -- two lines, and the most that fits the hub
local GOLD = { 1, 0.82, 0 }
local GREY = { 0.5, 0.5, 0.5 }  -- disabled, as the native menu's labels
local DISABLED_ATLAS = "gamepad-radial-menu-disabled"  -- and its wedge under a segment
local EMPTY_ICON = 134400  -- the question mark, for a worn slot emptied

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

-- One of GamepadRadial's shoulder prompts: a 26 frame with the input's icon,
-- or its name where there is none.
local function CreatePrompt(ring)
    local frame = CreateFrame("Frame", nil, ring)
    frame:SetSize(26, 26)
    local icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("CENTER")
    local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("CENTER")
    local function Set(glyph)
        local art = type(glyph) == "table"
        if art then
            icon:SetAtlas(glyph.atlas)
            icon:SetSize(glyph.size, glyph.size)
        end
        icon:SetShown(art)
        text:SetText(not art and glyph or "")
    end
    return { frame = frame, set = Set }
end

-- One of the game radial's sounds, unless the player switched them off. Both
-- are asked each time: the switch also works in combat.
local function Sound(name)
    local kit = SOUNDKIT and SOUNDKIT["GAMEPAD_RADIAL_MENU_" .. name]
    local saved = DeckCenteredDB and DeckCenteredDB.quickWheel
    if kit and not (type(saved) == "table" and saved.sounds == false) then PlaySound(kit) end
end

local function HasAtlas(atlas)
    return C_Texture.GetAtlasInfo(atlas) ~= nil
end

local function CircleMask(mask)
    if HasAtlas("CircleMask") then
        mask:SetAtlas("CircleMask")
    else
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    end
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
-- and the rest clockwise. The stock wedge only covers an eighth, and the stock
-- ring has a spoke every 45 degrees with plain art between them. So a party
-- ring is that atlas again in sectors: each divider shows a stock spoke turned
-- into place, and between the spokes only plain art, turned and mirrored so
-- that neighbouring edges show matching art, as far as the stock ring repeats
-- every 45 degrees.
local RING_ATLAS = "gamepad-radial-menu-wheelbg"
local SPOKE_HALF = 13     -- degrees each side of a spoke, its bevels included
local PLAIN_HALF = 22.5 - SPOKE_HALF  -- plain art each side of a stock middle
local CUT_INNER = 50      -- inside the open hub
local CUT_OUTER = 258     -- past the rim, so a sector's chord never cuts it
-- Every compartment of the ring art has a thin inner border: 73 to 78.5 from
-- the center, 223.75 to 228.75, and 3.75 to 9 off a divider. The fill ends
-- inside it.
local FILL_INNER, FILL_OUTER, FILL_GAP = 78.5, 224, 9.25
local SHARE_CENTER = 150  -- portrait and name, mid depth
local SHARE_ROW = 2       -- height of one strip of the plain ring's band
local DEAD_COLOR = { 1, 0.3, 0.3 }
local LEVELS = 25         -- fill steps of a share's health, 4% each
local FILL_ALPHA = 0.75   -- lets the ring art show through
local GREEN = { r = 0.1, g = 0.8, b = 0.2 }  -- when the class is withheld
-- Soft-edged pictures from tools/wheel-art.lua, which reads these numbers.
local ART = "Interface\\AddOns\\DeckCentered\\Art\\party-"
local ART_SIZE = 512      -- a share picture, pixels and units
local CIRCLE_SIZE = 256   -- the circle mask's picture, pixels
local CIRCLE_RADIUS = 126 -- its circle, pixels
-- The stock highlight of one of eight slots, which lights that inner border.
-- Its art points down, 45 degrees wide, its middle SLOT_RADIUS from the center.
local LIT_ATLAS = "gamepad-radial-menu-selected"
local LIT_WIDTH, LIT_HEIGHT = 169, 165
local LIT_HALF = 22.5     -- degrees from the art's middle to its dividers
local LIT_CUT = 13        -- and to where a side, with its corners, is cut off

local function ShareAngle(index, count)
    return math.pi / 2 - (index - 1) * 2 * math.pi / count
end

-- One row of an area around the open hub, using the pool's textures from
-- "used" on. No stock art or circle mask has these shapes.
local function Row(owner, ring, pool, used, left, right, y, inner, sublevel, color)
    local pieces = { { left, right } }
    if math.abs(y) < inner then
        local hole = math.sqrt(inner * inner - y * y)
        pieces = { { left, math.min(right, -hole) }, { math.max(left, hole), right } }
    end
    for _, piece in ipairs(pieces) do
        local width = piece[2] - piece[1]
        if width > 0 then
            used = used + 1
            local strip = pool[used]
            if not strip then
                strip = owner:CreateTexture(nil, "OVERLAY", nil, sublevel)
                strip:SetColorTexture(unpack(color))
                pool[used] = strip
            end
            strip:SetSize(width, SHARE_ROW)
            strip:ClearAllPoints()
            strip:SetPoint("CENTER", ring, "CENTER", (piece[1] + piece[2]) / 2, y)
            strip:Show()
        end
    end
    return used
end

-- A point of the ring, degrees clockwise from the top.
local function Point(degrees, radius)
    local angle = math.rad(90 - degrees)
    return math.cos(angle) * radius, math.sin(angle) * radius
end

-- Fills "length" degrees from art between two angles: once from "from" to
-- "to", then "turns" times partly back and there again, so that neighbouring
-- legs show the same art. Each leg is as long as the art it shows.
local function Walk(length, from, to, leg)
    local span = math.abs(to - from)
    local turns = math.ceil((length / span - 1) / 2)
    local back = turns > 0 and (length - span) / (2 * turns) or 0
    local turn = to + (from < to and -back or back)
    leg(from, to)
    for _ = 1, turns do
        leg(to, turn)
        leg(turn, to)
    end
end

-- The sectors for count shares: { from, to, the stock art's from, its to }.
local function Sectors(count)
    local sectors, share = {}, 360 / count
    for index = 1, count do
        local divider = (index - 0.5) * share
        local spoke = math.floor(divider / 45) * 45 + 22.5
        sectors[#sectors + 1] = { divider - SPOKE_HALF, divider + SPOKE_HALF,
            spoke - SPOKE_HALF, spoke + SPOKE_HALF }
        -- Up to the next spoke, the plain art around the nearest stock middle.
        local from, length = divider + SPOKE_HALF, share - 2 * SPOKE_HALF
        local middle = math.floor((from + length / 2) / 45 + 0.5) * 45
        Walk(length, middle - PLAIN_HALF, middle + PLAIN_HALF, function(artFrom, artTo)
            local to = from + math.abs(artTo - artFrom)
            sectors[#sectors + 1] = { from, to, artFrom, artTo }
            from = to
        end)
    end
    return sectors
end

-- Moves one corner of a ring-sized, centered texture to x, y. Vertices: 1
-- upper left, 2 lower left, 3 upper and 4 lower right.
local function Place(texture, vertex, x, y)
    texture:SetVertexOffset(vertex, x - (vertex <= 2 and -1 or 1) * WHEEL_WIDTH / 2,
        y - (vertex % 2 == 1 and 1 or -1) * WHEEL_HEIGHT / 2)
end

-- One textured quad: the art between two of its radii, moved between two of
-- the ring's.
local function Cut(texture, info, sector)
    local coords = {}
    for vertex = 1, 4 do
        local edge = vertex % 2 == 1 and 1 or 2
        local radius = vertex <= 2 and CUT_INNER or CUT_OUTER
        Place(texture, vertex, Point(sector[edge], radius))
        local artX, artY = Point(sector[edge + 2], radius)
        coords[2 * vertex - 1] = info.leftTexCoord
            + (0.5 + artX / WHEEL_WIDTH) * (info.rightTexCoord - info.leftTexCoord)
        coords[2 * vertex] = info.topTexCoord
            + (0.5 - artY / WHEEL_HEIGHT) * (info.bottomTexCoord - info.topTexCoord)
    end
    texture:SetTexCoord(unpack(coords))
end

-- The party ring, on ring itself at the stock wheel's level.
local function CreatePartyRing(ring)
    local sectors, band, lines = {}, {}, {}
    local shown, laid = {}, nil

    local function FromArt(info, count)
        for index, sector in ipairs(Sectors(count)) do
            local texture = sectors[index]
            if not texture then
                texture = ring:CreateTexture(nil, "OVERLAY", nil, -3)
                texture:SetTexture(info.file or info.filename)
                texture:SetSize(WHEEL_WIDTH, WHEEL_HEIGHT)
                texture:SetPoint("CENTER", ring, "CENTER")
                -- Snapping moves shared edges apart.
                texture:SetSnapToPixelGrid(false)
                texture:SetTexelSnappingBias(0)
                sectors[index] = texture
            end
            Cut(texture, info, sector)
            shown[#shown + 1] = texture
        end
    end

    -- Without the atlas: a dark band and a line per divider.
    local function Plain(count)
        local used = 0
        for y = -FILL_OUTER + SHARE_ROW / 2, FILL_OUTER, SHARE_ROW do
            local half = math.sqrt(FILL_OUTER * FILL_OUTER - y * y)
            used = Row(ring, ring, band, used, -half, half, y, FILL_INNER, -3, { 0, 0, 0, 0.6 })
        end
        for index = 1, used do shown[#shown + 1] = band[index] end
        for index = 1, count do
            local line = lines[index]
            if not line then
                line = ring:CreateLine(nil, "OVERLAY", nil, -2)
                line:SetThickness(6)
                line:SetColorTexture(0.38, 0.34, 0.26, 1)
                lines[index] = line
            end
            local degrees = (index - 0.5) * 360 / count
            line:SetStartPoint("CENTER", ring, Point(degrees, FILL_INNER))
            line:SetEndPoint("CENTER", ring, Point(degrees, FILL_OUTER))
            shown[#shown + 1] = line
        end
    end

    local function Hide()
        for _, region in ipairs(shown) do region:Hide() end
    end

    local function Show(count)
        if count ~= laid then
            Hide()
            shown, laid = {}, count
            local info = C_Texture.GetAtlasInfo(RING_ATLAS)
            if info and (info.file or info.filename) then FromArt(info, count) else Plain(count) end
        end
        for _, region in ipairs(shown) do region:Show() end
    end

    return { show = Show, hide = Hide }
end

-- A share picture over the ring.
local function Picture(frame)
    local texture = frame:CreateTexture(nil, "OVERLAY")
    texture:SetSize(ART_SIZE, ART_SIZE)
    texture:SetPoint("CENTER", frame, "CENTER")
    -- Snapping would move it off the ring art and its mask.
    texture:SetSnapToPixelGrid(false)
    texture:SetTexelSnappingBias(0)
    return texture
end

-- How far out a share's fill reaches at a level. The full level's circle lies
-- past the rim, whose soft edge the picture already has.
local function Reach(level)
    if level == LEVELS then return FILL_OUTER + 2 end
    return FILL_INNER + (FILL_OUTER - FILL_INNER) * level / LEVELS
end

-- Where each status bar below starts, the side of the circle its fill ends on,
-- and how it fills to get there.
local SIDES = {
    { start = "LEFT", edge = "RIGHT", orientation = "HORIZONTAL", reverse = false },
    { start = "RIGHT", edge = "LEFT", orientation = "HORIZONTAL", reverse = true },
    { start = "BOTTOM", edge = "TOP", orientation = "VERTICAL", reverse = false },
    { start = "TOP", edge = "BOTTOM", orientation = "VERTICAL", reverse = true },
}

-- A share's fill: one picture, cut by a circle as far out as the health
-- reaches. Health may be restricted, so no script can size that circle. Four
-- unseen status bars hold the reach, one out from the center on each side, and
-- the circle's sides are anchored to the ends of their fills, so the game sizes
-- it. ControllerForever's party wheel moves its health edge this way.
local function Fill(frame)
    local texture = Picture(frame)
    local mask = frame:CreateMaskTexture()
    mask:SetTexture(ART .. "circle.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    texture:AddMaskTexture(mask)
    local longest = Reach(LEVELS)
    local length = longest * CIRCLE_SIZE / 2 / CIRCLE_RADIUS  -- half the widest circle
    local bars = {}
    for index, side in ipairs(SIDES) do
        local horizontal = side.orientation == "HORIZONTAL"
        local bar = CreateFrame("StatusBar", nil, frame)
        bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        bar:SetOrientation(side.orientation)
        bar:SetReverseFill(side.reverse)
        bar:SetPoint(side.start, frame, "CENTER")
        bar:SetSize(horizontal and length or 1, horizontal and 1 or length)
        bar:SetMinMaxValues(0, longest)
        bar:SetAlpha(0)
        mask:SetPoint(side.edge, bar:GetStatusBarTexture(), side.edge)
        bars[index] = bar
    end
    return texture, bars
end

-- The pieces of the lit art around share "index": { edge, edge, turn, art,
-- way }. An edge is its distance from the art's middle at the art's top and
-- bottom; the art's angle "art" lies at the ring's angle "turn", both in
-- degrees, and "way" is -1 as drawn or 1 mirrored.
local function LitPieces(index, count)
    local center, half = (index - 1) * 360 / count, 180 / count
    local top = SLOT_RADIUS - LIT_HEIGHT / 2
    local function Ray(degrees)
        local slope = math.tan(math.rad(degrees))
        return { top * slope, (top + LIT_HEIGHT) * slope }
    end
    local right, left = { LIT_WIDTH / 2, LIT_WIDTH / 2 }, { -LIT_WIDTH / 2, -LIT_WIDTH / 2 }
    -- Each side of the art goes to its divider; between them the rim and hub
    -- arcs are walked to and fro.
    local pieces = { { Ray(LIT_CUT), right, center - half, LIT_HALF, -1 },
        { Ray(-LIT_CUT), left, center + half, -LIT_HALF, -1 } }
    local from = center - half + LIT_HALF - LIT_CUT
    Walk(2 * (half - LIT_HALF + LIT_CUT), LIT_CUT, -LIT_CUT, function(artFrom, artTo)
        pieces[#pieces + 1] = { Ray(artFrom), Ray(artTo), from, artFrom, artTo > artFrom and 1 or -1 }
        from = from + math.abs(artTo - artFrom)
    end)
    return pieces
end

local function CutLit(texture, info, piece)
    local top = SLOT_RADIUS - LIT_HEIGHT / 2
    local function Turned(edge)  -- the ring's angle of an edge's top
        return piece[3] + piece[5] * (math.deg(math.atan2(edge[1], top)) - piece[4])
    end
    local first, second = piece[1], piece[2]
    if Turned(first) > Turned(second) then first, second = second, first end
    local coords = {}
    for vertex = 1, 4 do
        local low = vertex > 2 and 1 or 0
        local x = (vertex % 2 == 1 and first or second)[low + 1]
        local y = low * LIT_HEIGHT
        local radius = math.sqrt(x * x + (top + y) * (top + y))
        local art = math.deg(math.atan2(x, top + y))
        Place(texture, vertex, Point(piece[3] + piece[5] * (art - piece[4]), radius))
        coords[2 * vertex - 1] = info.leftTexCoord
            + (0.5 + x / LIT_WIDTH) * (info.rightTexCoord - info.leftTexCoord)
        coords[2 * vertex] = info.topTexCoord + low * (info.bottomTexCoord - info.topTexCoord)
    end
    texture:SetTexCoord(unpack(coords))
end

-- Lights the aimed share's inner border with the stock highlight, on frame.
-- Where its art does not load, gold lines along the share's sides.
local function CreateLitBorder(frame, ring)
    local pieces, lines = {}, {}
    -- The highlight is also tinted inside. This mask, everything but the
    -- aimed share, keeps the tint off the fill and the missing health.
    local around = frame:CreateMaskTexture()
    around:SetSize(ART_SIZE, ART_SIZE)
    around:SetPoint("CENTER", ring, "CENTER")

    -- False when a picture did not load.
    local function FromArt(info, pick, count)
        if not around:SetTexture(ART .. "around-" .. count .. ".tga",
                "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") then
            return false
        end
        around:SetRotation(-(pick - 1) * 2 * math.pi / count)
        local cuts = LitPieces(pick, count)
        for index, piece in ipairs(cuts) do
            local texture = pieces[index]
            if not texture then
                texture = frame:CreateTexture(nil, "OVERLAY")
                texture:SetSize(WHEEL_WIDTH, WHEEL_HEIGHT)
                texture:SetPoint("CENTER", ring, "CENTER")
                texture:SetSnapToPixelGrid(false)
                texture:SetTexelSnappingBias(0)
                texture:AddMaskTexture(around)
                pieces[index] = texture
            end
            if not texture:SetTexture(info.file or info.filename) then return false end
            CutLit(texture, info, piece)
            texture:Show()
        end
        return true
    end

    local function Sides(pick, count)
        for index, side in ipairs({ -1, 1 }) do
            local line = lines[index]
            if not line then
                line = frame:CreateLine(nil, "OVERLAY")
                line:SetThickness(5)
                line:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
                lines[index] = line
            end
            local function End(radius)
                local half = 180 / count - math.deg(math.asin((FILL_GAP - 2.5) / radius))
                return Point((pick - 1) * 360 / count + side * half, radius)
            end
            line:SetStartPoint("CENTER", ring, End(FILL_INNER))
            line:SetEndPoint("CENTER", ring, End(FILL_OUTER))
            line:Show()
        end
    end

    local function HidePieces()
        for _, texture in ipairs(pieces) do texture:Hide() end
    end

    local function Show(pick, count)
        HidePieces()
        for _, line in ipairs(lines) do line:Hide() end
        if not pick then return end
        local info = C_Texture.GetAtlasInfo(LIT_ATLAS)
        if not (info and (info.file or info.filename) and FromArt(info, pick, count)) then
            HidePieces()  -- those shown before one failed
            Sides(pick, count)
        end
    end

    return Show
end

-- The health percentage's level, as how far out its fill reaches. Level 1
-- also covers anything lower, and only full health reaches the last.
local function Curve()
    local curve = C_CurveUtil.CreateCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    curve:AddPoint(0, Reach(1))
    for level = 2, LEVELS do
        curve:AddPoint(level / LEVELS, Reach(level))
    end
    return curve
end

local function ClassColor(unit)
    local _, class = UnitClass(unit)
    if issecretvalue(class) or not class then return GREEN end
    return C_ClassColor.GetClassColor(class) or GREEN
end

-- The party drawing on ring: show(units) lays the shares out, grey(index,
-- gone) marks one out of reach and highlight(pick) lights one's border. Health
-- is followed while it is visible.
local function CreateShares(ring)
    local frame = CreateFrame("Frame", nil, ring)
    frame:SetAllPoints(ring)
    frame:Hide()
    -- From back to front, all in one draw layer: the ring art, the lit border
    -- on frame itself, the fill, then portraits and text.
    local base = ring:GetFrameLevel()
    frame:SetFrameLevel(base + 1)
    local top = CreateFrame("Frame", nil, frame)
    top:SetAllPoints(ring)
    top:SetFrameLevel(base + 3)

    local members = {}
    local lit = CreateLitBorder(frame, ring)
    local units, count, laid = {}, 0, nil
    local art = CreatePartyRing(ring)
    local curve = Curve()

    local function Member(index)
        if members[index] then return members[index] end
        local member = {}
        member.icon = top:CreateTexture(nil, "OVERLAY", nil, 0)
        member.icon:SetSize(48, 48)
        local mask = top:CreateMaskTexture()
        mask:SetAllPoints(member.icon)
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        member.icon:AddMaskTexture(mask)
        member.name = top:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        local font, size = member.name:GetFont()
        member.name:SetFont(font --[[@as string]], size, "OUTLINE")
        member.name:SetTextColor(1, 1, 1)
        member.name:SetSize(120, 16)
        member.name:SetMaxLines(1)
        member.fill = CreateFrame("Frame", nil, frame)
        member.fill:SetAllPoints(ring)
        member.fill:SetFrameLevel(base + 2)
        member.picture, member.bars = Fill(member.fill)
        member.dead = top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        member.dead:SetPoint("CENTER", member.icon)
        -- The game's word.
        member.dead:SetText(DEAD or ns.labels.wheelDead)
        member.dead:SetTextColor(unpack(DEAD_COLOR))
        members[index] = member
        return member
    end

    -- Health may be restricted: the curve result goes straight to the bars.
    local function Health(index)
        local member, unit = members[index], units[index] --[[@as string]]
        local exists = UnitExists(unit)
        local dead = exists and UnitIsDeadOrGhost(unit)
        if issecretvalue(dead) then dead = false end
        -- A member who left: the share stays, empty, until the wheel closes.
        member.fill:SetShown(exists and not dead)
        member.dead:SetShown(dead)
        member.icon:SetDesaturated(dead or member.gone)
        if not exists or dead then return end
        local reach = UnitHealthPercent(unit, true, curve)
        for _, bar in ipairs(member.bars) do bar:SetValue(reach) end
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

    -- Geometry depends only on the number of shares.
    local function Lay()
        for index = 1, count do
            local member = Member(index)
            local angle = ShareAngle(index, count)
            local x, y = math.cos(angle) * SHARE_CENTER, math.sin(angle) * SHARE_CENTER
            member.icon:ClearAllPoints()
            member.icon:SetPoint("CENTER", ring, "CENTER", x, y + 10)
            member.name:ClearAllPoints()
            member.name:SetPoint("CENTER", ring, "CENTER", x, y - 24)
            -- The picture shows the top share; turn it clockwise.
            member.picture:SetTexture(ART .. "share-" .. count .. ".tga")
            member.picture:SetRotation(-(index - 1) * 2 * math.pi / count)
        end
    end

    -- The fill and name; a member out of reach is grey, like a disabled entry.
    local function Color(member, unit)
        if member.gone then
            member.picture:SetVertexColor(GREY[1], GREY[2], GREY[3], FILL_ALPHA)
            member.name:SetTextColor(unpack(GREY))
        else
            local color = ClassColor(unit)
            member.picture:SetVertexColor(color.r, color.g, color.b, FILL_ALPHA)
            member.name:SetTextColor(1, 1, 1)
        end
    end

    local function Grey(index, gone)
        members[index].gone = gone
        Color(members[index], units[index])
        Health(index)
    end

    local function Show(shares)
        count = #shares
        if count ~= laid then
            Lay()
            laid = count
        end
        for index = 1, math.max(count, #members) do
            local entry = shares[index]
            units[index] = entry and entry.unit
            local member = members[index]
            member.icon:SetShown(entry ~= nil)
            member.name:SetShown(entry ~= nil)
            if entry then
                member.gone = entry.disabled
                Color(member, entry.unit)
                SetPortraitTexture(member.icon, entry.unit)
                member.name:SetText(UnitLabel(entry.unit))
                Health(index)
            else
                member.fill:Hide()
                member.dead:Hide()
            end
        end
        art.show(count)
        frame:Show()
    end

    local function Highlight(pick)
        lit(pick, count)
    end

    local function Hide()
        frame:Hide()
        art.hide()
    end

    return { show = Show, hide = Hide, highlight = Highlight, grey = Grey }
end

-- What a call answers, unless it fails or the game withholds it.
local function Ask(call, ...)
    local ok, first, second, third = pcall(call, ...)
    if not ok or issecretvalue(first) or issecretvalue(second) or issecretvalue(third) then return end
    return first, second, third
end

-- The count and cooldown of bag items over their icons, and what each worn
-- slot holds, followed while drawn. Its frames are ordinary ones, so this works
-- in combat. recolor redraws the labels' colors.
local function CreateDetails(ring, slots, recolor)
    local frame = CreateFrame("Frame", nil, ring)
    frame:SetAllPoints(ring)
    frame:Hide()
    -- The counts lie above the cooldown's shade.
    local top = CreateFrame("Frame", nil, frame)
    top:SetAllPoints(ring)
    top:SetFrameLevel(frame:GetFrameLevel() + 3)
    local cooldowns, counts, entries = {}, {}, {}
    for index, slot in ipairs(slots) do
        local cooldown = CreateFrame("Cooldown", nil, frame, "CooldownFrameTemplate")
        cooldown:SetAllPoints(slot.icon)
        -- As round as the icon.
        cooldown:SetSwipeTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", 0, 0, 0, 0.7)
        cooldown:SetUseCircularEdge(true)
        cooldowns[index] = cooldown
        counts[index] = top:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        counts[index]:SetPoint("BOTTOMRIGHT", slot.icon, "BOTTOMRIGHT", 4, -4)
    end

    local function Update()
        for index, slot in ipairs(slots) do
            local entry, cooldown = entries[index], cooldowns[index]
            local itemID = entry and entry.itemID
            local count, start, duration, enable
            if entry and entry.worn then
                -- A pick uses whatever the slot holds, so draw that.
                local held, name, icon, usable = ns.WornItem(entry.worn)
                SetSlotIcon(slot.icon, icon or EMPTY_ICON)
                slot.label:SetText(name or "")
                slot.gone = not (held and usable)
                slot.icon:SetDesaturated(slot.gone)
                start, duration, enable = Ask(GetInventoryItemCooldown, "player", entry.worn)
            elseif itemID then
                -- With charges, as the action bars count.
                count = Ask(C_Item.GetItemCount, itemID, false, true)
                start, duration, enable = Ask(C_Container.GetItemCooldown, itemID)
                -- One that has run out keeps its slot and its action.
                slot.icon:SetDesaturated(entry.disabled == true or count == 0)
            end
            counts[index]:SetText(count and tostring(count) or "")
            if not (start and duration and start > 0 and duration > 0 and enable ~= 0
                and pcall(cooldown.SetCooldown, cooldown, start, duration)) then
                cooldown:Clear()
            end
        end
        recolor()
    end

    frame:SetScript("OnShow", function()
        frame:RegisterEvent("BAG_UPDATE_DELAYED")
        frame:RegisterEvent("BAG_UPDATE_COOLDOWN")
        frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    end)
    frame:SetScript("OnHide", function()
        frame:UnregisterEvent("BAG_UPDATE_DELAYED")
        frame:UnregisterEvent("BAG_UPDATE_COOLDOWN")
        frame:UnregisterEvent("PLAYER_EQUIPMENT_CHANGED")
    end)
    frame:SetScript("OnEvent", Update)

    local function Show(shown)
        entries = shown
        frame:Show()
        Update()
    end
    return { show = Show, hide = function() frame:Hide() end }
end

local function HasItem(entries)
    for _, entry in pairs(entries) do
        if entry.itemID or entry.worn then return true end
    end
    return false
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
    -- The place last marked and the page last drawn, kept across redraws so
    -- that a redraw does not sound again.
    local marked, drawnData, drawnPage
    ring:SetScript("OnShow", function() Sound("OPEN") end)
    ring:SetScript("OnHide", function() Sound("CLOSE") end)

    local wheel = ring:CreateTexture(nil, "OVERLAY", nil, -3)
    wheel:SetPoint("CENTER")
    wheel:SetSize(WHEEL_WIDTH, WHEEL_HEIGHT)
    Atlas(wheel, RING_ATLAS, { 0, 0, 0, 0.6 })

    -- The highlight wedge points outward; the art faces down at rotation 0.
    local highlight = ring:CreateTexture(nil, "OVERLAY", nil, -2)
    highlight:SetSize(169, 165)
    Atlas(highlight, "gamepad-radial-menu-selected", { 1, 0.82, 0, 0.25 })
    highlight:Hide()

    -- The block above the ring, placed as GamepadRadial's. Its HeaderText sits
    -- 25 above the radial's frame (590 high), whose art is 10 up: 310 above the
    -- art's middle.
    local header = ring:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetTextColor(1, 1, 1)
    header:SetShadowOffset(1, -1)
    header:SetPoint("BOTTOM", ring, "CENTER", 0, 310)
    header:SetWidth(470)
    header:SetWordWrap(false)
    local headerBar = ring:CreateTexture(nil, "OVERLAY", nil, -2)
    headerBar:SetSize(487, 75)
    headerBar:SetPoint("TOP", header, "BOTTOM", 0, 4)
    Atlas(headerBar, "gamepad-radial-menu-toptext", { 0, 0, 0, 0.65 })
    local dotRow = CreateFrame("Frame", nil, ring)
    dotRow:SetSize(1, 15)
    dotRow:SetPoint("TOP", header, "BOTTOM", 0, -24)
    local dots = {}
    local pageLeft, pageRight = CreatePrompt(ring), CreatePrompt(ring)

    -- The message of a wheel without entries, in the open hub.
    local empty = ring:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    empty:SetShadowOffset(1, -1)
    empty:SetPoint("CENTER", ring, "CENTER")
    empty:SetWidth(120)
    empty:SetMaxLines(3)

    -- The spell a party wheel casts, in the open hub: all within 73 units of
    -- the center. LayHub places the icon and name.
    local spellIcon = ring:CreateTexture(nil, "OVERLAY", nil, 0)
    spellIcon:SetSize(SPELL_SIZE, SPELL_SIZE)
    local spellMask = ring:CreateMaskTexture()
    spellMask:SetPoint("TOPLEFT", spellIcon, "TOPLEFT", SPELL_INSET, -SPELL_INSET)
    spellMask:SetPoint("BOTTOMRIGHT", spellIcon, "BOTTOMRIGHT", -SPELL_INSET, SPELL_INSET)
    CircleMask(spellMask)
    spellIcon:AddMaskTexture(spellMask)
    local spellRim = ring:CreateTexture(nil, "OVERLAY", nil, 1)
    spellRim:SetAllPoints(spellIcon)
    Atlas(spellRim, SPELL_RIM)
    local spellName = ring:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    spellName:SetShadowOffset(1, -1)
    spellName:SetWidth(120)
    spellName:SetMaxLines(2)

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
        CircleMask(mask)
        slot.icon:AddMaskTexture(mask)
        -- Under a disabled entry, placed and turned as the highlight, above it
        -- and below the icon, as GamepadRadial layers them.
        slot.off = ring:CreateTexture(nil, "OVERLAY", nil, -1)
        slot.off:SetPoint("CENTER", ring, "CENTER", dx * SLOT_RADIUS, dy * SLOT_RADIUS)
        slot.off:SetRotation(angle + math.pi / 2)
        if HasAtlas(DISABLED_ATLAS) then slot.off:SetAtlas(DISABLED_ATLAS, true) end
        slot.off:Hide()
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

    -- The page's title, dots and shoulder prompts, only with pages to turn.
    local function ShowTop(shown)
        for _, region in ipairs({ header, headerBar, dotRow, pageLeft.frame, pageRight.frame }) do
            region:SetShown(shown)
        end
    end

    -- Centers the icon and name together, or whichever of the two there is.
    local laidHub
    local function LayHub(icon, name)
        local height = 0
        if name then
            height = spellName:GetStringHeight()
            if issecretvalue(height) or type(height) ~= "number" or not (height > 0 and height <= NAME_MAX) then
                height = NAME_HEIGHT
            end
        end
        local above = icon and SPELL_SIZE + (name and SPELL_GAP or 0) or 0
        local top = (above + height) / 2
        local key = above .. ":" .. height
        if key == laidHub then return end
        laidHub = key
        spellIcon:ClearAllPoints()
        spellIcon:SetPoint("CENTER", ring, "CENTER", 0, top - SPELL_SIZE / 2)
        spellName:ClearAllPoints()
        spellName:SetPoint("TOP", ring, "CENTER", 0, top - above)
    end

    local shares  -- built with the first party wheel
    local sharing = false
    local details  -- built with the first page of bag items

    -- The picked entry's label turns white, like the native menu.
    local drawn, picked = {}, nil
    local function Recolor()
        for index, slot in ipairs(slots) do
            local entry = drawn[index]
            if entry then
                slot.label:SetTextColor(unpack((entry.disabled or slot.gone) and GREY
                    or index == picked and { 1, 1, 1 } or GOLD))
            end
        end
    end

    local function Draw(entries, pick, emptyText)
        -- A page of fixed slots may have gaps, so "#" cannot tell.
        empty:SetText(next(entries) == nil and emptyText or "")
        if sharing then
            shares.highlight(pick)
            return
        end
        local slot = pick and slots[pick]
        if slot and entries[pick] then
            highlight:ClearAllPoints()
            highlight:SetPoint("CENTER", ring, "CENTER", slot.dx * SLOT_RADIUS, slot.dy * SLOT_RADIUS)
            highlight:SetRotation(SlotAngle(pick) + math.pi / 2)
            -- Marked greyed, as the radial does.
            highlight:SetDesaturated(entries[pick].disabled == true)
            highlight:Show()
        else
            highlight:Hide()
        end
        drawn, picked = entries, pick
        Recolor()
    end

    -- The aim reached a slot or share, or none.
    local function Highlight(entries, pick, emptyText)
        Draw(entries, pick, emptyText)
        if pick == marked then return end
        marked = pick
        if pick and ring:IsVisible() then Sound("HIGHLIGHT") end
    end

    -- One page of even shares: no slots or text above, the spell in the hub.
    local function Party(entries, spell)
        shares = shares or CreateShares(ring)
        if not sharing then marked, drawnData = nil, nil end
        sharing = true
        if details then details.hide() end
        wheel:Hide()
        highlight:Hide()
        for _, slot in ipairs(slots) do
            slot.icon:Hide()
            slot.label:Hide()
            slot.off:Hide()
        end
        ShowTop(false)
        local texture = C_Spell.GetSpellTexture(spell)
        if texture then spellIcon:SetTexture(texture) end
        spellIcon:SetShown(texture ~= nil)
        spellRim:SetShown(texture ~= nil and HasAtlas(SPELL_RIM))
        local name = C_Spell.GetSpellName(spell)
        spellName:SetText(name or "")
        LayHub(texture ~= nil, name ~= nil)
        shares.show(entries)
        Draw(entries, nil)
    end

    local function Render(data, position, previous, following)
        if sharing then
            sharing = false
            shares.hide()
            wheel:Show()
        end
        -- Another page has other places. A shown wheel turned to it.
        if data ~= drawnData or position ~= drawnPage then
            if data == drawnData and ring:IsVisible() then Sound("TAB_OVER") end
            marked, drawnData, drawnPage = nil, data, position
        end
        local page = data.pages[position]
        ShowTop(#data.pages > 1)
        spellIcon:Hide()
        spellRim:Hide()
        spellName:SetText("")
        header:SetText(page.title .. (page.of > 1 and ("  " .. page.number .. "/" .. page.of) or ""))
        for index, slot in ipairs(slots) do
            local entry = page.entries[index]
            -- Like Blizzard's unset segments, leave just the wheel background.
            slot.icon:SetShown(entry ~= nil)
            slot.label:SetShown(entry ~= nil)
            -- Only an entry marked disabled: a used-up item keeps its action.
            slot.off:SetShown(entry ~= nil and entry.disabled == true and HasAtlas(DISABLED_ATLAS))
            slot.gone = nil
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
        -- A prompt's frame ends 3 beside the outer dot and hangs 2 low. The
        -- dots are 15 wide and 20 apart.
        local beside = (total - 1) * 10 + 7.5 + 3 + 13
        for prompt, x in pairs({ [pageLeft] = -beside, [pageRight] = beside }) do
            prompt.frame:ClearAllPoints()
            prompt.frame:SetPoint("CENTER", dotRow, "CENTER", x, -2)
        end
        pageLeft.set(previous)
        pageRight.set(following)
        Draw(page.entries, nil, page.emptyText)
        if HasItem(page.entries) then
            details = details or CreateDetails(ring, slots, Recolor)
            details.show(page.entries)
        elseif details then
            details.hide()
        end
    end

    -- Only a party wheel, once drawn, has shares to mark.
    local function Grey(index, gone)
        shares.grey(index, gone)
    end

    return { frame = ring, fit = Fit, render = Render, party = Party, highlight = Highlight, pick = Pick,
        grey = Grey }
end
