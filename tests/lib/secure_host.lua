-- Loads the wheel files into the secure mock, as the TOC would, with helpers
-- shared by the combat-safe wheel tests.
local H = {}
local mock = assert(loadfile("tests/lib/secure_mock.lua"))()
local ns = {}
H.mock, H.ns = mock, ns

local function noOp() end
function GetLocale() return "enUS" end
H.names = {}
function UnitName(unit) return H.names[unit] end
C_Texture = { GetAtlasInfo = function() return {} end }
H.hooks = {}
EventRegistry = { RegisterCallback = function(_, event, handler)
    H.hooks[event] = H.hooks[event] or {}
    table.insert(H.hooks[event], handler)
end }
function H.Trigger(event, ...)
    for _, handler in ipairs(H.hooks[event] or {}) do handler(event, ...) end
end
H.errors = {}
function geterrorhandler() return function(err) H.errors[#H.errors + 1] = err end end
GAMEPAD_SHOULDER_LEFT, GAMEPAD_SHOULDER_RIGHT, GAMEPAD_FACE_RIGHT = "PADLSHOULDER", "PADRSHOULDER", "PAD2"
DeckCenteredDB = {}

UIParent = CreateFrame("Frame")
UIParent:SetSize(1280, 800)
H.blocker = CreateFrame("Frame", "GameMenuFrame", UIParent)
H.blocker:Hide()

local xml = assert(io.open("DeckCentered/WheelInput.xml", "r")):read("*a")
for attributes in xml:gmatch("<Frame%s+([^>]+)/>") do
    local frame = CreateFrame("Frame", assert(attributes:match('name="([^"]+)"')), UIParent)
    frame:Hide()
    function frame:IsGamePadStickEnabled() return self.scripts.OnGamePadStick ~= nil end
    function frame:GetPropagateKeyboardInput()
        return attributes:find('propagateKeyboardInput="true"', 1, true) ~= nil
    end
    frame.captures = attributes:find('propagateKeyboardInput="false"', 1, true) ~= nil
end

function H.Load()
    for _, path in ipairs({ "DeckCentered/Locales.lua", "DeckCentered/SettingsRegistry.lua", "DeckCentered/InputState.lua", "DeckCentered/BindingOwner.lua",
        "DeckCentered/WheelRing.lua", "DeckCentered/Wheel.lua", "DeckCentered/SecureWheel.lua", "DeckCentered/QuickWheelItems.lua", "DeckCentered/QuickWheel.lua" }) do
        assert(loadfile(path))("DeckCentered", ns)
    end
    H.ring = DeckCenteredSecureRing
end

function H.Shown(text)
    for _, frame in ipairs(mock.frames) do
        if frame:IsVisible() then
            for _, region in ipairs(frame.regions) do
                if region.shown and region.text == text then return true end
            end
        end
    end
    return false
end

-- Whether a secure wheel is drawn (an ordinary one has its own artwork).
function H.Drawn()
    for _, frame in ipairs(mock.frames) do
        if frame:IsVisible() and #frame.regions > 0 then return true end
    end
    return false
end

function H.Open(id)
    mock.Macro("DeckCenteredWheel_" .. id)
end

function H.Closed()
    assert(not H.ring:IsShown() and not H.Drawn() and #mock.overrides == 0, "wheel still open")
    assert(not DeckCenteredWheelStickObserver:IsShown() and not DeckCenteredWheelCameraCapture:IsShown())
end

function H.Spec(id, entries, more)
    return { version = 1, id = id, title = id, groups = { { title = "Main", entries = entries }, more } }
end

return H
