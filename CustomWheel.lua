local _, ns = ...
local windows = {}

function DeckCentered:RegisterWindow(spec)
    if type(spec) ~= "table" or spec.version ~= 1 then return false, "Unsupported version" end
    if type(spec.id) ~= "string" or not spec.id:match("^[%w_%-]+$")
        or not ns.WheelText(spec.title) or not ns.WheelIcon(spec.icon)
        or (spec.disabled ~= nil and type(spec.disabled) ~= "boolean")
        or type(spec.open) ~= "function" then return false, "Invalid window" end
    if windows[spec.id] then return false, "Duplicate window" end
    windows[spec.id] = { id = spec.id, title = spec.title, icon = spec.icon,
        activate = spec.open, disabled = spec.disabled }
    return true
end

local custom  -- the wheel session Custom opened

local function OpenCustom()
    local entries = {}
    for _, window in pairs(windows) do
        entries[#entries + 1] = window
    end
    table.sort(entries, function(a, b)
        local left, right = a.title:lower(), b.title:lower()
        if left ~= right then return left < right end
        return a.id < b.id
    end)
    local labels = ns.labels
    ns.missingController = nil
    if DeckCentered:OpenWheel({
        version = 1, title = labels.wheelCustom, emptyText = labels.wheelNoWindows,
        groups = { { title = labels.wheelAddonWindows, entries = entries } },
    }) then custom = ns.WheelSession() end
    -- Combat and another UI owning input stay quiet.
    if ns.missingController and DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(labels.wheelNoController)
    end
end

local function ToggleCustom()
    -- Its own wheel closes; any other open wheel is replaced.
    if custom and ns.WheelSession() == custom then ns.CancelWheel() else OpenCustom() end
end

BINDING_NAME_DECKCENTERED_CUSTOM_WHEEL = ns.labels.wheelBinding
local pressed, firstKey, secondKey
local releaseWatch = CreateFrame("Frame")
releaseWatch:Hide()

local function Release()
    pressed, firstKey, secondKey = nil, nil, nil
    releaseWatch:Hide()
end

local function PhysicalKey(binding)
    if binding then
        return (binding:gsub("SHIFT%-", ""):gsub("CTRL%-", ""):gsub("ALT%-", ""))
    end
end

local function Held(key)
    return key and IsKeyDown(key, true)
end

local elapsed = 0
releaseWatch:SetScript("OnUpdate", function(_, delta)
    elapsed = elapsed + delta
    if elapsed < 0.05 then return end
    elapsed = 0
    -- If focus or a disconnect takes the up event, forget the press once
    -- the physical control is released. Never reopen on an interruption.
    if not Held(firstKey) and not Held(secondKey) then Release() end
end)

-- Bindings.xml runs on both edges; repeats on the down edge cannot toggle.
function DeckCentered:HandleCustomWheelBinding(keystate)
    if keystate == "up" then
        Release()
    elseif keystate == "down" and not pressed then
        pressed = true
        local first, second = GetBindingKey("DECKCENTERED_CUSTOM_WHEEL")
        firstKey, secondKey = PhysicalKey(first), PhysicalKey(second)
        if Held(firstKey) or Held(secondKey) then releaseWatch:Show() end
        ToggleCustom()
    end
end

-- Adapted from ImprovedForever_Wheel Ring.lua's named launcher button.
-- The native crossbar runs its action on press. /click ... Macro sends one
-- synthetic up click to this button, independent of the physical release.
local crossbarLauncher = CreateFrame("Button", "DeckCenteredCustomWheelLauncher", UIParent)
crossbarLauncher:SetSize(1, 1)
crossbarLauncher:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -20, 20)
crossbarLauncher:SetScript("OnClick", function(_, button, down)
    if button == "Macro" and not down then ToggleCustom() end
end)
