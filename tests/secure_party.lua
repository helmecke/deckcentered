-- Party wheels: registration, even shares, casting by spell, drawing and
-- health. Simulation only: see tests/lib/secure_mock.lua.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock = H.mock
-- Where the atlas sits in its file, as the client reports it.
local ATLAS = { file = 1234, leftTexCoord = 0.25, rightTexCoord = 0.75,
    topTexCoord = 0.125, bottomTexCoord = 0.625 }
-- The lit highlight's place in its file.
local LIT = { file = 4321, leftTexCoord = 0.1, rightTexCoord = 0.2, topTexCoord = 0.3, bottomTexCoord = 0.5 }
C_Texture.GetAtlasInfo = function(atlas)
    return atlas == "gamepad-radial-menu-selected" and LIT or ATLAS
end
-- Without the item pages, the Quick wheel is just the addon windows.
DeckCenteredDB.quickWheel = { consumables = false, quest = false }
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
-- Registering adds nothing to the Quick wheel.
mock.Macro("DeckCenteredQuickWheel")
assert(ring:IsShown() and H.Shown("Nothing to show") and not H.Shown("Friends"))
mock.Tap("PAD2")
H.Closed()

local eight = {}
for slot = 1, 8 do eight[slot] = { title = "Slot " .. slot, icon = slot, spell = 100 + slot } end
assert(DeckCentered:RegisterWheel(H.Spec("Full", eight)))
assert(DeckCentered:RegisterWheel(H.Spec("Other", { { title = "Other", icon = 1, spell = 9 } })))
local many = {}
for slot = 1, 9 do many[slot] = { title = "Many " .. slot, icon = slot, spell = 200 + slot } end
assert(DeckCentered:RegisterWheel(H.Spec("Many", many)))
assert(DeckCentered:RegisterWheel(H.Spec("Empty", {})))

-- Visible parts of the block above the ring: its bar, dots and prompts.
local function TopArt()
    local found = 0
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            local atlas = rawget(region, "atlas")
            if frame:IsVisible() and region.shown and (atlas == "gamepad-radial-menu-toptext"
                or atlas and atlas:match("^gamepad%-radialgamemenu%-cursorbg")
                or region.text == "LB" or region.text == "RB") then found = found + 1 end
        end
    end
    return found
