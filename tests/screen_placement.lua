local ns = {}
assert(loadfile("DeckCentered/ScreenPlacement.lua"))("DeckCentered", ns)
local placement = ns.ScreenPlacement

local function Contents(path)
    local file = assert(io.open(path, "rb"))
    local contents = file:read("*a")
    file:close()
    return contents:gsub("\r\n", "\n")
end
assert(Contents("DeckCentered/ScreenPlacement.lua") == Contents("examples/DeckClock/ScreenPlacement.lua"))
assert(Contents("DeckCentered/ScreenPlacement.lua") == Contents("DeckCentered_Tooltip/ScreenPlacement.lua"))

local screenWidth, screenHeight = 600, 400
UIParent = {
    GetSize = function() return screenWidth, screenHeight end,
    GetEffectiveScale = function() return 0.8 end,
}
function issecretvalue() return false end
local frameScale = 1.6
local frame = {
    GetEffectiveScale = function() return frameScale end,
    SetSize = function(self, w, h) self.width, self.height = w, h end,
    ClearAllPoints = function(self) self.point = nil end,
    SetPoint = function(self, anchor, parent, relative, x, y)
        assert(not self.point and parent == UIParent and anchor == relative)
        self.point, self.x, self.y = anchor, x, y
    end,
}

for _, case in ipairs({
    { "TOPLEFT", 12, -16 }, { "TOP", 0, -16 }, { "TOPRIGHT", -12, -16 },
    { "LEFT", 12, 0 }, { "CENTER", 0, 0 }, { "RIGHT", -12, 0 },
    { "BOTTOMLEFT", 12, 16 }, { "BOTTOM", 0, 16 }, { "BOTTOMRIGHT", -12, 16 },
}) do
    local resolved = placement.resolve({ anchor = "CENTER", x = 0, y = 0 },
        { anchor = case[1], x = 24, y = 32 })
    placement.apply(frame, resolved, { width = 110, height = 24 })
    assert(frame.point == case[1] and frame.x == case[2] and frame.y == case[3], case[1])
    assert(frame.width == 110 and frame.height == 24, "dimensions stay in frame-local units")
end

local saved = { anchor = "TOPRIGHT", x = 30, y = 40 }
local defaults = { anchor = "TOP", x = 0, y = 8 }
frameScale = 0.8
local function List(wantedWidth, wantedHeight)
    return placement.apply(frame, placement.resolve(defaults, saved), {
        width = wantedWidth, height = wantedHeight, minWidth = 100, minHeight = 60,
        maxWidth = 220, maxHeight = 150,
    })
end
local function Bounds()
    local right, top = screenWidth + frame.x, screenHeight + frame.y
    return right - frame.width, top - frame.height, right, top
end
local w, h = List(120, 80)
local left, bottom, right, top = Bounds()
assert(w == 120 and h == 80)
w, h = List(400, 300)
local grownLeft, grownBottom, grownRight, grownTop = Bounds()
assert(w == 220 and h == 150 and grownLeft < left and grownBottom < bottom)
assert(grownRight == right and grownTop == top, "grows left and down from the same corner")
w, h = List(120, 80)
assert(w == 120 and h == 80 and Bounds() == left, "shrinks when content is removed")

screenWidth, screenHeight = 220, 150
w, h = List(400, 300)
assert(w == 190 and h == 110 and frame.x == -30 and frame.y == -40, "constrain content first")
screenWidth, screenHeight = 120, 80
w, h = List(400, 300)
assert(w == 100 and h == 60 and frame.x == -20 and frame.y == -20, "reduce inset to preserve minimum")
screenWidth, screenHeight = 600, 400
List(400, 300)
assert(frame.x == -30 and frame.y == -40 and saved.x == 30 and saved.y == 40)
assert(frameScale == 0.8, "never change text or frame scale")
print("all anchors, scaled offsets, fixed size and bounded content placement: ok")
