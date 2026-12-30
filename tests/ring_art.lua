-- The experience ring's pictures: the generator reproduces the committed files,
-- and the band has its radius and width, with a dark edge on both sides.
local files = assert(loadfile("tools/ring-art.lua"))("build")

local count = 0
for path, bytes in pairs(files) do
    local file = assert(io.open(path, "rb"), path .. " is missing")
    assert(file:read("*a") == bytes, path .. " differs; run lua tools/ring-art.lua")
    file:close()
    count = count + 1
end
assert(count == 2, "pictures: " .. count)

-- A TGA's size and its gray and alpha bytes by row, bottom to top.
local function Decode(bytes)
    local function Byte(at) return bytes:byte(at) end
    assert(Byte(3) == 10 and Byte(17) == 32 and Byte(18) == 8, "not a 32-bit run-length TGA")
    local width, height = Byte(13) + 256 * Byte(14), Byte(15) + 256 * Byte(16)
    local gray, alpha, at = {}, {}, 19
    while #alpha < width * height do
        local head = Byte(at)
        local run = head % 128 + 1
        at = at + 1
        for index = 1, run do
            local pixel = head >= 128 and at or at + 4 * (index - 1)
            assert(Byte(pixel) == Byte(pixel + 1) and Byte(pixel) == Byte(pixel + 2), "not gray")
            gray[#gray + 1], alpha[#alpha + 1] = Byte(pixel), Byte(pixel + 3)
        end
        at = at + (head >= 128 and 4 or 4 * run)
    end
    assert(#alpha == width * height and at == #bytes + 1, "wrong length")
    return width, height, gray, alpha
end

-- The design: a band 3 units wide inside a dark edge of 1 unit, starting just
-- outside the frame art (215 wide), in a 230 units wide picture.
local width, height, gray, alpha = Decode(files["DeckCentered_Minimap/Art/xp-ring.tga"])
assert(width == 512 and height == 512)
local unit = 512 / 230
assert(108 > 215 / 2, "clear of the frame art")
local solid, gold = 0, 0
for index, value in ipairs(alpha) do
    local x = (index - 1) % width + 0.5 - width / 2
    local y = math.floor((index - 1) / width) + 0.5 - height / 2
    local radius = math.sqrt(x * x + y * y) / unit
    if radius < 108 - 0.5 or radius > 113 + 0.5 then assert(value == 0, "outside the ring at " .. radius) end
    if radius > 108 + 0.5 and radius < 113 - 0.5 then assert(value == 255, "a hole at " .. radius) end
    if radius > 109 + 0.5 and radius < 112 - 0.5 then assert(gray[index] == 255, "band at " .. radius) end
    if radius < 109 - 0.5 or radius > 112 + 0.5 then assert(gray[index] == 0, "edge at " .. radius) end
    if value == 255 then solid = solid + 1 end
    if value == 255 and gray[index] == 255 then gold = gold + 1 end
end
local function Area(from, to) return math.pi * (to * to - from * from) * unit * unit end
assert(math.abs(solid - Area(108, 113)) / Area(108, 113) < 0.1, "ring width " .. solid)
assert(math.abs(gold - Area(109, 112)) / Area(109, 112) < 0.25, "band width " .. gold)

width, height, gray, alpha = Decode(files["DeckCentered_Minimap/Art/xp-glow.tga"])
assert(width == 64 and height == 64)
assert(alpha[31 * 64 + 32] > 200 and alpha[1] == 0 and alpha[31 * 64 + 1] < 5 and gray[1] == 255)
io.write("ring art: ok\n")
