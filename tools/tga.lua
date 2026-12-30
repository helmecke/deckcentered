-- The picture format of the art scripts: a square 32-bit run-length encoded
-- TGA. Deterministic. loadfile("tools/tga.lua")() returns the writer.

-- alpha(x, y) takes a pixel's center from the middle, y up; gray(x, y) does
-- the same for its color and is white without it. Both return 0 to 1. TGA rows
-- run bottom to top, and packets stay within a row.
return function(size, alpha, gray)
    local out = { string.char(0, 0, 10, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        size % 256, math.floor(size / 256), size % 256, math.floor(size / 256), 32, 8) }
    -- A pixel as one number, its gray above its alpha.
    local row = {}
    local function Pixel(value)
        local level = math.floor(value / 256)
        return string.char(level, level, level, value % 256)
    end
    for j = 1, size do
        for i = 1, size do
            local x, y = i - 0.5 - size / 2, j - 0.5 - size / 2
            local level = gray and math.floor(gray(x, y) * 255 + 0.5) or 255
            row[i] = 256 * level + math.floor(alpha(x, y) * 255 + 0.5)
        end
        local i = 1
        while i <= size do
            local run = 1
            while run < 128 and i + run <= size and row[i + run] == row[i] do run = run + 1 end
            if run > 1 then
                out[#out + 1] = string.char(127 + run) .. Pixel(row[i])
            else
                while run < 128 and i + run <= size
                    and not (i + run < size and row[i + run] == row[i + run + 1]) do
                    run = run + 1
                end
                out[#out + 1] = string.char(run - 1)
                for k = i, i + run - 1 do out[#out + 1] = Pixel(row[k]) end
            end
            i = i + run
        end
    end
    return table.concat(out)
end
