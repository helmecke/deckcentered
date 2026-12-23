-- Deck Wheel Example alone, and its combat-safe wheel with DeckCentered.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock = H.mock

local printed = {}
local host = print
function print(message) printed[#printed + 1] = message end
SlashCmdList = {}
C_Timer = { After = function(_, callback) callback() end }
local function Example()
    assert(loadfile("examples/DeckWheelExample/DeckWheelExample.lua"))("DeckWheelExample", {})
    mock.Event("ADDON_LOADED", "DeckWheelExample")
end

-- Alone: no errors, and its actions still run.
Example()
SlashCmdList.DECKWHEELEXAMPLE("")
assert(printed[#printed]:find("/deckwheel"))
SlashCmdList.DECKWHEELEXAMPLE("3")
assert(printed[#printed] == "Deck Wheel Example: Choice 3")

-- The host loads after it.
DeckCentered = {}
H.Load()
mock.Event("ADDON_LOADED", "DeckCentered")
local command = "CLICK DeckCenteredWheel_DeckWheelExample:LeftButton"
local xml = assert(io.open("examples/DeckWheelExample/Bindings.xml", "r")):read("*a")
assert(xml:find(command, 1, true) and not xml:find("default", 1, true))
assert(_G["BINDING_NAME_" .. command])

local ring = H.ring
local function Written(page, slot)
    local prefix = "w1-" .. page .. "-" .. slot
    return table.concat({ tostring(ring:GetAttribute(prefix .. "-kind")),
        tostring(ring:GetAttribute(prefix .. "-value")), tostring(ring:GetAttribute(prefix .. "-unit")) }, " ")
end
assert(Written(1, 1) == "activate nil nil")
assert(Written(1, 2) == "spell 6603 nil")
assert(Written(1, 3) == "item item:6948 nil")
assert(Written(1, 4) == "macro /dance nil")
assert(Written(1, 5) == "nil nil nil", "the disabled entry has no action")
assert(Written(2, 1) == "target nil player")
assert(Written(2, 5) == "target nil party4")

H.names.player = "Me"
mock.SetCombat(true)
H.Open("DeckWheelExample")
assert(H.Shown("Callback") and H.Shown("Hearthstone") and H.Shown("Disabled"))
mock.Tap("PADRSHOULDER")
assert(H.Shown("Me"), "an untitled unit entry shows the name")
mock.Tap("PAD2")
H.Closed()
mock.SetCombat(false)

-- A second load after the host registers at once.
DeckCentered.RegisterWheel = function(_, spec)
    assert(spec.id == "DeckWheelExample")
    printed[#printed + 1] = "registered"
    return true
end
printed = {}
Example()
assert(printed[1] == "registered")
assert(#H.errors == 0)
host("wheel example: ok")
