-- Draws the experience ring's pictures, white with a dark edge, and the soft
-- light at its tip. Run from the repository root after changing the measures
-- in DeckCentered_Minimap/Ring.lua:
--   lua tools/ring-art.lua
-- loadfile("tools/ring-art.lua")("build") returns { path = bytes } instead.
local ring = assert(io.open("DeckCentered_Minimap/Ring.lua", "r")):read("*a")
local inner, edge, band = ring:match("local INNER, EDGE, BAND = (%d+), (%d+), (%d+)")
inner, edge, band = assert(tonumber(inner)), assert(tonumber(edge)), assert(tonumber(band))
local span, size = ring:match("local SPAN, ART_SIZE = (%d+), (%d+)")
span, size = assert(tonumber(span)), assert(tonumber(size))
local glow = assert(tonumber(ring:match("local GLOW_SIZE, GLOW_ART = %d+, (%d+)")))

local Picture = assert(loadfile("tools/tga.lua"))()

-- How much of a pixel lies between two radii.
local function Between(x, y, from, to)
    local radius = math.sqrt(x * x + y * y)
    return math.max(0, math.min(1, math.min(radius - from, to - radius) + 0.5))
end

local pixels = size / span
local outer = inner + 2 * edge + band
local files = {
    ["DeckCentered_Minimap/Art/xp-ring.tga"] = Picture(size, function(x, y)
        return Between(x, y, inner * pixels, outer * pixels)
    end, function(x, y)
        return Between(x, y, (inner + edge) * pixels, (outer - edge) * pixels)
    end),
    ["DeckCentered_Minimap/Art/xp-glow.tga"] = Picture(glow, function(x, y)
        local rest = math.max(0, 1 - math.sqrt(x * x + y * y) / (glow / 2))
        return rest * rest
    end),
}

if ... == "build" then return files end
for path, bytes in pairs(files) do
    local file = assert(io.open(path, "wb"))
    file:write(bytes)
    file:close()
    io.write(path, " ", #bytes, "\n")
end
