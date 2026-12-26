-- Draws the party wheel's pictures: white, with the shape in an antialiased
-- alpha channel, as 32-bit run-length encoded TGA. Deterministic. Run from the
-- repository root after changing the geometry in DeckCentered/WheelRing.lua:
--   lua tools/wheel-art.lua
-- loadfile("tools/wheel-art.lua")("build") returns { path = bytes } instead.
local ring = assert(io.open("DeckCentered/WheelRing.lua", "r")):read("*a")
local inner, outer, gap = ring:match("local FILL_INNER, FILL_OUTER, FILL_GAP = ([%d.]+), ([%d.]+), ([%d.]+)")
inner, outer, gap = assert(tonumber(inner)), assert(tonumber(outer)), assert(tonumber(gap))
local SIZE = assert(tonumber(ring:match("local ART_SIZE = (%d+)")))  -- one pixel per unit
local CIRCLE_SIZE = assert(tonumber(ring:match("local CIRCLE_SIZE = (%d+)")))
local CIRCLE_RADIUS = assert(tonumber(ring:match("local CIRCLE_RADIUS = (%d+)")))

-- How much of a pixel lies "inside" pixels within an edge.
local function Cover(inside)
    return math.max(0, math.min(1, inside + 0.5))
end

-- A square picture; alpha(x, y) takes a pixel's center from the middle, y up.
-- TGA rows run bottom to top, and packets stay within a row.
local function Picture(size, alpha)
    local out = { string.char(0, 0, 10, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        size % 256, math.floor(size / 256), size % 256, math.floor(size / 256), 32, 8) }
    local row = {}
    for j = 1, size do
        for i = 1, size do
            row[i] = math.floor(alpha(i - 0.5 - size / 2, j - 0.5 - size / 2) * 255 + 0.5)
        end
        local i = 1
        while i <= size do
            local run = 1
            while run < 128 and i + run <= size and row[i + run] == row[i] do run = run + 1 end
            if run > 1 then
                out[#out + 1] = string.char(127 + run, 255, 255, 255, row[i])
            else
                while run < 128 and i + run <= size
                    and not (i + run < size and row[i + run] == row[i + run + 1]) do
                    run = run + 1
                end
                out[#out + 1] = string.char(run - 1)
                for k = i, i + run - 1 do out[#out + 1] = string.char(255, 255, 255, row[k]) end
            end
            i = i + run
        end
    end
    return table.concat(out)
end

-- How far a point lies inside the top share of "count": within the hub and rim
-- arcs, and "gap" off both dividers, parallel to them. Negative outside.
local function Share(count)
    local cos, sin = math.cos(math.pi / count), math.sin(math.pi / count)
    return function(x, y)
        local radius = math.sqrt(x * x + y * y)
        return math.min(radius - inner, outer - radius, y * sin - x * cos - gap, y * sin + x * cos - gap)
    end
end

local files = {}
for count = 2, 5 do
    local share = Share(count)
    files["DeckCentered/Art/party-share-" .. count .. ".tga"] = Picture(SIZE, function(x, y)
        return Cover(share(x, y))
    end)
    -- Everything but the share, to mask the highlight's tinted inside.
    files["DeckCentered/Art/party-around-" .. count .. ".tga"] = Picture(SIZE, function(x, y)
        return 1 - Cover(share(x, y))
    end)
end
files["DeckCentered/Art/party-circle.tga"] = Picture(CIRCLE_SIZE, function(x, y)
    return Cover(CIRCLE_RADIUS - math.sqrt(x * x + y * y))
end)

if ... == "build" then return files end
for path, bytes in pairs(files) do
    local file = assert(io.open(path, "wb"))
    file:write(bytes)
    file:close()
    io.write(path, " ", #bytes, "\n")
end