end
-- The action bar rims now showing.
local function Rims()
    local found = {}
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            if frame:IsVisible() and region.shown
                and rawget(region, "atlas") == "gamepad-actionbar-circleslot-border-normal" then
                found[#found + 1] = region
            end
        end
    end
    return found
end
-- The icons of spells now showing, the middle's only.
local function SpellIcons()
    local found = {}
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            local texture = rawget(region, "texture")
            if frame:IsVisible() and region.shown and type(texture) == "number" and texture > 100000 then
                found[#found + 1] = region
            end
        end
    end
    return found
end

-- An addon's secure code: it names the spell and reads the answer.
local addon = CreateFrame("Button", "Addon", UIParent, "SecureHandlerClickTemplate")
addon:RegisterForClicks("AnyDown")
SecureHandlerSetFrameRef(addon, "wheel", launcher)
addon:SetAttribute("_onclick", [[
    local wheel = self:GetFrameRef("wheel")
    local call = self:GetAttribute("call")
    self:SetAttribute("answer",
        wheel:RunAttribute(call, self:GetAttribute("spell"), self:GetAttribute("reach")) or "nil")
]])
local function Call(call, spell, reach)
    mock.Engine(addon.SetAttribute, addon, "reach", reach)
    mock.Engine(addon.SetAttribute, addon, "call", call)
    mock.Engine(addon.SetAttribute, addon, "spell", spell)
    mock.Click("Addon", "LeftButton", true)
    return addon:GetAttribute("answer")
end
local function Cast(spell, answer, reach)
    local got = Call("cast", spell, reach)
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

-- The mock's step curve and restricted health, which the fill relies on.
do
    local function Step(...)
        local curve = C_CurveUtil.CreateCurve()
        curve:SetType(Enum.LuaCurveType.Step)
        for _, point in ipairs({ ... }) do curve:AddPoint(point[1], point[2]) end
        return curve
    end
    local low = Step({ 0, 1 }, { 0.08, 0 })
    local middle = Step({ 0, 0 }, { 0.48, 1 }, { 0.52, 0 })
    local full = Step({ 0, 0 }, { 1, 1 })
    for percent, expected in pairs({ [0] = { 1, 0, 0 }, [3] = { 1, 0, 0 }, [4] = { 1, 0, 0 },
        [50] = { 0, 1, 0 }, [99] = { 0, 0, 0 }, [100] = { 0, 0, 1 } }) do
        for _, restricted in ipairs({ false, true }) do
            mock.health.player = restricted and mock.Secret(percent) or percent
            for index, curve in ipairs({ low, middle, full }) do
                local result = UnitHealthPercent("player", true, curve)
                assert(issecretvalue(result) == restricted and mock.Reveal(result) == expected[index],
                    "curve " .. index .. " at " .. percent)
                if restricted then
                    assert(not pcall(function() return result + 0 end) and not pcall(function() return result > 0 end)
                        and not pcall(tostring, result), "a restricted result was usable")
                    local frame = CreateFrame("Frame", nil, H.blocker)
                    frame:SetAlpha(result)
                    assert(rawequal(frame.alpha, result))
                end
            end
        end
    end
    mock.health = {}
    assert(select("#", UnitClass("player")) == 0)
    mock.classes.player = "ROGUE"
    assert(select(2, UnitClass("player")) == "ROGUE" and C_ClassColor.GetClassColor("ROGUE").b == 0.41)
    mock.classes.player = mock.Secret("ROGUE")
    assert(issecretvalue(select(2, UnitClass("player"))))
    mock.classes = {}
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
    assert(ring:IsShown() and H.Drawn() and H.Shown("Spell 2061"))
    -- Nothing above the ring, and the spell's icon over its name in the hub.
    assert(not H.Shown("Friends") and TopArt() == 0, "text above a party wheel")
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            assert(not (frame:IsVisible() and region.shown
                and rawget(region, "atlas") == "gamepad-radial-menu-bottomtext"), "a bar below a party wheel")
        end
    end
    local icons = SpellIcons()
    assert(#icons == 1 and icons[1].texture == 102061, "no spell icon")
    local icon, name = icons[1], nil
    for _, region in ipairs(icon.frame.regions) do
        if region.shown and region.text == "Spell 2061" then name = region end
    end
    -- Real wrapping happens only in the client: a two-line limit and wrapping
    -- not switched off.
    assert(name.maxLines == 2, "the name is not limited to two lines")
    assert(rawget(name, "wordWrap") ~= false, "wrapping is switched off")
    -- Round like a gamepad action button: masked 3 of 38 inside it, under its rim.
    local mask = icon.masks and #icon.masks == 1 and icon.masks[1]
    assert(mask and mask.atlas == "CircleMask", "the icon is not round")
    local inset = icon.width * 3 / 38
    for point, sign in pairs({ TOPLEFT = 1, BOTTOMRIGHT = -1 }) do
        local at = mask.points[point]
        assert(at[2] == icon and at[3] == point and math.abs(at[4] - sign * inset) < 0.001
            and math.abs(at[5] + sign * inset) < 0.001, "mask " .. point)
    end
    assert(icon.width == icon.height and math.abs(icon.width - 2 * inset - 40) < 0.001, "icon size")
    assert(not rawget(icon, "coords"), "the icon is cropped besides the mask")
    local rim = Rims()
    assert(#rim == 1 and rim[1].allPoints == icon, "no action bar rim")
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
    assert(#SpellIcons() == 1 and SpellIcons()[1].texture == 100139, "the old spell's icon")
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
    assert(#SpellIcons() == 0 and #Rims() == 0 and not H.Shown("Spell 2061"), "a spell on another wheel")
    Cast(2061)
    assert(ring:GetAttribute("shares") == 3)
    -- A wheel with pages has its top block; none of it stays for a party wheel
    -- or a wheel with one page.
    H.Open("Many")
    assert(H.Shown("Main  1/2") and not H.Shown("Many") and TopArt() == 5, "no top block: " .. TopArt())
    Cast(2061)
    assert(not H.Shown("Many") and not H.Shown("Main  1/2") and TopArt() == 0 and #SpellIcons() == 1)
    H.Open("Full")
    assert(not H.Shown("Full") and not H.Shown("Main") and TopArt() == 0 and #SpellIcons() == 0)
    Cast(2061)
    Close()

    -- An empty wheel's message and the spell take turns in the hub.
    local function EmptyWheel()
        H.Open("Empty")
        assert(H.Shown("No entries") and #SpellIcons() == 0 and not H.Shown("Spell 2061"),
            "a spell beside the empty message")
    end
    EmptyWheel()
    Cast(2061)
    assert(H.Shown("Spell 2061") and #SpellIcons() == 1 and not H.Shown("No entries"),
        "the empty message beside the spell")
    EmptyWheel()
    Close()

    -- A spell without a texture shows its name alone.
    mock.untextured = { [2061] = true }
    Cast(2061)
    assert(#SpellIcons() == 0 and #Rims() == 0 and H.Shown("Spell 2061"))
    Close()
    mock.untextured = nil

    -- Icon and name are centered together, or whichever there is, and stay in
    -- the hub. "height" is the client's measure of the name.
    local function Hub(height, used)
        mock.textHeights = { ["Spell 2061"] = height }
        Cast(2061)
        local icon, name = SpellIcons()[1], nil
        for _, frame in ipairs(mock.frames) do
            for _, region in ipairs(frame.regions) do
                if frame:IsVisible() and region.text == "Spell 2061" then name = region end
            end
        end
        local top, bottom
        if icon then
            assert(icon.point[1] == "CENTER" and icon.point[3] == "CENTER" and icon.point[4] == 0)
            top, bottom = icon.point[5] + icon.height / 2, icon.point[5] - icon.height / 2
            assert(math.sqrt((icon.width / 2) ^ 2 + math.max(top, -bottom) ^ 2) <= 73, "icon outside the hub")
        end
        if name then
            assert(name.point[1] == "TOP" and name.point[3] == "CENTER" and name.point[4] == 0)
            if icon then
                assert(math.abs(bottom - name.point[5] - 2) < 0.001, "gap under the icon")
            else
                top = name.point[5]
            end
            bottom = name.point[5] - used
            assert(math.sqrt((name.width / 2) ^ 2 + math.max(top, -bottom) ^ 2) <= 73, "name outside the hub")
        end
        assert(math.abs(top + bottom) < 0.001, "off center by " .. (top + bottom) / 2)
        Close()
        mock.textHeights = nil
    end
    Hub(12, 12) -- one line
    Hub(24, 24) -- two lines
    Hub(32, 32)
    -- A measure that cannot be right counts as two lines.
    for _, height in ipairs({ 0, -4, 400, 0 / 0, math.huge, "12", false, mock.Secret(12) }) do
        Hub(height, 28)
    end
    mock.untextured = { [2061] = true }
    Hub(24, 24) -- the name alone
    mock.untextured, mock.unnamed = nil, { [2061] = true }
    Hub() -- the icon alone
    mock.unnamed = nil
    Hub(12, 12)

    -- Without the rim art the icon stays round, without a rim.
    local info = C_Texture.GetAtlasInfo
    C_Texture.GetAtlasInfo = function(atlas)
        if atlas ~= "gamepad-actionbar-circleslot-border-normal" then return info(atlas) end
    end
    Cast(2061)
    assert(#SpellIcons() == 1 and SpellIcons()[1].masks[1].atlas == "CircleMask" and #Rims() == 0)
    Close()
    C_Texture.GetAtlasInfo = info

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
local function Count(text)
    return #Regions(function(region) return region.text == text end)
end
local function Portraits()
    local found = {}
    for _, region in ipairs(Regions(function(region) return rawget(region, "portrait") end)) do
        found[region.portrait] = region
    end
    return found
end
-- The plain ring's thin rows of dark band.
local function Band()
    return Regions(function(region)
        return rawget(region, "height") == 2 and rawget(region, "point") and region.color[1] == 0
    end)
end
-- The turned pieces of the aimed share's lit border.
local function Lit()
    return Regions(function(region) return rawget(region, "offsets") and region.texture == LIT.file end)
end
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
    for _, region in ipairs(Regions(function(region)
        return rawget(region, "offsets") and region.texture == ATLAS.file
    end)) do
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
for size = 2, 5 do
    Close()
    mock.SetCombat(size % 2 == 0)
    Size(size)
    Cast(2061)
    local portraits = Portraits()
    local count = 0
    for _ in pairs(portraits) do count = count + 1 end
    assert(count == size and #Lit() == 0, "shares for " .. size)
    assert(SlotArt() == 0, "the eight-slot art shows with " .. size)
    for share = 1, size do
        local icon = portraits[units[share]]
        local x, y = icon.point[4], icon.point[5] - 10
        assert(Near(Degrees(x, y), (share - 1) * 360 / size), "share angle " .. share .. " of " .. size)
        assert(H.Shown(H.names[units[share]]))
        -- Within the space the fit reserves.
        assert(math.abs(x) + 60 <= 295 and y + 46 <= 350 and y - 36 >= -385)
    end
    CheckRing(size)
    -- Opened again with as many shares, nothing is laid out anew.
    local layouts = mock.layouts
    Close()
    Cast(2061)
    assert(mock.layouts == layouts, "laid out again")
    assert(#Lines() == 0 and #Band() == 0)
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
assert(#Lines() == 0 and #Lit() == 0 and #Sectors() == 0 and next(Portraits()) == nil)
-- And has its own art back: the ring and eight icons.
assert(SlotArt() == 9, "eight-slot art: " .. SlotArt())
assert(not H.Shown("Ann") and not H.Shown("Spell 2061") and H.Shown("Slot 1"))
assert(#Regions(function(region) return rawget(region, "portrait") end) == 0)
for _, frame in ipairs(mock.frames) do
    assert(not (frame:IsVisible() and rawget(frame, "alpha")), "a health fill is left over")
end
Close()

-- Without the atlas's data there is still a ring: a band and the dividers.
do
    local info = C_Texture.GetAtlasInfo
    C_Texture.GetAtlasInfo = function() end
    for _, size in ipairs({ 4, 2 }) do
        Size(size)
        Cast(2061)
        assert(#Sectors() == 0 and #Band() > 0 and #Lines() == size, "plain ring for " .. size)
        Close()
    end
    C_Texture.GetAtlasInfo = info
    Size(3)
    Cast(2061)
    CheckRing(3)
    assert(#Lines() == 0 and #Band() == 0)
    Close()
end

-- Health fill. A share has one picture, cut by a circle whose sides end where
-- the fills of four status bars do.
local INNER, OUTER = 78.5, 224
local function Height(level)
    return level < 25 and INNER + (OUTER - INNER) * level / 25 or OUTER + 2
end
-- The frames holding a share's picture, showing or not.
local function FillFrames()
    local found = {}
    for _, frame in ipairs(mock.frames) do
        for _, region in ipairs(frame.regions) do
            local texture = rawget(region, "texture")
            if type(texture) == "string" and texture:match("party%-share%-%d%.tga$") then
                found[#found + 1] = { frame = frame, art = region }
            end
        end
    end
    return found
end
-- Which share of "size" a picture is turned to.
local function ShareOf(art, size)
    local turns = -art.rotation / (2 * math.pi / size)
    assert(math.abs(turns - math.floor(turns + 0.5)) < 1e-9, "turned between shares")
    return math.floor(turns + 0.5) % size + 1
end
-- The radius at which a fill's circle mask cuts its picture: each side is the
-- end of the fill of a bar that runs out from the center to it.
local BARS = { RIGHT = { "LEFT", "HORIZONTAL", false }, LEFT = { "RIGHT", "HORIZONTAL", true },
    TOP = { "BOTTOM", "VERTICAL", false }, BOTTOM = { "TOP", "VERTICAL", true } }
local function Depth(fill)
    local art = fill.art
    assert(#art.masks == 1, "a fill without its mask")
    local mask = art.masks[1]
    assert(mask.texture == "Interface\\AddOns\\DeckCentered\\Art\\party-circle.tga" and mask.frame == fill.frame)
    local half
    for side, expected in pairs(BARS) do
        local point = assert(mask.points[side], "the circle has no " .. side)
        local bar = point[2].frame
        assert(point[2] == bar:GetStatusBarTexture() and point[3] == side and bar.parent == fill.frame)
        assert(bar.alpha == 0, "a bar that can be seen")
        assert(bar.point[1] == expected[1] and bar.point[2] == fill.frame and bar.point[3] == "CENTER")
        assert(bar.orientation == expected[2] and bar.reverse == expected[3], side .. " fills the wrong way")
        local length = expected[2] == "HORIZONTAL" and bar.width or bar.height
        local value = mock.Reveal(bar.value)
        local reach = length * (value - bar.min) / (bar.max - bar.min)
        assert(not half or math.abs(half - reach) < 1e-9, "not round")
        half = reach
    end
    return half * 126 / 128
end
-- The fills that can be seen, by share.
local function Fills(size)
    local fills = {}
    for _, fill in ipairs(FillFrames()) do
        if fill.frame:IsVisible() and fill.art.shown then
            local share = ShareOf(fill.art, size)
            assert(not fills[share], "two fills on share " .. share)
            fills[share] = fill
        end
    end
    return fills
end

-- Each member has one picture, turned to their share, as high as their health.
for size = 2, 5 do
    Close()
    mock.SetCombat(size % 2 == 0)
    Size(size)
    for _, percents in ipairs({ { 100, 99, 50, 4, 3 }, { 50, 100, 99, 8, 76 }, { 0, 7, 96, 12, 100 } }) do
        for share = 1, size do
            mock.health[units[share]] = mock.Secret(percents[share])
        end
        Cast(2061)
        local fills = Fills(size)
        for share = 1, size do
            local percent = percents[share]
            local level = math.max(1, math.floor(percent * 25 / 100))
            local fill = assert(fills[share], "no fill on share " .. share)
            local depth = Depth(fill)
            assert(math.abs(depth - Height(level)) < 0.01, percent .. "% reaches " .. depth)
            if percent < 100 then assert(depth <= OUTER - 5, percent .. "% reaches the rim") end
            local art = fill.art
            assert(art.texture == "Interface\\AddOns\\DeckCentered\\Art\\party-share-" .. size .. ".tga")
            assert(art.width == 512 and art.height == 512 and art.point[1] == "CENTER")
        end
        Close()
    end
    mock.health = {}
end

-- Every level: at its lower boundary, just below it, and at both ends.
do
    Size(2)
    Cast(2061)
    local function Reaches(health, level)
        mock.health.party1 = mock.Secret(health)
        mock.Event("UNIT_HEALTH", "party1")
        local depth = Depth(Fills(2)[2])
        assert(math.abs(depth - Height(level)) < 0.01,
            ("%g%% reaches %g, not level %d"):format(health, depth, level))
    end
    Reaches(0, 1)
    for level = 1, 25 do
        Reaches(level * 4, level)
        Reaches(level * 4 - 0.01, math.max(1, level - 1))
    end
    Reaches(100, 25)
    mock.health = {}
    Close()
end

-- A release must not cast on an aim whose input has gone with no event to say
-- so, not even before the slow watch's next look.
do
    local names, devices = C_GamePad.StickIndexToConfigName, C_GamePad.GetAllDeviceIDs
    local losses = {
        mapping = function() C_GamePad.StickIndexToConfigName = function() return "Movement" end end,
        device = function() C_GamePad.GetAllDeviceIDs = function() return {} end end,
    }
    Size(3)
    for _, combat in ipairs({ false, true }) do
        for name, lose in pairs(losses) do
            -- A frame between the loss and the release, or none; aiming just
            -- after a slow look, or most of the way to the next.
            for _, frame in ipairs({ true, false }) do
                for _, waited in ipairs({ 0, 0.09 }) do
                    local case = ("%s, combat %s, frame %s, after %g"):format(name, tostring(combat),
                        tostring(frame), waited)
                    mock.SetCombat(combat)
                    Cast(2061)
                    mock.Update(0.1)
                    if waited > 0 then mock.Update(waited) end
                    if frame then
                        Stick(120)
                        mock.Press(Key(120))
                        assert(ring:GetAttribute("sticky") == 2, case)
                        lose()
                        mock.Update(0.02)
                    else
                        lose()
                        Stick(120)
                        mock.Press(Key(120))
                    end
                    Stick(120, 0.3)
                    mock.Release(Key(120))
                    assert(#mock.actions == 0, "cast on a stale aim: " .. case)
                    assert(not H.Drawn(), case)
                    C_GamePad.StickIndexToConfigName, C_GamePad.GetAllDeviceIDs = names, devices
                    -- In combat the lost wheel holds the pad until the
                    -- centered stick has dropped the aim.
                    Stick(0, 0)
                    mock.Update()
                    mock.Update()
                    Close()
                    H.Closed()
                end
            end
        end
    end
    mock.SetCombat(false)
end

-- The aimed share's lit border: the stock highlight, turned and never
-- stretched, its sides on the share's dividers. Returns the pieces as
-- { from, to, art at from, art at to } in degrees.
local function LitPieces(share, size)
    local center, half = (share - 1) * 360 / size, 180 / size
    local pieces = {}
    local function Wrap(degrees) return (degrees + 180) % 360 - 180 end
    for _, region in ipairs(Lit()) do
        assert(region.width == WIDTH and region.height == HEIGHT)
        -- Masked to everything but the share, so the tint inside the art
        -- reaches neither the fill nor the missing health.
        local mask = assert(region.masks and #region.masks == 1 and region.masks[1], "an unmasked highlight")
        assert(mask.texture == "Interface\\AddOns\\DeckCentered\\Art\\party-around-" .. size .. ".tga"
            and mask.width == 512 and mask.height == 512, "the highlight's mask")
        assert(math.abs(mask.rotation + (share - 1) * 2 * math.pi / size) < 1e-9, "mask turned off the share")
        local at, art = {}, {}
        for vertex, corner in ipairs({ 1, 2, 3, 4 }) do
            local x = (corner <= 2 and -1 or 1) * WIDTH / 2 + region.offsets[vertex][1]
            local y = (vertex % 2 == 1 and 1 or -1) * HEIGHT / 2 + region.offsets[vertex][2]
            local u, v = region.coords[2 * vertex - 1], region.coords[2 * vertex]
            assert(u >= LIT.leftTexCoord - 1e-9 and u <= LIT.rightTexCoord + 1e-9
                and v >= LIT.topTexCoord - 1e-9 and v <= LIT.bottomTexCoord + 1e-9, "sampled outside the highlight")
            -- The art's middle is 150 from the center; it hangs downward.
            local artX = ((u - LIT.leftTexCoord) / (LIT.rightTexCoord - LIT.leftTexCoord) - 0.5) * 169
            local artY = 150 - 165 / 2 + (v - LIT.topTexCoord) / (LIT.bottomTexCoord - LIT.topTexCoord) * 165
            assert(math.abs(math.sqrt(x * x + y * y) - math.sqrt(artX * artX + artY * artY)) < 0.001,
                "the highlight is stretched or off its rim and hub")
            assert(math.sqrt(x * x + y * y) < 256, "the highlight reaches past its mask")
            at[vertex], art[vertex] = Wrap(Degrees(x, y) - center), math.deg(math.atan2(artX, artY))
        end
        -- Rigid: the art is turned as it is, or mirrored.
        local way = math.abs(Wrap(at[1] - art[1]) - Wrap(at[2] - art[2])) < 0.001 and 1 or -1
        for vertex = 2, 4 do
            assert(math.abs(Wrap((at[vertex] - way * art[vertex]) - (at[1] - way * art[1]))) < 0.001, "bent")
        end
        -- Upper vertices lie counterclockwise of lower ones.
        assert(Wrap(at[2] - at[1]) > 0 and Wrap(at[4] - at[3]) > 0, "a flipped piece")
        pieces[#pieces + 1] = { at = at, art = art, way = way }
    end
    local sides, arcs = {}, {}
    for _, piece in ipairs(pieces) do
        local widest = math.max(math.abs(piece.art[1]), math.abs(piece.art[2]))
        if widest > 30 then sides[#sides + 1] = piece else arcs[#arcs + 1] = piece end
    end
    assert(#sides == 2, "sides: " .. #sides)
    for _, side in ipairs(sides) do
        -- As drawn, the art's divider, 22.5 degrees off its middle, on the
        -- share's own.
        local art = side.art[1] + side.art[2] > 0 and 1 or -1
        assert(side.way == -1 and math.abs(Wrap(side.at[1] + side.art[1] + art * (half - 22.5))) < 0.001,
            "a side is off its divider")
    end
    table.sort(arcs, function(a, b) return math.min(a.at[1], a.at[2]) < math.min(b.at[1], b.at[2]) end)
    -- From side to side without gap or overlap, the same art on both edges.
    local from, shown = -half + 9.5, 13
    for _, arc in ipairs(arcs) do
        local low, high = 1, 2
        if arc.at[1] > arc.at[2] then low, high = 2, 1 end
        assert(math.abs(arc.at[low] - from) < 0.001, "gap or overlap at " .. from)
        assert(math.abs(arc.art[low] - shown) < 0.001, "seam at " .. from)
        assert(math.abs(arc.art[low]) <= 13.001 and math.abs(arc.art[high]) <= 13.001)
        from, shown = arc.at[high], arc.art[high]
    end
    assert(math.abs(from - (half - 9.5)) < 0.001 and math.abs(shown + 13) < 0.001, "short of the far side")
    return pieces
end

-- Back to front: ring art, lit border, fill, then portraits and text.
mock.SetCombat(false)
for size = 2, 5 do
    Size(size)
    mock.dead.party1 = true
    Cast(2061, nil, "dead")
    local base = assert(Regions(function(region) return rawget(region, "texture") == ATLAS.file end)[1])
        .frame:GetFrameLevel()
    local top = Portraits().player.frame
    for _, fill in pairs(Fills(size)) do
        assert(fill.frame:GetFrameLevel() == base + 2)
    end
    assert(top:GetFrameLevel() == base + 3)
    local names, dead = 0, nil
    for _, region in ipairs(top.regions) do
        for share = 1, size do
            if region.shown and region.text == H.names[units[share]] then
                names = names + 1
                local color = region.textColor
                assert(region.flags == "OUTLINE" and color[1] == 1 and color[2] == 1 and color[3] == 1)
                local x, y = region.point[4], region.point[5] + 24
                assert(Near(Degrees(x, y), (share - 1) * 360 / size)
                    and math.abs(math.sqrt(x * x + y * y) - 150) < 0.01, "name of share " .. share)
                local icon = Portraits()[units[share]]
                assert(icon.frame == top and math.abs(icon.point[4] - x) < 0.01
                    and math.abs(icon.point[5] - 10 - y) < 0.01)
            end
        end
        if region.shown and region.text == "Dead" then dead = region end
    end
    assert(names == size, "names on top: " .. names)
    assert(dead and rawequal(dead.point[2], Portraits().party1), "\"Dead\" is not over the portrait")
    mock.dead = {}
    Close()
    Cast(2061)

    -- Only the aimed share is lit, and the fill keeps its color.
    local colors = {}
    for _, fill in pairs(Fills(size)) do colors[fill.art] = table.concat(fill.art.vertexColor, " ") end
    for share = 1, size do
        assert(#Lit() == 0, "lit without an aim")
        Stick((share - 1) * 360 / size)
        mock.Press(Key((share - 1) * 360 / size))
        assert(ring:GetAttribute("sticky") == share)
        local layouts = mock.layouts
        LitPieces(share, size)
        for _, region in ipairs(Lit()) do
            assert(region.frame:GetFrameLevel() == base + 1, "the lit border is not under the fill")
        end
        for art, color in pairs(colors) do
            assert(table.concat(art.vertexColor, " ") == color, "a share was tinted")
        end
        mock.Event("UNIT_HEALTH", units[share])
        assert(mock.layouts == layouts, "a health event laid something out")
        -- The aimed member's name is on their share only, not again below.
        assert(Count(H.names[units[share]]) == 1, "the aimed name shows again")
        Close()
        Cast(2061)
    end
    -- It moves with the aim.
    Stick(0)
    mock.Press("PADRSTICKUP")
    LitPieces(1, size)
    for _, degrees in ipairs({ 70, 140, 180 }) do
        Stick(math.min(degrees, 360 / size))
        mock.Update()
    end
    local aimed = ring:GetAttribute("sticky")
    assert(aimed ~= 1)
    LitPieces(aimed, size)
    Close()
end

-- Without the highlight's data the aim still shows: two lines along the share.
do
    local info = C_Texture.GetAtlasInfo
    C_Texture.GetAtlasInfo = function(atlas)
        if atlas ~= "gamepad-radial-menu-selected" then return info(atlas) end
    end
    Size(3)
    Cast(2061)
    assert(#Lines() == 0)
    Stick(120)
    mock.Press(Key(120))
    assert(#Lit() == 0 and #Lines() == 2)
    for _, line in ipairs(Lines()) do
        for _, point in ipairs({ line.from, line.to }) do
            local x, y = point[3], point[4]
            assert(math.abs((Degrees(x, y) - 120 + 180) % 360 - 180) < 60, "a line outside the share")
        end
    end
    Close()
    C_Texture.GetAtlasInfo = info
end

-- A later piece that fails takes the earlier ones off again.
for failed = 2, 4 do
    Size(3)
    Cast(2061)
    local loads = 0
    mock.unloadable = { [LIT.file] = function()
        loads = loads + 1
        return loads == failed
    end }
    Stick(120)
    mock.Press(Key(120))
    assert(loads == failed and #Lit() == 0 and #Lines() == 2, "a partial border beside the lines: " .. failed)
    Close()
    mock.unloadable = nil
end

-- The same where the data is there but a picture does not load.
for _, asset in ipairs({ LIT.file, "Interface\\AddOns\\DeckCentered\\Art\\party-around-3.tga" }) do
    mock.unloadable = { [asset] = true }
    Size(3)
    Cast(2061)
    Stick(120)
    mock.Press(Key(120))
    assert(ring:GetAttribute("sticky") == 2)
    assert(#Lit() == 0 and #Lines() == 2, "no mark without " .. asset)
    Close()
    mock.unloadable = nil
    Cast(2061)
    Stick(120)
    mock.Press(Key(120))
    assert(#Lines() == 0)
    LitPieces(2, 3)
    Close()
end

-- The fill has the class color, or green when the class is withheld or unknown.
mock.SetCombat(false)
Size(5)
mock.classes = { player = "ROGUE", party1 = "DRUID", party2 = mock.Secret("MAGE"), party4 = "NEWCLASS" }
local function CheckColors(expected)
    for share, fill in ipairs(Fills(#expected)) do
        local color, drawn = expected[share], fill.art.vertexColor
        assert(drawn[1] == color[1] and drawn[2] == color[2] and drawn[3] == color[3] and drawn[4] == 0.75,
            "color of share " .. share)
    end
end
local green = { 0.1, 0.8, 0.2 }
Cast(2061)
CheckColors({ { 1, 0.96, 0.41 }, { 1, 0.49, 0.04 }, green, green, green })
Close()
-- The next opening takes the class of whoever holds the position then.
mock.classes = { player = "PRIEST", party2 = "MAGE" }
Cast(2061)
CheckColors({ { 1, 1, 1 }, green, { 0.25, 0.78, 0.92 }, green, green })
Close()
mock.classes = {}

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
    mock.health, mock.maxHealth = { party1 = mock.Secret(50) }, { party1 = mock.Secret(100) }
    Cast(2061)
    assert(Listening())
    assert(math.abs(Depth(Fills(3)[2]) - (Height(12))) < 0.01)
    local layouts = mock.layouts
    mock.health.party1 = mock.Secret(20)
    mock.Event("UNIT_HEALTH", "party1")
    assert(math.abs(Depth(Fills(3)[2]) - (Height(5))) < 0.01)
    mock.maxHealth.party1 = mock.Secret(20)
    mock.Event("UNIT_MAXHEALTH", "party1")
    assert(math.abs(Depth(Fills(3)[2]) - Height(25)) < 0.01)
    mock.health.player = 40
    mock.Event("UNIT_HEALTH", "player")
    assert(math.abs(Depth(Fills(3)[1]) - (Height(10))) < 0.01)
    mock.Event("UNIT_HEALTH", "target")
    assert(mock.layouts == layouts, "a health event laid something out")
    Close()
    assert(not Listening())
    Cast(2061)
    assert(Listening() and mock.layouts == layouts, "laid out again")

    -- Dead members have no fill and are marked.
    assert(not H.Shown("Dead"))
    mock.dead.party1 = true
    mock.Event("UNIT_HEALTH", "party1")
    assert(H.Shown("Dead") and Portraits().party1.desaturated)
    local fills = Fills(3)
    assert(fills[1] and not fills[2] and fills[3], "a dead member has a fill")
    assert(#Flick(120) == 0 and ring:IsShown(), "a heal picked a dead member")
    Close()
    Cast(2006, nil, "dead")
    local picked = Flick(120)
    assert(#picked == 1 and picked[1].unit == "party1")

    -- Closed, nothing is followed; a new opening reads afresh.
    assert(not Listening())
    mock.dead.party1 = nil
    Cast(2061)
    assert(Listening() and not H.Shown("Dead") and not Portraits().party1.desaturated and Fills(3)[2])
    -- A member who left has no fill and no mark until the wheel closes.
    mock.dead.party1 = true
    mock.Event("UNIT_HEALTH", "party1")
    mock.units.party1 = nil
    mock.Event("UNIT_HEALTH", "party1")
    assert(not Fills(3)[2] and not H.Shown("Dead") and not Portraits().party1.desaturated)
    assert(Fills(3)[1] and Fills(3)[3])
    mock.units.party1 = true
    Close()
    assert(not Listening())
    -- A withheld death state counts as alive.
    mock.dead.party1 = mock.Secret(true)
    Cast(2061)
    assert(not H.Shown("Dead") and Fills(3)[2])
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

-- A pick the game would have no target for is refused: nothing is cast, on
-- the player neither, and the wheel stays open.
assert(DeckCentered:RegisterWheel(H.Spec("Units", { { title = "Ann", icon = 1, unit = "party1", spell = 77 } })))
-- One spring back after a refusal: the stick's own press and release.
local function Spring(degrees, length, release)
    Stick(degrees, length)
    mock.Press(Key(degrees))
    Stick(degrees, release or 0.3)
    mock.Release(Key(degrees))
end
local function Rest(ticks)
    Stick(0, 0)
    for _ = 1, ticks or 2 do mock.Update() end
end
-- Refused: nothing at all is cast or even handed to the game.
local function Kept(what)
    assert(#mock.actions == 0 and #mock.refusals == 0 and ring:IsShown() and H.Drawn(), what)
end
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)

    -- A normal next flick casts at once, however far the stick sprang back.
    for _, length in ipairs({ 0.3, 0.6, 1 }) do
        Size(3)
        Close()
        mock.assist = { party1 = false }
        Cast(2061)
        Flick(120, 300, length)
        Kept("not assistable, sprung to " .. length)
        local actions = Flick(240)
        assert(#actions == 1 and actions[1].unit == "party2", "the next flick at " .. length)
        H.Closed()
    end

    -- A spring back with its own press and release picks nothing, with two to
    -- five shares, also onto the player's share.
    for size = 2, 5 do
        Size(size)
        for share = 2, size do
            local angle = (share - 1) * 360 / size
            local back = (angle + 180) % 360
            mock.assist = { [units[share]] = false }
            for _, case in ipairs({ { 0.6 }, { 1 }, { 1, 1 }, { 0.15 }, { 0.6, nil, true }, { 1, 1, true } }) do
                local length, release, ticked = case[1], case[2], case[3]
                local what = ("%d shares, share %d, sprung to %g, release %s, ticked %s"):format(
                    size, share, length, tostring(release), tostring(ticked))
                Close()
                Cast(2061)
                Flick(angle, back, 0.3)
                -- A single tick at center, as when the stick crosses it.
                if ticked then Rest(1) end
                -- 0.15: too near the center to read, so the pressed direction.
                Spring(back, length, release)
                Kept(what)
                if size > 2 then
                    -- The next aim still works at once.
                    local other = share % size + 1
                    local actions = Flick((other - 1) * 360 / size)
                    assert(#actions == 1 and actions[1].unit == units[other], "the next aim: " .. what)
                else
                    Rest()
                    assert(#Flick(0) == 1, "the next aim: " .. what)
                end
                H.Closed()
            end
        end
    end

    -- A deliberate flick to the opposite side waits for two ticks at rest with
    -- no press between.
    Size(2)
    mock.assist = { party1 = false }
    Close()
    Cast(2061)
    Flick(180)
    Rest(1)
    assert(#Flick(0) == 0, "one tick at rest sufficed")
    Kept("opposite, one tick")
    Rest(1)
    mock.Press(Key(0))
    mock.Release(Key(0))
    Rest(1)
    assert(#Flick(0) == 0, "ticks with a press between counted")
    Rest()
    local actions = Flick(0)
    assert(#actions == 1 and actions[1].unit == "player", "opposite after rest")
    H.Closed()
    -- Closed and opened again, it casts at once.
    Cast(2061)
    Flick(180)
    Close()
    Cast(2061)
    assert(#Flick(0) == 1, "a refused aim outlived its wheel")
    H.Closed()
    -- So does another wheel opened in its place.
    Cast(2061)
    Flick(180)
    Rest(0)
    H.Open("Full")
    assert(#Flick(0) == 1, "a refused aim crossed to another wheel")
    H.Closed()

    -- B and the same spell close.
    Size(3)
    Close()
    mock.assist = { party1 = false }
    Cast(2061)
    Flick(120)
    mock.Tap("PAD2")
    H.Closed()
    Cast(2061)
    Flick(120)
    Cast(2061, "closed")
    H.Closed()
    assert(#mock.actions == 0)

    -- What each reach lets the game be handed. { standing, reaches that pass }
    local standings = {
        living = { {}, { "nil", "harm", "dead", "any" } },
        hostile = { { assist = false, attack = true }, { "harm", "any" } },
        unassistable = { { assist = false }, { "any" } },
        restricted = { { assist = mock.Secret(false) }, { "any" } },
        dead = { { assist = false, dead = true }, { "dead", "any" } },
        ["assistable dead"] = { { dead = true }, { "dead", "any" } },
        ghost = { { assist = false, ghost = true }, { "dead", "any" } },
        ["assistable ghost"] = { { ghost = true }, { "dead", "any" } },
    }
    for name, standing in pairs(standings) do
        local passes = {}
        for _, reach in ipairs(standing[2]) do passes[reach] = true end
        for _, reach in ipairs({ "nil", "harm", "dead", "any" }) do
            Close()
            mock.assist, mock.attack, mock.dead, mock.ghost = {}, {}, {}, {}
            for switch, value in pairs(standing[1]) do mock[switch].party1 = value end
            Cast(2061, nil, reach ~= "nil" and reach or nil)
            local picked = Flick(120)
            if passes[reach] then
                assert(#picked == 1 and picked[1].unit == "party1", name .. " refused for " .. reach)
                H.Closed()
            else
                assert(#picked == 0 and ring:IsShown(), name .. " picked for " .. reach)
                Kept(name .. " for " .. reach)
            end
        end
    end
    mock.assist, mock.attack, mock.dead, mock.ghost = {}, {}, {}, {}

    -- The reach is the named spell's: a switch writes it anew, without one too.
    Close()
    mock.dead.party1 = true
    Cast(2061, nil, "any")
    Cast(2062)
    assert(#Flick(120) == 0)
    Cast(2006, nil, "dead")
    assert(#Flick(120) == 1)
    Cast(2006, nil, "dead")
    Close()
    Cast(2061)
    assert(#Flick(120) == 0, "a reach outlived its spell")
    mock.dead = {}

    -- The player always passes.
    Close()
    mock.assist.player, mock.dead.player, mock.ghost.player = false, true, true
    Cast(2061)
    local own = Flick(0)
    assert(#own == 1 and own[1].unit == "player", "the player was refused")
    mock.assist, mock.dead, mock.ghost = {}, {}, {}

    -- An emptied position still closes the wheel.
    Close()
    Cast(2061)
    mock.units.party2, mock.assist.party2 = nil, false
    assert(#Flick(240) == 0)
    H.Closed()
    mock.units.party2, mock.assist = true, {}

    -- Checked at release: the member can change while the stick is held.
    Close()
    Cast(2061)
    Stick(120)
    mock.Press(Key(120))
    mock.assist.party1 = false
    Stick(120, 0.3)
    mock.Release(Key(120))
    Kept("unassistable between press and release")
    mock.assist = {}

    -- Other wheels are as they were, whoever their units are.
    mock.assist.party1, mock.dead.party1 = false, true
    for _, id in ipairs({ "Units", "Full" }) do
        Close()
        H.Open(id)
        local picked = Flick(0)
        assert(#picked == 1 and picked[1].unit == (id == "Units" and "party1" or nil), id .. " changed")
        H.Closed()
    end
    mock.assist, mock.dead = {}, {}
end
mock.SetCombat(false)
Close()

-- A spring back read near the center counts by its pressed directions, and a
-- diagonal one presses two, either of them well under 135 degrees from the
-- refused aim. So each direction more than 90 degrees from it is ignored, alone
-- or both together.
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    for size = 2, 5 do
        Size(size)
        for share = 2, size do
            local angle = (share - 1) * 360 / size
            local far = {}
            for cardinal = 0, 270, 90 do
                if math.abs((cardinal - angle + 180) % 360 - 180) > 90.5 then far[#far + 1] = Key(cardinal) end
            end
            local presses = {}
            for _, key in ipairs(far) do presses[#presses + 1] = { key } end
            if far[2] then
                presses[#presses + 1] = { far[1], far[2] }
                presses[#presses + 1] = { far[2], far[1] }
            end
            mock.assist = { [units[share]] = false }
            for _, keys in ipairs(presses) do
                local what = ("%d shares, share %d, %s, combat %s"):format(size, share,
                    table.concat(keys, "+"), tostring(combat))
                Close()
                Cast(2061)
                Flick(angle)
                Stick((angle + 180) % 360, 0.15)
                for _, key in ipairs(keys) do mock.Press(key) end
                assert(ring:GetAttribute("sticky") == nil and #Lit() == 0, "aimed: " .. what)
                for _, key in ipairs(keys) do mock.Release(key) end
                Kept(what)
            end
        end
    end
    mock.assist = {}
end
mock.SetCombat(false)
Close()

-- A flick read near the center leaves its pressed direction as the refused aim,
-- and a spring back read there may press one exactly 90 degrees from it, where
-- the cosine is 0 but for rounding.
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    for size = 2, 5 do
        Size(size)
        for cardinal = 0, 270, 90 do
            for _, turn in ipairs({ -90, 90 }) do
                local what = ("%d shares, %d then %d, combat %s"):format(size, cardinal,
                    (cardinal + turn) % 360, tostring(combat))
                mock.assist = {}
                Close()
                Cast(2061)
                Stick(0, 0)
                mock.Press(Key(cardinal))
                local share = ring:GetAttribute("sticky")
                -- The player's own share is never refused.
                if share ~= 1 then
                    mock.assist[units[share]] = false
                    mock.Release(Key(cardinal))
                    Kept("the flick: " .. what)
                    mock.Press(Key((cardinal + turn) % 360))
                    mock.Release(Key((cardinal + turn) % 360))
                    Kept(what)
                end
            end
        end
    end
    mock.assist = {}
end
mock.SetCombat(false)
Close()

-- A second refusal starts the two ticks at rest anew, also when a tick saw the
-- stick centered between its press and release.
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    Size(3)
    Close()
    mock.assist = { party1 = false }
    Cast(2061)
    Flick(120)
    Stick(120)
    mock.Press(Key(120))
    Rest(1)
    mock.Release(Key(120))
    Rest(1)
    Spring(300, 1)
    Kept("one tick after a second refusal, combat " .. tostring(combat))
    mock.assist = {}
end
mock.SetCombat(false)
Close()

-- An ignored press lights nothing, also when the stick turns on to a reachable
-- share and one of two held directions is let go: what is lit is what is picked.
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    for _, turned in ipairs({ 320, 240 }) do
        for first = 1, 2 do
            local what = ("turned to %d, release %d, combat %s"):format(turned, first, tostring(combat))
            Size(3)
            Close()
            mock.assist = { party1 = false }
            Cast(2061)
            Flick(120)
            local held = { "PADRSTICKLEFT", "PADRSTICKUP" }
            Stick(320)
            mock.Press(held[1])
            mock.Press(held[2])
            Stick(turned)
            mock.Update()
            mock.Release(held[first])
            assert(ring:GetAttribute("sticky") == nil and #Lit() == 0, "lit without a pick: " .. what)
            mock.Release(held[3 - first])
            Kept(what)
        end
    end
    mock.assist = {}
end
mock.SetCombat(false)
Close()

-- A member out of reach is drawn grey, never lit, while the wheel stays open.
local GREY, WHITE = "0.5 0.5 0.5", "1 1 1"
-- The fill's color, the name's color, the portrait, the health reached and
-- "Dead" of share 2 of 3.
local function Share()
    local fill, name = Fills(3)[2], nil
    for _, region in ipairs(Portraits().player.frame.regions) do
        if region.text == "Ann" then name = region end
    end
    return fill and table.concat(fill.art.vertexColor, " ", 1, 3), table.concat(name.textColor, " "),
        Portraits().party1.desaturated and true or false, fill and Depth(fill), H.Shown("Dead")
end
local function Aimed()
    Stick(120)
    mock.Press(Key(120))
    local count = #Lit()
    Stick(0, 0)
    -- Ended without a pick: the same spell closes.
    mock.Tap("PAD2")
    mock.held = {}
    return count > 0
end
local rogue = "1 0.96 0.41"
mock.classes = { party1 = "ROGUE" }
local ways = {
    ["too far"] = { "range", false }, unseen = { "visible", false }, offline = { "connected", false },
    phased = { "phase", 0 }, unassistable = { "assist", false }, ghost = { "ghost", true },
}
local function Plain()
    mock.assist, mock.attack, mock.connected, mock.visible, mock.phase, mock.range, mock.dead, mock.ghost
        = {}, {}, {}, {}, {}, {}, {}, {}
end
for _, combat in ipairs({ false, true }) do
    mock.SetCombat(combat)
    Size(3)
    Close()
    Plain()
    mock.health.party1 = 50
    for name, way in pairs(ways) do
        Plain()
        Cast(2061)
        local color, text, greyed, depth = Share()
        assert(color == rogue and text == WHITE and not greyed, "colored before " .. name)
        -- While open: grey at the same depth, not lit.
        mock[way[1]].party1 = way[2]
        mock.Update(0.1)
        local now, nameColor, portrait, reached = Share()
        assert(nameColor == GREY and portrait, name .. " is not grey")
        if way[1] ~= "ghost" then
            assert(now == GREY and math.abs(reached - depth) < 0.01, name .. " fill")
        end
        -- Health events keep the grey.
        mock.health.party1 = 20
        mock.Event("UNIT_HEALTH", "party1")
        local after, afterName, afterPortrait = Share()
        assert(afterName == GREY and afterPortrait and (after == nil or after == GREY), name .. " after health")
        mock.health.party1 = 50
        mock.Event("UNIT_HEALTH", "party1")
        -- Back within reach: color again, without reopening.
        mock[way[1]].party1 = nil
        mock.Update(0.1)
        local back, backName, backPortrait = Share()
        assert(back == rogue and backName == WHITE and not backPortrait, name .. " did not come back")
        Close()
        -- At opening, and never lit.
        mock[way[1]].party1 = way[2]
        Cast(2061)
        assert(select(2, Share()) == GREY, name .. " at opening")
        assert(not Aimed(), name .. " was lit")
        Close()
        Plain()
    end
    -- The light goes and returns under a held aim.
    Cast(2061)
    Stick(120)
    mock.Press(Key(120))
    assert(#Lit() > 0)
    mock.range.party1 = false
    mock.Update(0.1)
    assert(#Lit() == 0, "a member moved away stayed lit")
    mock.range.party1 = nil
    mock.Update(0.1)
    assert(#Lit() > 0, "a member back in range is not lit")
    Close()

    -- A dead member: "Dead" stays, grey for a heal, pickable for a resurrection
    -- within range and grey beyond it.
    mock.dead.party1 = true
    Cast(2061)
    local _, name, _, _, dead = Share()
    assert(name == GREY and dead and not Fills(3)[2], "a dead member for a heal")
    -- A switch of spell re-reads.
    Cast(2006, nil, "dead")
    _, name, _, _, dead = Share()
    assert(name == WHITE and dead and Portraits().party1.desaturated and Aimed(), "a resurrection")
    Cast(2006, nil, "dead")
    mock.range.party1 = false
    mock.Update(0.1)
    _, name, _, _, dead = Share()
    assert(name == GREY and dead and not Aimed(), "a dead member out of range")
    Plain()
    -- Ritual of Summoning: only offline and a missing member stop it.
    mock.assist.party1, mock.visible.party1, mock.phase.party1, mock.range.party1 = false, false, 1, false
    Close()
    Cast(698, nil, "any")
    assert(select(2, Share()) == WHITE, "the ritual greyed a far member")
    mock.connected.party1 = false
    mock.Update(0.1)
    assert(select(2, Share()) == GREY, "the ritual did not grey an offline member")
    Plain()

    -- No answer and a restricted one keep the member colored and lit.
    for _, switch in ipairs({ "range", "assist", "connected", "visible", "phase", "attack" }) do
        for _, value in ipairs({ "none", mock.Secret(switch == "phase" and 1 or false) }) do
            if not (switch == "phase" and value == "none") then
                Close()
                Plain()
                mock[switch].party1 = value
                if switch == "attack" then mock.assist.party1 = false end
                Cast(2061, nil, switch == "attack" and "harm" or nil)
                assert(select(2, Share()) == WHITE or value == "none" and switch == "attack",
                    switch .. " greyed on no answer")
            end
        end
    end
    Close()
    Plain()
    mock.dead.party1 = mock.Secret(true)
    Cast(2061)
    assert(select(2, Share()) == WHITE, "a restricted death greyed")
    Close()
    -- The player is never greyed.
    Plain()
    mock.assist.player, mock.range.player, mock.connected.player, mock.dead.player = false, false, false, true
    Cast(2061)
    for _, region in ipairs(Portraits().player.frame.regions) do
        if region.text == "Me" then assert(table.concat(region.textColor, " ") == WHITE, "the player is grey") end
    end
    assert(Fills(3)[1] == nil or table.concat(Fills(3)[1].art.vertexColor, " ", 1, 3) ~= GREY)
    Close()
    Plain()
end
mock.classes, mock.health = {}, {}
mock.SetCombat(false)
Close()

-- Range and sight reach the ring as marks, which it honors outside combat
-- only. Share 2 is party1 at 120 degrees, share 3 party2 at 240.
local function Both(actions, unit)
    return #actions == 1 and actions[1].unit == unit and #mock.refusals == 0
end
local function Mark() return ring:GetAttribute("far-party1") end
mock.SetCombat(false)
Size(3)
Close()
Plain()
Cast(2061)
assert(Mark() == nil, "a mark without cause")
Close()

-- Outside combat a pick on a member too far keeps the wheel open.
mock.range.party1 = false
Cast(2061)
assert(Mark() == true)
mock.refusals = {}
assert(#Flick(120) == 0)
Kept("too far outside combat")
assert(Both(Flick(240), "party2"), "the next flick")
H.Closed()
Cast(2061)
Flick(120)
mock.Tap("PAD2")
H.Closed()
Cast(2061)
Flick(120)
Cast(2061, "closed")
H.Closed()
-- A pet's fight changes nothing.
mock.petCombat = true
Cast(2061)
assert(#Flick(120) == 0)
Kept("too far while the pet fights")
Close()
mock.petCombat = nil
Plain()

-- Moving out of range between press and release casts nothing.
Cast(2061)
Stick(120)
mock.Press(Key(120))
mock.range.party1 = false
mock.Update(0.1)
Stick(120, 0.3)
mock.Release(Key(120))
Kept("moved away while held")
Close()

-- A whole flick between two frames right after opening casts nothing.
Cast(2061)
Stick(120)
mock.Press(Key(120))
Stick(120, 0.3)
mock.Release(Key(120))
Kept("flicked before a frame")
Close()

-- A heal on a member who is not drawn, offline or phased casts nothing: outside
-- combat by the mark alone, in combat only if the game also calls them
-- unassistable.
for switch, value in pairs({ visible = false, connected = false, phase = 1 }) do
    for _, combat in ipairs({ false, true }) do
        mock.SetCombat(combat)
        Plain()
        mock[switch].party1 = value
        if combat then mock.assist.party1 = false end
        Close()
        Cast(2061)
        mock.refusals = {}
        assert(#Flick(120) == 0)
        Kept(("%s, combat %s"):format(switch, tostring(combat)))
        Close()
    end
end
mock.SetCombat(false)
Plain()

-- An offline member is not picked for the ritual outside combat; in combat the
-- pick goes to that member alone.
Plain()
mock.connected.party1 = false
Cast(698, nil, "any")
assert(#Flick(120) == 0)
Kept("an offline member for the ritual")
Close()
mock.SetCombat(true)
Cast(698, nil, "any")
assert(Both(Flick(120), "party1"), "an offline member for the ritual in combat")
H.Closed()
mock.SetCombat(false)

-- In combat a pick on a member too far closes the wheel; the game refuses it
-- for that member, and nothing is cast.
Plain()
mock.SetCombat(true)
mock.range.party1 = false
Cast(2061)
mock.refusals = {}
local actions = Flick(120)
assert(#actions == 0 and #mock.refusals == 1 and mock.refusals[1].unit == "party1"
    and mock.refusals[1].value == 2061, "too far in combat")
H.Closed()
mock.refusals = {}
-- Also moving out of range while the stick is held.
Plain()
Cast(2061)
Stick(120)
mock.Press(Key(120))
mock.range.party1 = false
mock.Update(0.1)
Stick(120, 0.3)
mock.Release(Key(120))
assert(#mock.actions == 0 and #mock.refusals == 1 and mock.refusals[1].unit == "party1")
H.Closed()
mock.refusals = {}
mock.SetCombat(false)

-- A mark from before a fight does not count in it.
Plain()
mock.range.party1 = false
Cast(2061)
Close()
mock.SetCombat(true)
mock.range.party1 = nil
assert(Mark() == true, "no mark to ignore")
Cast(2061)
assert(Mark() == true, "written in combat")
assert(Both(Flick(120), "party1"), "a mark counted in combat")
H.Closed()
mock.SetCombat(false)

-- Nor while the ring still says combat after the fight ended.
Plain()
mock.range.party1 = false
Cast(2061)
Close()
mock.SetCombat(true)
mock.range.party1 = nil
Cast(2061)
Stick(120)
mock.Press(Key(120))
mock.combat = false
assert(ring:GetAttribute("state-combat") == "combat" and Mark() == true)
Stick(120, 0.3)
mock.Release(Key(120))
assert(Both(mock.actions, "party1"), "a mark counted before the ring saw the fight end")
mock.actions = {}
H.Closed()
mock.SetCombat(false)

-- Nor in a fight the ring has not seen start: "[combat]" says it first.
Plain()
mock.range.party1 = false
Cast(2061)
mock.range.party1 = nil
mock.combat = true
Stick(120)
mock.Press(Key(120))
assert(ring:GetAttribute("state-combat") == "normal" and Mark() == true)
Stick(120, 0.3)
mock.Release(Key(120))
assert(Both(mock.actions, "party1"), "a mark counted before the ring saw the fight start")
mock.actions = {}
H.Closed()
mock.SetCombat(false)

-- The wheel open across the fight's end: the marks are fresh at once.
Plain()
Cast(2061)
Close()
mock.SetCombat(true)
mock.range.party1 = false
Cast(2061)
assert(Mark() ~= true)
mock.SetCombat(false)
assert(Mark() == true, "the fight's end read nothing")
assert(#Flick(120) == 0)
Kept("too far after the fight")
Close()
-- And a member back in range is picked, without a look in between.
mock.range.party1 = false
Cast(2061)
mock.SetCombat(true)
mock.range.party1 = nil
mock.SetCombat(false)
assert(Mark() == nil and Both(Flick(120), "party1"), "a mark outlived the fight")
H.Closed()

-- Open before a fight and again in it: nobody in range is refused.
Plain()
mock.range.party1 = false
Cast(2061)
Close()
mock.range.party1 = nil
mock.SetCombat(true)
Cast(2061)
assert(Both(Flick(120), "party1"), "refused from an old mark")
H.Closed()
mock.SetCombat(false)
Plain()
Close()

-- A released member's ghost may stand far from the corpse a resurrection goes
-- on, so for "dead" only being offline counts against them; the game decides.
-- A dead member who has not released keeps the full check.
local AWAY = { { "range", false }, { "visible", false }, { "phase", 1 } }
for _, combat in ipairs({ false, true }) do
    for _, way in ipairs(AWAY) do
        local what = way[1] .. ", combat " .. tostring(combat)
        mock.SetCombat(combat)
        Plain()
        Close()
        mock.assist.party1, mock.ghost.party1, mock[way[1]].party1 = false, true, way[2]
        Cast(2006, nil, "dead")
        assert(select(2, Share()) == WHITE and (combat or Mark() == nil), "a far ghost greyed: " .. what)
        mock.refusals = {}
        local actions = Flick(120)
        local handed = actions[1] or mock.refusals[1]
        assert(#actions + #mock.refusals == 1 and handed.unit == "party1", "a far ghost kept: " .. what)
        H.Closed()
        mock.refusals = {}
        -- For a heal the ghost is as out of reach as before.
        Cast(2061)
        assert(select(2, Share()) == GREY and #Flick(120) == 0, "a ghost healed: " .. what)
        Kept("a heal on a far ghost: " .. what)
        Close()
    end
    -- An offline ghost is grey, and only in combat handed to the game.
    Plain()
    mock.assist.party1, mock.ghost.party1, mock.connected.party1 = false, true, false
    Cast(2006, nil, "dead")
    assert(select(2, Share()) == GREY and (combat or Mark() == true), "an offline ghost, combat " .. tostring(combat))
    local actions = Flick(120)
    if combat then
        assert(Both(actions, "party1"), "an offline ghost in combat")
        H.Closed()
    else
        assert(#actions == 0)
        Kept("an offline ghost")
        Close()
    end
end
-- Not released: far is out of reach.
mock.SetCombat(false)
for _, way in ipairs(AWAY) do
    Plain()
    Close()
    mock.assist.party1, mock.dead.party1, mock[way[1]].party1 = false, true, way[2]
    Cast(2006, nil, "dead")
    assert(select(2, Share()) == GREY and Mark() == true and #Flick(120) == 0, "a dead member, " .. way[1])
    Kept("a far dead member, " .. way[1])
end
Plain()
Close()

-- Range is the named spell's own, also after a switch.
Plain()
Close()
mock.asked = {}
for _, spell in ipairs({ 2061, 139 }) do
    Cast(spell)
    assert(mock.asked.party1 == spell and mock.asked.party2 == spell,
        "range asked for " .. tostring(mock.asked.party1) .. " " .. tostring(mock.asked.party2) .. " " .. spell)
    mock.asked = {}
    mock.Update(0.1)
    assert(mock.asked.party1 == spell and mock.asked.party2 == spell, "range asked anew for another spell")
end
Close()

-- The tank takes the last share, left of the player.
do
    -- Each member as { class, role }, by party position; the rest are absent.
    local TANK, HEALER, DAMAGE = 0, 1, 2
    local function Party(members, player)
        mock.units, mock.classes, mock.roles = { player = true }, {}, {}
        mock.group = "party"
        members.player = player or {}
        for unit, member in pairs(members) do
            unit = type(unit) == "number" and "party" .. unit or unit
            mock.units[unit] = true
            mock.classes[unit], mock.roles[unit] = member[1], member[2]
        end
    end
    local function Set(members, player)
        Party(members, player)
        mock.Event("GROUP_ROSTER_UPDATE")
    end
    local function Shares()
        local found = {}
        for index = 1, ring:GetAttribute("shares") do
            found[index] = ring:GetAttribute("share" .. index):gsub("party", "")
        end
        return table.concat(found, " ")
    end
    local function Order(expected, label)
        Close()
        Cast(2061)
        assert(Shares() == expected, (label or "") .. " expected " .. expected .. ", got " .. Shares())
        Close()
    end
    mock.SetCombat(false)

    -- Two to five people: the flick to the share left of the player picks them.
    for size = 2, 5 do
        for place = 1, size - 1 do
            local members, expected = {}, { "player" }
            for index = 1, size - 1 do
                members[index] = { "MAGE", index == place and TANK or nil }
                if index ~= place then expected[#expected + 1] = tostring(index) end
            end
            expected[#expected + 1] = tostring(place)
            Set(members)
            Order(table.concat(expected, " "), size .. " people, tank " .. place)
            Cast(2061)
            assert(Flick(360 - 360 / size)[1].unit == "party" .. place, "not left of the player")
        end
    end

    -- Each preference beats every later one, placed before it; ties take the
    -- earlier position.
    local ranks = { { "MAGE", TANK }, { "WARRIOR" }, { "DRUID" }, { "PALADIN" },
        { "WARRIOR", DAMAGE }, { "DRUID", DAMAGE }, { "PALADIN", DAMAGE } }
    for better = 1, #ranks do
        for worse = better + 1, #ranks do
            Set({ ranks[worse], ranks[better], { "ROGUE" } })
            Order("player 1 3 2", "rank " .. better .. " over " .. worse)
        end
        Set({ { "ROGUE" }, ranks[better], ranks[better], { "MAGE", DAMAGE } })
        Order("player 1 3 4 2", "tie at rank " .. better)
    end

    -- Nobody, healers and a tank player leave party order.
    Set({ { "MAGE" }, { "PRIEST", DAMAGE }, { "ROGUE" } })
    Order("player 1 2 3")
    Set({ { "WARRIOR", HEALER }, { "DRUID", HEALER }, { "PALADIN", HEALER } })
    Order("player 1 2 3")
    Set({ { "PALADIN", HEALER }, { "PALADIN", DAMAGE }, { "MAGE" } })
    Order("player 1 3 2")
    Set({ { "WARRIOR" }, { "MAGE", TANK }, { "MAGE" } }, { "MAGE", TANK })
    Order("player 1 2 3")
    -- The player's class or other role does not count.
    Set({ { "PALADIN" }, { "MAGE" } }, { "WARRIOR", DAMAGE })
    Order("player 2 1")
    Set({ { "PALADIN" }, { "MAGE" } }, { "WARRIOR" })
    Order("player 2 1", "a player of a tank class without a role")

    -- Withheld answers: a secret class matches no class rule, a secret role is
    -- not "no role", and neither raises.
    Set({ { mock.Secret("WARRIOR") }, { "PALADIN", DAMAGE }, { "MAGE" } })
    Order("player 1 3 2", "secret class")
    -- The mock's secret would miss the class table anyway: a withheld name that
    -- would hit it shows that it is never looked up.
    mock.secrets.WARRIOR = true
    Set({ { "WARRIOR" }, { "PALADIN", DAMAGE }, { "MAGE" } })
    Order("player 1 3 2", "a secret class looked up")
    mock.secrets.WARRIOR = nil
    Set({ { "WARRIOR", mock.Secret(TANK) }, { "PALADIN", DAMAGE }, { "MAGE" } })
    Order("player 1 3 2", "secret role")
    Set({ { mock.Secret("MAGE"), TANK }, { "WARRIOR" } })
    Order("player 2 1", "a tank of secret class")
    Set({ { "WARRIOR" }, { "MAGE" } }, { nil, mock.Secret(TANK) })
    Order("player 2 1", "a player of secret role")
    -- No class, no role answer and no role call.
    Set({ {}, { "PALADIN" } })
    Order("player 1 2")
    Set({ {}, {} })
    Order("player 1 2")
    local call = UnitGroupRolesAssignedEnum
    for _, without in ipairs({ function() end, false }) do
        UnitGroupRolesAssignedEnum = without or nil
        Set({ { "WARRIOR" }, { "MAGE" } })
        Order("player 2 1", "without roles")
    end
    UnitGroupRolesAssignedEnum = call

    -- Gaps in the positions leave no empty share.
    Set({ [1] = { "MAGE", TANK }, [3] = { "ROGUE" } })
    Order("player 3 1")
    Set({ [2] = { "ROGUE" }, [4] = { "WARRIOR" } })
    Order("player 2 4")

    -- A role change and a late class are seen, on each of their events.
    Set({ { "MAGE" }, { "MAGE" }, { "MAGE" } })
    Order("player 1 2 3")
    mock.roles.party1 = TANK
    mock.Event("PLAYER_ROLES_ASSIGNED")
    Order("player 2 3 1", "role assigned")
    mock.roles.party1, mock.classes.party2 = nil, "DRUID"
    mock.Event("UNIT_NAME_UPDATE", "party2")
    Order("player 1 3 2", "late class")
    for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD" }) do
        mock.classes.party2, mock.classes.party3 = nil, "DRUID"
        mock.Event(event)
        Order("player 1 2 3")
        mock.classes.party2, mock.classes.party3 = "DRUID", nil
        mock.Event(event)
        Order("player 1 3 2", event)
    end

    -- An open wheel keeps its shares, also for another spell.
    Set({ { "MAGE", TANK }, { "MAGE" } })
    Close()
    Cast(2061)
    mock.roles.party1, mock.roles.party2 = nil, TANK
    mock.Event("PLAYER_ROLES_ASSIGNED")
    mock.Event("GROUP_ROSTER_UPDATE")
    assert(Shares() == "player 2 1", "an open wheel changed")
    Cast(139)
    assert(Shares() == "player 2 1")
    Cast(139, "closed")
    Order("player 1 2")

    -- In combat nothing is written; the choice holds as a position until the
    -- fight ends.
    Set({ { "MAGE" }, { "MAGE", TANK }, { "MAGE" } })
    local written = 0
    local write = ring.SetAttribute
    ring.SetAttribute = function(self, name, value)
        if name == "tank" then written = written + 1 end
        return write(self, name, value)
    end
    mock.SetCombat(true)
    local function InFight(members, expected, label)
        Set(members)
        for _, event in ipairs({ "PLAYER_ROLES_ASSIGNED", "PLAYER_ENTERING_WORLD" }) do mock.Event(event) end
        mock.Event("UNIT_NAME_UPDATE", "party1")
        Order(expected, label)
    end
    InFight({ { "MAGE" }, { "MAGE" }, { "MAGE", TANK } }, "player 1 3 2", "role moved in combat")
    -- The position left empty, then filled by someone else.
    InFight({ [1] = { "MAGE" }, [3] = { "MAGE" } }, "player 1 3", "tank left in combat")
    InFight({ { "MAGE" }, { "ROGUE" }, { "MAGE" }, { "WARRIOR" } }, "player 1 3 4 2", "joined in combat")
    InFight({ { "MAGE", TANK } }, "player 1", "shrunk in combat")
    InFight({ { "MAGE" }, { "ROGUE" }, { "MAGE" }, { "MAGE", TANK } }, "player 1 3 4 2", "shifted")
    Cast(2061)
    assert(Flick(360 - 360 / 5)[1].unit == "party2", "the share and its cast differ")
    assert(written == 0 and ring:GetAttribute("tank") == "party2", "written in combat")
    -- The fight's end alone refreshes it.
    mock.SetCombat(false)
    Order("player 1 2 3 4", "after the fight")
    assert(written == 1)
    ring.SetAttribute = write

    mock.classes, mock.roles = {}, {}
    mock.Event("GROUP_ROSTER_UPDATE")
    assert(ring:GetAttribute("tank") == nil)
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
assert(ring:IsShown() and ring:GetAttribute("spell") == 2061 and H.Shown("Spell 2061")
    and not H.Shown("Party"))
assert(Flick(120)[1].unit == "party1")
mock.Click("MyHealsButton", "LeftButton", true)
mock.Click("MyHealsButton", "LeftButton", true)
H.Closed()

io.write("secure party: ok\n")
