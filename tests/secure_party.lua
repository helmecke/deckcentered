-- Party wheels: registration, even shares, casting by spell, drawing and
-- health. Simulation only: see tests/lib/secure_mock.lua.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock = H.mock
-- Where the atlas sits in its file, as the client reports it.
local ATLAS = { file = 1234, leftTexCoord = 0.25, rightTexCoord = 0.75,
    topTexCoord = 0.125, bottomTexCoord = 0.625 }
C_Texture.GetAtlasInfo = function() return ATLAS end
H.Load()
local ring = H.ring

local function Spec(more)
    local spec = { version = 1, id = "Party", title = "Party", layout = "party" }
    for key, value in pairs(more or {}) do spec[key] = value end
    return spec
end

-- Refused requests change nothing.
local function Refused(method, spec)
    local frames, attributes = #mock.frames, 0
    for _ in pairs(ring.attributes) do attributes = attributes + 1 end
    local ok, reason = DeckCentered[method](DeckCentered, spec)
    assert(ok == false and type(reason) == "string", "accepted a bad request")
    local after = 0
    for _ in pairs(ring.attributes) do after = after + 1 end
    assert(#mock.frames == frames and after == attributes, "a refused request changed state")
end
for _, more in ipairs({
    { groups = { { title = "Main", entries = {} } } },
    { entries = {} },
    { layout = "grid" },
    { layout = false },
    { version = 2 },
    { title = " " },
    { title = false },
    { id = "bad id" },
}) do
    Refused("RegisterWheel", Spec(more))
end
Refused("UpdateWheel", Spec())

-- Registered in combat, the wheel and its launcher wait for the fight's end.
mock.SetCombat(true)
assert(DeckCentered:RegisterWheel(Spec()))
assert(not DeckCenteredWheel_Party)
mock.SetCombat(false)
local launcher = assert(DeckCenteredWheel_Party)
Refused("RegisterWheel", Spec())
assert(DeckCentered:UpdateWheel(Spec({ title = "Friends" })))
-- Registering adds nothing to Custom.
mock.Macro("DeckCenteredCustomWheelLauncher")
assert(ring:IsShown() and H.Shown("No addon windows are registered") and not H.Shown("Friends"))
mock.Tap("PAD2")
H.Closed()

local eight = {}
for slot = 1, 8 do eight[slot] = { title = "Slot " .. slot, icon = slot, spell = 100 + slot } end
assert(DeckCentered:RegisterWheel(H.Spec("Full", eight)))
assert(DeckCentered:RegisterWheel(H.Spec("Other", { { title = "Other", icon = 1, spell = 9 } })))

-- An addon's secure code: it names the spell and reads the answer.
local addon = CreateFrame("Button", "Addon", UIParent, "SecureHandlerClickTemplate")
addon:RegisterForClicks("AnyDown")
SecureHandlerSetFrameRef(addon, "wheel", launcher)
addon:SetAttribute("_onclick", [[
    local wheel = self:GetFrameRef("wheel")
    local call = self:GetAttribute("call")
    self:SetAttribute("answer", wheel:RunAttribute(call, self:GetAttribute("spell")) or "nil")
]])
local function Call(call, spell)
    mock.Engine(addon.SetAttribute, addon, "call", call)
    mock.Engine(addon.SetAttribute, addon, "spell", spell)
    mock.Click("Addon", "LeftButton", true)
    return addon:GetAttribute("answer")
end
local function Cast(spell, answer)
    local got = Call("cast", spell)
    assert(got == (answer or "opened"), "cast answered " .. got)
end

local function Size(size)
    mock.group = size > 1 and "party" or nil
    mock.units = { player = true }
    for index = 1, size - 1 do mock.units["party" .. index] = true end
    H.names = { player = "Me", party1 = "Ann", party2 = "Bob", party3 = "Cat", party4 = "Dee" }
end
local function Close()
    if ring:IsShown() then mock.Tap("PAD2") end
    mock.held, mock.stick = {}, { x = 0, y = 0 }
    mock.actions = {}
end
-- Degrees clockwise from the top.
local function Stick(degrees, length)
    local angle = math.rad(90 - degrees)
    mock.stick = { x = math.cos(angle) * (length or 1), y = math.sin(angle) * (length or 1) }
end
local keys = { "UP", "RIGHT", "DOWN", "LEFT" }
local function Key(degrees)
    return "PADRSTICK" .. keys[math.floor((degrees + 45) / 90) % 4 + 1]
end
-- Aim at an angle and let go, the stick springing back to the other angle.
local function Flick(degrees, spring, length)
    Stick(degrees)
    mock.Press(Key(degrees))
    mock.Update()
    Stick(spring or degrees, length or 0.3)
    mock.Release(Key(degrees))
    local actions = mock.actions
    mock.actions = {}
    return actions
end

-- 1.3: two to five people, sampled around the circle, in and out of combat.
-- Share k of n is centered k-1 times 360/n degrees clockwise from the top.
local units = { "player", "party1", "party2", "party3", "party4" }
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    for size = 2, 5 do
        Size(size)
        for degrees = 1, 359, 2 do
            local share = math.floor((degrees + 180 / size) / (360 / size)) % size + 1
            -- Straight down is a border for three and five people.
            if math.abs((degrees + 180 / size) % (360 / size)) > 0.5 then
                Close()
                Cast(2061)
                assert(ring:GetAttribute("shares") == size)
                local actions = Flick(degrees)
                assert(#actions == 1 and actions[1].kind == "spell" and actions[1].value == 2061
                    and actions[1].unit == units[share],
                    ("%d people, %d degrees: %s"):format(size, degrees, tostring(actions[1] and actions[1].unit)))
                H.Closed()
            end
        end
    end

    -- 1.1: a flick picks its own side although the stick springs past center,
    -- with two shares, five and eight slots.
    for _, size in ipairs({ 2, 3, 4, 5 }) do
        Size(size)
        for _, length in ipairs({ 0.3, 0.6, 1 }) do
            for degrees = 0, 315, 45 do
                Close()
                Cast(2061)
                Stick(degrees)
                mock.Press(Key(degrees))
                local aimed = ring:GetAttribute("sticky")
                Stick(degrees + 180, length)
                mock.Update()
                mock.Update()
                mock.Release(Key(degrees))
                assert(#mock.actions == 1 and mock.actions[1].unit == units[aimed], "sprang to the other side")
                mock.actions = {}
            end
        end
    end
    for _, turn in ipairs({ { 0, 180 }, { 90, 270 }, { 10, 110 }, { 200, 300 } }) do
        Close()
        H.Open("Full")
        local actions = Flick(turn[1], turn[2], 0.6)
        assert(#actions == 1 and actions[1].value == 101 + math.floor((turn[1] + 22.5) / 45) % 8,
            "eight slots sprang from " .. turn[1])
    end
    -- Turning under a held direction moves the aim on, a quarter turn at a time.
    Size(5)
    Close()
    Cast(2061)
    Stick(0)
    mock.Press("PADRSTICKUP")
    for _, degrees in ipairs({ 80, 160, 215 }) do
        Stick(degrees)
        mock.Update()
    end
    assert(ring:GetAttribute("sticky") == 4)
    Close()
    H.Closed()
end

-- The guard refuses only what the old slot guard could not have accepted: it
-- allowed two of eight slots, so up to 135 degrees. Compared on the real
-- snippet, over pairs of aims three degrees apart.
mock.SetCombat(false)
mock.Engine(ring.SetAttribute, ring, "shares", 8)
local function Direction(degrees)
    local angle = math.rad(90 - degrees)
    return math.cos(angle), math.sin(angle)
end
-- Whether an aim at "from" moves to "to" without a new direction press.
local function Moves(from, to)
    local fx, fy = Direction(from)
    local tx, ty = Direction(to)
    for name, value in pairs({ fromx = fx, fromy = fy * 0.9, tox = tx, toy = ty * 0.9 }) do
        mock.Engine(ring.SetAttribute, ring, name, value)
    end
    SecureHandlerExecute(ring, [[
        self:SetAttribute("sticky", nil)
        self:RunAttribute("follow", 0.04, self:GetAttribute("fromx"), self:GetAttribute("fromy"))
        self:RunAttribute("follow", 0.04, self:GetAttribute("tox"), self:GetAttribute("toy"))
    ]])
    return ring:GetAttribute("aimx") == ring:GetAttribute("tox")
        and ring:GetAttribute("aimy") == ring:GetAttribute("toy")
end
assert(Moves(0, 110), "straight up to 110 degrees was refused")
-- Three eighths, from a diagonal straight across: refused before and now.
assert(not Moves(math.deg(math.atan(0.9)), 180), "a turn of exactly 135 degrees was accepted")
for from = 1, 358, 3 do
    for to = 0, 357, 3 do
        local fx, fy = Direction(from)
        local tx, ty = Direction(to)
        fy, ty = fy * 0.9, ty * 0.9
        local cosine = (fx * tx + fy * ty) / math.sqrt((fx * fx + fy * fy) * (tx * tx + ty * ty))
        local turn = math.deg(math.acos(math.max(-1, math.min(1, cosine))))
        -- The old guard's eighth: the one nearest the same stick reading.
        local function Eighth(x, y) return math.floor((90 - math.deg(math.atan2(y, x)) + 22.5) / 45) % 8 end
        local a, b = Eighth(fx, fy), Eighth(tx, ty)
        local old = (b - a) % 8 <= 2 or (b - a) % 8 >= 6
        local new = Moves(from, to)
        assert(new or not old, ("refused %d to %d, which was accepted before"):format(from, to))
        if math.abs(turn - 135) > 0.01 then
            assert(new == (turn < 135), ("turn of %f from %d to %d"):format(turn, from, to))
        end
    end
end

-- Alone, there is nothing to share: the wheel does not open.
Size(1)
mock.group = "party"
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    Cast(2061, "nil")
    H.Closed()
end
mock.SetCombat(false)

-- A member joining in combat counts on the next opening, not before.
mock.SetCombat(false)
Size(2)
mock.SetCombat(true)
Close()
Cast(2061)
mock.units.party2 = true
mock.Event("GROUP_ROSTER_UPDATE")
assert(ring:GetAttribute("shares") == 2)
Cast(2062) -- another spell keeps the shares
assert(ring:GetAttribute("shares") == 2)
Cast(2062, "closed")
H.Closed()
Cast(2061)
assert(ring:GetAttribute("shares") == 3)
-- The last position empties while open: its pick closes and casts nothing.
mock.units.party2 = nil
mock.Event("GROUP_ROSTER_UPDATE")
assert(#Flick(240) == 0)
H.Closed()
Cast(2061)
assert(ring:GetAttribute("shares") == 2)
Close()

-- A gap in the positions leaves no empty share.
mock.units = { player = true, party2 = true }
Cast(2061)
assert(ring:GetAttribute("shares") == 2)
assert(Flick(180)[1].unit == "party2")

-- Other wheels still have eight slots afterwards.
H.Open("Full")
assert(ring:GetAttribute("shares") == 8)
local actions = Flick(45)
assert(actions[1].value == 102 and actions[1].unit == nil)

-- 1.4: the launcher's own click names no spell and does nothing.
mock.SetCombat(false)
Size(3)
H.Open("Party")
H.Closed()
mock.saved.F1 = "CLICK DeckCenteredWheel_Party:LeftButton"
mock.Tap("F1")
H.Closed()
assert(Call("cast", nil) == "nil")
assert(Call("close", 2061) == "nil")
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    Cast(2061)
    assert(ring:IsShown() and H.Drawn() and H.Shown("Friends") and H.Shown("Spell 2061"))
    assert(not H.Shown("Launcher: close"), "the party launcher cannot close its wheel")
    mock.Tap("F1")
    H.Open("Party")
    assert(ring:IsShown() and ring:GetAttribute("spell") == 2061)

    -- The same spell closes.
    assert(Call("close", 999) == "nil" and ring:IsShown())
    Cast(2061, "closed")
    H.Closed()
    assert(#mock.actions == 0)

    -- Another spell switches and drops the aim: the stick must be let go.
    Cast(2061)
    Stick(120)
    mock.Press("PADRSTICKDOWN")
    assert(ring:GetAttribute("aimed"))
    Cast(139)
    assert(ring:IsShown() and not ring:GetAttribute("aimed") and not ring:GetAttribute("sticky"))
    assert(H.Shown("Spell 139") and not H.Shown("Spell 2061"))
    Stick(0, 0)
    mock.Release("PADRSTICKDOWN")
    assert(ring:IsShown() and #mock.actions == 0, "a dropped aim picked")
    local picked = Flick(120)
    assert(#picked == 1 and picked[1].value == 139 and picked[1].unit == "party1")
    local button = DeckCenteredWheelStickRight
    assert(button:GetAttribute("type") == "spell" and button:GetAttribute("spell") == 139
        and button:GetAttribute("unit") == "party1" and not button:GetAttribute("item")
        and not button:GetAttribute("macrotext"))
    H.Closed()

    -- Another wheel's launcher replaces it, and a spell replaces that one.
    Cast(2061)
    H.Open("Full")
    assert(ring:GetAttribute("shares") == 8 and Call("close", 2061) == "nil")
    Cast(2061)
    assert(ring:GetAttribute("shares") == 3)
    Close()

    -- Without a controller or a right stick: nil, nothing captured.
    mock.pad = false
    Cast(2061, "nil")
    H.Closed()
    mock.pad = true
end
mock.SetCombat(false)
mock.Engine(ring.SetAttribute, ring, "stick", nil)
Cast(2061, "nil")
H.Closed()
mock.Event("GAME_PAD_CONFIGS_CHANGED")
-- With the UI hidden nothing opens later.
mock.Engine(UIParent.Hide, UIParent)
Cast(2061, "nil")
mock.Engine(UIParent.Show, UIParent)
H.Closed()

-- 2.1: the drawing. A share's parts sit at its angle; the fill covers it.
local function Regions(test)
    local found = {}
    for _, frame in ipairs(mock.frames) do
        if frame:IsVisible() then
            for _, region in ipairs(frame.regions) do
                if region.shown and test(region) then found[#found + 1] = region end
            end
        end
    end
    return found
end
local function Portraits()
    local found = {}
    for _, region in ipairs(Regions(function(region) return rawget(region, "portrait") end)) do
        found[region.portrait] = region
    end
    return found
end
-- The addon's thin rows: gold is the highlight, black the dark band.
local function Rows(red)
    return Regions(function(region)
        return rawget(region, "height") == 2 and rawget(region, "point") and region.color[1] == red
    end)
end
local function Strips() return Rows(1) end
local function Lines()
    return Regions(function(region) return rawget(region, "from") end)
end
local function Degrees(x, y) return (90 - math.deg(math.atan2(y, x))) % 360 end
local function Near(a, b) return math.abs((a - b + 180) % 360 - 180) < 0.5 end
-- The ring's sectors, read back from their vertices and texture coordinates.
local WIDTH, HEIGHT = 540, 541
local function Local(degrees) return (degrees + 22.5) % 45 - 22.5 end
local function Sectors()
    local found = {}
    for _, region in ipairs(Regions(function(region) return rawget(region, "offsets") end)) do
        assert(region.texture == ATLAS.file and region.width == WIDTH and region.height == HEIGHT)
        local at, art, radius = {}, {}, {}
        for vertex = 1, 4 do
            local x = (vertex <= 2 and -1 or 1) * WIDTH / 2 + region.offsets[vertex][1]
            local y = (vertex % 2 == 1 and 1 or -1) * HEIGHT / 2 + region.offsets[vertex][2]
            local u, v = region.coords[2 * vertex - 1], region.coords[2 * vertex]
            assert(u >= ATLAS.leftTexCoord and u <= ATLAS.rightTexCoord
                and v >= ATLAS.topTexCoord and v <= ATLAS.bottomTexCoord, "art outside the atlas")
            local artX = ((u - ATLAS.leftTexCoord) / (ATLAS.rightTexCoord - ATLAS.leftTexCoord) - 0.5) * WIDTH
            local artY = (0.5 - (v - ATLAS.topTexCoord) / (ATLAS.bottomTexCoord - ATLAS.topTexCoord)) * HEIGHT
            at[vertex], art[vertex] = Degrees(x, y), Degrees(artX, artY)
            radius[vertex] = math.sqrt(x * x + y * y)
            -- The art is only turned or mirrored, never stretched.
            assert(math.abs(radius[vertex] - math.sqrt(artX * artX + artY * artY)) < 0.001, "stretched")
        end
        assert(math.abs(radius[1] - radius[2]) < 0.001 and math.abs(radius[3] - radius[4]) < 0.001)
        assert(Near(at[1], at[3]) and Near(at[2], at[4]), "sides are not radial")
        local width = (at[2] - at[1]) % 360
        local turn = (art[2] - art[1] + 180) % 360 - 180
        assert(math.abs(width - math.abs(turn)) < 0.001, "angles stretched")
        -- Hub clear of the art; outer chord past the rim but within the atlas.
        assert(radius[1] < 58 and radius[3] * math.cos(math.rad(width / 2)) > 240 and radius[3] < 270)
        found[#found + 1] = { from = at[1], width = width, art = art[1], turn = turn }
    end
    table.sort(found, function(a, b) return a.from < b.from end)
    return found
end
-- Each divider shows one stock spoke, nothing else shows one, edges show the
-- same art on both sides and the sectors make a full circle.
local function CheckRing(size)
    local sectors, spokes, total = Sectors(), {}, 0
    for index, sector in ipairs(sectors) do
        total = total + sector.width
        local next = sectors[index % #sectors + 1]
        assert(Near(sector.from + sector.width, next.from), "gap or overlap")
        assert(math.abs(Local(sector.art + sector.turn) - Local(next.art)) < 0.001, "seam at " .. next.from)
        -- How far the art's range stays from the nearest stock spoke.
        local low = math.min(sector.art, sector.art + sector.turn)
        local first = 22.5 + 45 * math.ceil((low - 22.5) / 45)
        if first <= low + math.abs(sector.turn) then
            local angle = (sector.from + (first - sector.art) / sector.turn * sector.width) % 360
            local divider = math.floor(angle * size / 360) + 1
            assert(Near(angle, (divider - 0.5) * 360 / size), "stock spoke at " .. angle .. " of " .. size)
            assert(not spokes[divider], "two spokes on a divider")
            assert(sector.turn > 0 and math.abs(sector.width - 26) < 0.001)
            spokes[divider] = true
        else
            for _, art in ipairs({ sector.art, sector.art + sector.turn }) do
                assert(math.abs(Local(art)) <= 9.501, "a spoke's bevel at " .. sector.from)
            end
        end
    end
    for divider = 1, size do assert(spokes[divider], "no spoke on divider " .. divider .. " of " .. size) end
    assert(math.abs(total - 360) < 0.001, "circle " .. total)
    return sectors
end
-- The stock eight-slot art as the other wheels use it: whole ring, wedge, icons.
local function SlotArt()
    return #Regions(function(region)
        return not rawget(region, "offsets") and (rawget(region, "atlas") == "gamepad-radial-menu-wheelbg"
            or rawget(region, "atlas") == "gamepad-radial-menu-selected"
            or rawget(region, "width") == 38 and rawget(region, "height") == 38)
    end)
end

mock.group = "party"
local laid = {}
for size = 2, 5 do
    Close()
    mock.SetCombat(size % 2 == 0)
    Size(size)
    Cast(2061)
    local portraits = Portraits()
    local count = 0
    for _ in pairs(portraits) do count = count + 1 end
    assert(count == size and #Strips() == 0, "shares for " .. size)
    assert(SlotArt() == 0, "the eight-slot art shows with " .. size)
    for share = 1, size do
        local icon = portraits[units[share]]
        local x, y = icon.point[4], icon.point[5] - 22
        assert(Near(Degrees(x, y), (share - 1) * 360 / size), "share angle " .. share .. " of " .. size)
        assert(H.Shown(H.names[units[share]]))
        -- Within the space the fit reserves.
        assert(math.abs(x) + 60 <= 295 and y + 46 <= 350 and y - 36 >= -385)
    end
    CheckRing(size)
    -- Opened again with as many shares, nothing is laid out anew.
    for _, region in ipairs(Regions(function(region) return rawget(region, "offsets") end)) do
        laid[region] = region.coords
    end
    Close()
    Cast(2061)
    for _, region in ipairs(Regions(function(region) return rawget(region, "offsets") end)) do
        assert(rawequal(laid[region], region.coords), "laid out again")
    end
    assert(#Lines() == 0 and #Rows(0) == 0)
    -- The fill lies inside the aimed share and covers its area.
    for share = 1, size do
        Stick((share - 1) * 360 / size)
        mock.Press(Key((share - 1) * 360 / size))
        local area = 0
        for _, strip in ipairs(Strips()) do
            local x, y = strip.point[4], strip.point[5]
            area = area + strip.width * strip.height
            for _, edge in ipairs({ -0.49, 0, 0.49 }) do
                local px = x + edge * strip.width
                local off = (Degrees(px, y) - (share - 1) * 360 / size + 180) % 360 - 180
                local square = px * px + y * y
                -- Within the rims and clear of the spokes.
                local clear = math.sqrt(square) * math.sin(math.rad(math.min(90, 180 / size - math.abs(off))))
                assert(math.abs(off) <= 180 / size and clear >= 3.99 and square <= 226 * 226 + 1
                    and square >= 73 * 73 - 1, "fill outside share " .. share .. " of " .. size)
            end
        end
        local expected = math.pi * (226 * 226 - 73 * 73) / size - 2 * 4 * (226 - 73)
        assert(math.abs(area - expected) / expected < 0.02, "fill area " .. area .. " for " .. size)
        assert(H.Shown(H.names[units[share]]))
        Close()
        Cast(2061)
    end
end
-- It fits a 1280x800 screen: the whole layout stays inside, unscaled or not.
local fitted = 0
for _, frame in ipairs(mock.frames) do
    if frame:IsVisible() and rawget(frame, "scale") then
        fitted = fitted + 1
        assert(frame.scale <= 1 and 735 * frame.scale <= 800)
        local anchor = frame.parent.point
        assert(math.abs(anchor[4]) + 295 * frame.scale <= 640)
        assert(anchor[5] + 350 * frame.scale <= 400 and anchor[5] - 385 * frame.scale >= -400)
    end
end

assert(fitted == 1, "no fitted wheel to measure")
mock.SetCombat(false)

-- An eight-slot wheel opened afterwards shows nothing left over.
H.Open("Full")
assert(#Lines() == 0 and #Strips() == 0 and #Sectors() == 0 and next(Portraits()) == nil)
-- And has its own art back: the ring and eight icons.
assert(SlotArt() == 9, "eight-slot art: " .. SlotArt())
assert(not H.Shown("Ann") and not H.Shown("Spell 2061") and H.Shown("Slot 1"))
assert(#Regions(function(region) return rawget(region, "portrait") end) == 0)
for _, frame in ipairs(mock.frames) do
    assert(not (frame:IsVisible() and rawget(frame, "value")), "a health bar is left over")
end
Close()

-- Without the atlas's data there is still a ring: a band and the dividers.
do
    local info = C_Texture.GetAtlasInfo
    C_Texture.GetAtlasInfo = function() end
    for _, size in ipairs({ 4, 2 }) do
        Size(size)
        Cast(2061)
        assert(#Sectors() == 0 and #Rows(0) > 0 and #Lines() == size, "plain ring for " .. size)
        Close()
    end
    C_Texture.GetAtlasInfo = info
    Size(3)
    Cast(2061)
    CheckRing(3)
    assert(#Lines() == 0 and #Rows(0) == 0)
    Close()
end

-- 2.2: health. Restricted values are only passed on to the bar.
local function Secret()
    local value = newproxy(true)
    local meta = getmetatable(value)
    for _, name in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__unm", "__lt", "__le",
        "__concat", "__len", "__index", "__call", "__tostring" }) do
        meta[name] = function() error("restricted value used: " .. name) end
    end
    mock.secrets[value] = true
    return value
end
local function Bars()
    local bars = {}
    for _, frame in ipairs(mock.frames) do
        if frame:IsVisible() and rawget(frame, "value") then bars[#bars + 1] = frame end
    end
    return bars
end
local function Listening()
    for _, frame in ipairs(mock.frames) do
        if frame.events.UNIT_HEALTH or frame.events.UNIT_MAXHEALTH then return true end
    end
    return false
end
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    Size(3)
    assert(not Listening())
    local health, max = Secret(), Secret()
    mock.health, mock.maxHealth = { party1 = health }, { party1 = max }
    Cast(2061)
    assert(Listening() and #Bars() == 3)
    local bar = Bars()[2]
    assert(rawequal(bar.value, health) and rawequal(bar.max, max))
    mock.health.party1 = Secret()
    mock.Event("UNIT_HEALTH", "party1")
    assert(rawequal(bar.value, mock.health.party1))
    mock.maxHealth.party1 = Secret()
    mock.Event("UNIT_MAXHEALTH", "party1")
    assert(rawequal(bar.max, mock.maxHealth.party1))
    mock.health.player = 40
    mock.Event("UNIT_HEALTH", "player")
    assert(Bars()[1].value == 40)
    mock.Event("UNIT_HEALTH", "target")

    -- Dead members are marked and stay selectable.
    assert(not H.Shown("Dead"))
    mock.dead.party1 = true
    mock.Event("UNIT_HEALTH", "party1")
    assert(H.Shown("Dead") and Portraits().party1.desaturated)
    local picked = Flick(120)
    assert(#picked == 1 and picked[1].unit == "party1")

    -- Closed, nothing is followed; a new opening reads afresh.
    assert(not Listening())
    mock.dead.party1 = nil
    Cast(2061)
    assert(Listening() and not H.Shown("Dead") and not Portraits().party1.desaturated)
    Close()
    assert(not Listening())
    -- A withheld death state is left out.
    local state = Secret()
    mock.dead.party1 = state
    Cast(2061)
    assert(not H.Shown("Dead"))
    Close()
    mock.dead, mock.health, mock.maxHealth = {}, {}, {}
    -- Another UI takes the input in combat: nothing is followed or drawn.
    if combat then
        Cast(2061)
        mock.Engine(H.blocker.Show, H.blocker)
        H.Trigger("Gamepad.ShowMainMenu")
        assert(ring:IsShown() and not H.Drawn() and not Listening())
        assert(#Flick(120) == 0)
        Cast(2061, "closed")
        mock.Engine(H.blocker.Hide, H.blocker)
        H.Closed()
    end
end

-- 1.5: DEVELOPMENT.md's snippet runs as written.
mock.SetCombat(false)
Size(3)
local guide = assert(io.open("DEVELOPMENT.md", "r")):read("*a")
local example
for block in guide:gmatch("```lua\r?\n(.-)```") do
    if block:find('RunAttribute("cast"', 1, true) then example = block end
end
assert(loadstring(assert(example, "no documented cast snippet")))()
mock.Click("MyHealsButton", "LeftButton", true)
assert(ring:IsShown() and ring:GetAttribute("spell") == 2061 and H.Shown("Party"))
assert(Flick(120)[1].unit == "party1")
mock.Click("MyHealsButton", "LeftButton", true)
mock.Click("MyHealsButton", "LeftButton", true)
H.Closed()

io.write("secure party: ok\n")
