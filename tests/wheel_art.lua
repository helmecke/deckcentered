-- The party wheel's pictures: the generator reproduces the committed files,
-- and their shapes are soft-edged and stay inside the ring art's inner border.
local files = assert(loadfile("tools/wheel-art.lua"))("build")

-- A TGA's size and its alpha bytes by row, bottom to top.
local function Decode(bytes)
    local function Byte(at) return bytes:byte(at) end
    assert(Byte(3) == 10 and Byte(17) == 32 and Byte(18) == 8, "not a 32-bit run-length TGA")
    local width, height = Byte(13) + 256 * Byte(14), Byte(15) + 256 * Byte(16)
    local alpha, at = {}, 19
    while #alpha < width * height do
        local head = Byte(at)
        local run = head % 128 + 1
        at = at + 1
        for index = 1, run do
            local pixel = head >= 128 and at or at + 4 * (index - 1)
            alpha[#alpha + 1] = Byte(pixel + 3)
        end
        at = at + (head >= 128 and 4 or 4 * run)
    end
    assert(#alpha == width * height and at == #bytes + 1, "wrong length")
    return width, height, alpha
end

local count = 0
for path, bytes in pairs(files) do
    local file = assert(io.open(path, "rb"), path .. " is missing")
    assert(file:read("*a") == bytes, path .. " differs; run lua tools/wheel-art.lua")
    file:close()
    count = count + 1
end
assert(count == 9, "pictures: " .. count)

-- The inner border of a compartment, measured on the ring atlas and lit by
-- the stock highlight: its inner edges from the center and off a divider.
local HUB, RIM, DIVIDER = 78.5, 224.75, 9
for shares = 2, 5 do
    local width, height, alpha = Decode(files["DeckCentered/Art/party-share-" .. shares .. ".tga"])
    assert(width == 512 and height == 512)
    local cos, sin = math.cos(math.pi / shares), math.sin(math.pi / shares)
    local soft, solid = 0, 0
    for index, value in ipairs(alpha) do
        if value > 0 then
            local x = (index - 1) % width + 0.5 - width / 2
            local y = math.floor((index - 1) / width) + 0.5 - height / 2
            local radius = math.sqrt(x * x + y * y)
            assert(radius > HUB - 0.5 and radius < RIM, shares .. " shares: on a rim at " .. radius)
            assert(y * sin - x * cos > DIVIDER - 0.5 and y * sin + x * cos > DIVIDER - 0.5,
                shares .. " shares: on a divider's border")
            if value < 255 then soft = soft + 1 else solid = solid + 1 end
        end
    end
    -- Antialiased all round: about one partial pixel per unit of edge.
    local edge = 2 * math.pi * (224 + 78.5) / shares + 2 * (224 - 78.5)
    assert(soft > 0.5 * edge and soft < 2 * edge, shares .. " shares: soft pixels " .. soft)
    local area = math.pi * (224 ^ 2 - 78.5 ^ 2) / shares - 2 * 9.25 * (224 - 78.5)
    assert(math.abs(solid - area) / area < 0.05, shares .. " shares: solid " .. solid)
    -- The highlight's mask is exactly the rest, edge pixels included.
    local w, h, around = Decode(files["DeckCentered/Art/party-around-" .. shares .. ".tga"])
    assert(w == 512 and h == 512)
    for index, value in ipairs(alpha) do
        assert(math.abs(value + around[index] - 255) <= 1, shares .. " shares: mask and share overlap")
    end
    -- The top share: its middle is filled.
    assert(alpha[(256 + 150) * width + 256] == 255 and alpha[(256 - 150) * width + 256] == 0)
end

local width, _, alpha = Decode(files["DeckCentered/Art/party-circle.tga"])
assert(width == 256 and alpha[128 * width + 128] == 255 and alpha[1] == 0 and alpha[128 * width + 1] == 0)
local partial = 0
for index, value in ipairs(alpha) do
    local x = (index - 1) % width + 0.5 - width / 2
    local y = math.floor((index - 1) / width) + 0.5 - width / 2
    local off = math.sqrt(x * x + y * y) - 126
    assert((off > -0.5 or value == 255) and (off < 0.5 or value == 0), "circle radius")
    if value > 0 and value < 255 then partial = partial + 1 end
end
assert(partial > 500, "a hard circle: " .. partial)
io.write("wheel art: ok\n")
