local _, ns = ...

local points = {
    TOPLEFT = { 1, -1 }, TOP = { 0, -1 }, TOPRIGHT = { -1, -1 },
    LEFT = { 1, 0 }, CENTER = { 0, 0 }, RIGHT = { -1, 0 },
    BOTTOMLEFT = { 1, 1 }, BOTTOM = { 0, 1 }, BOTTOMRIGHT = { -1, 1 },
}

local function Distance(value)
    return type(value) == "number" and value >= 0 and value < math.huge
end

local function Resolve(defaults, overrides)
    overrides = type(overrides) == "table" and overrides or {}
    local anchor = points[overrides.anchor] and overrides.anchor or defaults.anchor
    local point = assert(points[anchor])
    return {
        anchor = anchor,
        x = point[1] == 0 and 0 or (Distance(overrides.x) and overrides.x or defaults.x),
        y = point[2] == 0 and 0 or (Distance(overrides.y) and overrides.y or defaults.y),
    }
end

local function Fit(desired, minimum, maximum, screen, inset, direction, scale, before, after)
    local room = screen / scale
    if direction == 0 then
        room = room - 2 * math.max(before, after)
    else
        room = room - before - after
    end
    room = math.max(0, room)
    local target = math.min(desired, maximum or desired)
    local required = math.min(minimum or target, target)
    local usable = math.min(required, room)
    local attached = direction == 0 and 0 or (direction == 1 and before or after)
    local offset = math.min(inset / scale, room - usable) + attached
    local size = math.min(target, room - (offset - attached))
    return size, direction * offset
end

-- Dimensions and attached outsets are local; distances are in UIParent units.
-- Leave overflow behavior and the timing of content remeasurement to the owner.
local function Apply(frame, placement, size)
    local width, height = UIParent:GetSize()
    local parentScale, frameScale = UIParent:GetEffectiveScale(), frame:GetEffectiveScale()
    if issecretvalue(width) or issecretvalue(height) or issecretvalue(parentScale)
        or issecretvalue(frameScale) or width <= 0 or height <= 0
        or parentScale <= 0 or frameScale <= 0 then return end
    local scale = frameScale / parentScale
    local point = assert(points[placement.anchor])
    local w, x = Fit(size.width, size.minWidth, size.maxWidth,
        width, placement.x, point[1], scale, size.left or 0, size.right or 0)
    local h, y = Fit(size.height, size.minHeight, size.maxHeight,
        height, placement.y, point[2], scale, size.bottom or 0, size.top or 0)
    if w <= 0 or h <= 0 then return end
    frame:SetSize(w, h)
    frame:ClearAllPoints()
    frame:SetPoint(placement.anchor, UIParent, placement.anchor, x, y)
    return w, h
end

ns.ScreenPlacement = { points = points, validDistance = Distance, resolve = Resolve, apply = Apply }
