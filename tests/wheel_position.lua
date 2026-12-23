-- Every wheel opens where Blizzard's main wheel is, wherever that is now.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock, ns = H.mock, H.ns

DEFAULT_CHAT_FRAME = { AddMessage = function() end }
SlashCmdList, UISpecialFrames = {}, {}
local secret = {}
function issecretvalue(value) return value == secret end
DeckCentered = {}
H.Load()

-- UIParent's own units: its effective scale is not 1.
local uiScale = 0.5
function UIParent:GetEffectiveScale() return uiScale end
function UIParent:GetCenter() return self.width / 2, self.height / 2 end

-- Only the two reads exist: any other use of Blizzard's wheel is an error.
local native = { x = 0, y = 0, scale = uiScale }
local function ReadOnly(fields)
    return setmetatable({}, {
        __index = function(_, key) return assert(fields[key], "unexpected read " .. tostring(key)) end,
        __newindex = function() error("write to Blizzard's wheel") end,
    })
end
local background = ReadOnly({
    GetCenter = function()
        if native.x then return native.x, native.y end
    end,
    GetEffectiveScale = function() return native.scale end,
})
local radial = ReadOnly({ Background = background, IsShown = function() return false end })

-- Blizzard's wheel art at an offset from the screen center, in UIParent units.
local function Move(x, y, scale)
    native.scale = scale or uiScale
    native.x = (UIParent.width / 2 + x) * uiScale / native.scale
    native.y = (UIParent.height / 2 + y) * uiScale / native.scale
end

local function Drawing()
    for _, frame in ipairs(mock.frames) do
        if frame.width == 540 and frame:IsVisible() then return frame end
    end
    error("no wheel drawn")
end
local function Placed(x, y)
    local anchor = Drawing().parent
    assert(anchor.parent == UIParent and anchor.point[2] == UIParent and anchor.point[3] == "CENTER")
    assert(math.abs(anchor.point[4] - x) < 0.001 and math.abs(anchor.point[5] - y) < 0.001,
        "at " .. anchor.point[4] .. "," .. anchor.point[5])
    -- Moving it in combat stays allowed: nothing protected ties it down.
    assert(not anchor:IsProtected() and not Drawing():IsProtected())
    for _, child in ipairs(anchor.children) do assert(not child:IsProtected()) end
    for _, child in ipairs(Drawing().children) do assert(not child:IsProtected()) end
end

local entries = { { title = "One", icon = 1, activate = function() end } }
local data = { version = 1, title = "Ordinary", groups = { { title = "Main", entries = entries } } }
assert(DeckCentered:RegisterWheel(H.Spec("Combat", entries)))

local openers = {
    OpenWheel = function() assert(DeckCentered:OpenWheel(data)) end,
    Custom = function() mock.Macro("DeckCenteredCustomWheelLauncher") end,
    Registered = function() H.Open("Combat") end,
}
local function Close()
    mock.Tap("PAD2")
    ns.CancelWheel()
    H.Closed()
end
local function At(opener, x, y)
    openers[opener]()
    Placed(x, y)
    Close()
end

for _, opener in ipairs({ "OpenWheel", "Custom", "Registered" }) do
    -- Without Blizzard's wheel, its texture or its coordinates: the default.
    GamepadRadial = nil
    At(opener, 312, 10)
    GamepadRadial = { IsShown = function() return false end }
    At(opener, 312, 10)
    GamepadRadial = radial
    native.x, native.y = nil, nil
    At(opener, 312, 10)
    native.x, native.y = secret, secret
    At(opener, 312, 10)

    -- Blizzard's default, then a wheel another addon moved to the center.
    Move(312, 10)
    At(opener, 312, 10)
    Move(0, 10)
    At(opener, 0, 10)
    -- Moved again between two opens, left of center and below it.
    Move(-120, -5)
    At(opener, -120, -5)
    -- A differently scaled wheel.
    Move(100, 30, 0.8)
    At(opener, 100, 30)
    -- Shifted inward only as far as the layout needs, on every side.
    Move(500, 200)
    At(opener, 345, 50)
    Move(-500, -200)
    At(opener, -345, -15)
end

-- In combat the ordinary wheel stays refused; the others follow the move.
Move(0, 10)
mock.SetCombat(true)
assert(not DeckCentered:OpenWheel(data))
for _, opener in ipairs({ "Custom", "Registered" }) do
    Move(0, 10)
    At(opener, 0, 10)
    Move(-500, 200)
    At(opener, -345, 50)
end
-- Switching wheels in combat fits again.
Move(312, 10)
openers.Custom()
Placed(312, 10)
Move(-40, 0)
openers.Registered()
Placed(-40, 0)
Close()
mock.SetCombat(false)
assert(#H.errors == 0, H.errors[1])
