-- Run from the repository root with Lua 5.1. No UI or saved variables required.
local ns, changes = {}, 0
assert(loadfile("DeckCentered/SettingsRegistry.lua"))("DeckCentered", ns)
function ns.SettingsChanged() changes = changes + 1 end
local errors = {}
function geterrorhandler()
    return function(err) errors[#errors + 1] = err end
end

local function provider(id)
    local value = false
    return { version = 1, id = id, name = id, settings = {
        { id = "first", type = "toggle", category = "display", label = "First",
            get = function() return value end, set = function(v) value = v end },
        { id = "second", type = "toggle", category = "unknown", label = "Second",
            get = function() return true end, set = function() end },
    } }
end

local function reject(spec, reason)
    local display, extensions = ns.categories.display, ns.categories.extensions
    local before, left, right = changes, #display, #extensions
    local ok, message = DeckCentered:RegisterSettings(spec)
    assert(ok == false and type(message) == "string" and message:find("%S"), reason)
    assert(changes == before and #display == left and #extensions == right,
        "partial registration: " .. reason)
end

reject(nil, "missing provider")
local invalid = provider("Retry")
invalid.version = 2
reject(invalid, "unsupported version")
invalid.version, invalid.name = 1, " \t"
reject(invalid, "blank name")
invalid.name, invalid.id = "Retry", "bad id"
reject(invalid, "invalid id")
invalid.id = "Retry"
local first, second = unpack(invalid.settings)
for _, list in ipairs({ false, {}, { first, false }, { first, first },
    { first, [3] = second }, { first, [0] = second }, { first, [1.5] = second },
    { first, extra = second } }) do
    invalid.settings = list
    reject(invalid, "invalid list")
end
invalid.settings = { first, second }
for key, value in pairs({ id = "first", type = "slider", label = "", category = " ",
    get = true, set = "not callable" }) do
    local original = second[key]
    second[key] = value
    reject(invalid, "bad second row: " .. key)
    second[key] = original
end
assert(DeckCentered:RegisterSettings(invalid), "corrected provider can retry")
reject(provider("Retry"), "duplicate provider")
assert(DeckCentered:RegisterSettings(provider("Late")), "row IDs are local to a provider")
assert(changes == 2 and #ns.categories.display == 2 and #ns.categories.extensions == 2)
local healthy, late = unpack(ns.categories.display)
assert(healthy.source == "Retry" and late.source == "Late")
assert(ns.Toggle(healthy) and ns.ReadToggle(healthy) and ns.ReadToggle(late) == false)

local calls, fail = 0, true
local fault = provider("Fault")
fault.settings[1].get = function() return "false" end
fault.settings[1].set = function() calls = calls + 1 end
fault.settings[2].set = function(value)
    assert(value == false)
    calls = calls + 1
    if fail then error("provider unavailable") end
end
assert(DeckCentered:RegisterSettings(fault))
assert(not ns.Toggle(ns.categories.display[3]) and calls == 0, "invalid read must not write")
assert(#errors == 0, "a nonboolean read is not a thrown error")
local row = ns.categories.extensions[3]
assert(not ns.Toggle(row) and calls == 1, "setter failure reported")
assert(#errors == 1 and errors[1]:find("provider unavailable", 1, true))
assert(not ns.ActivateSetting(row) and calls == 2 and #errors == 2, "every setter error reaches the handler")
assert(ns.Toggle(late) and ns.ReadToggle(late), "other provider still writable")
fail = false
assert(ns.Toggle(row) and calls == 3 and ns.ReadToggle(row), "retry; provider owns the value")
assert(#errors == 2)

local broken = provider("Broken")
broken.settings[1].get = function() error("getter unavailable") end
broken.settings[2].get = function() error("other getter unavailable") end
assert(DeckCentered:RegisterSettings(broken))
ns.labels = { error = "Error", on = "On", off = "Off" }
local first_row = ns.categories.display[#ns.categories.display]
local second_row = ns.categories.extensions[#ns.categories.extensions]
for _ = 1, 3 do
    assert(ns.ReadSetting(first_row) == "Error" and not ns.ActivateSetting(first_row))
end
assert(#errors == 3 and errors[3]:find("getter unavailable", 1, true), "getter error once per row")
assert(ns.ReadSetting(second_row) == "Error" and ns.ReadSetting(second_row) == "Error")
assert(#errors == 4 and errors[4]:find("other getter", 1, true), "each row reports its own")
assert(ns.ReadSetting(late) == "On", "other rows unaffected")
print("registration atomicity, retry and callback isolation: ok")

function GetLocale() return "enUS" end
assert(loadfile("DeckCentered/Locales.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/ScreenPlacement.lua"))("DeckCentered", ns)
assert(DeckCentered.supportsPlacement == true)
local damaged, reads = true, 0
assert(DeckCentered:RegisterSettings({ version = 1, id = "Placed", name = "Placed", settings = {
    { id = "panel", type = "placement", category = "display", label = "Panel",
        defaults = { anchor = "TOP", x = 0, y = 8 }, editable = { anchor = true },
        get = function()
            reads = reads + 1
            if damaged then error("broken override") end
        end,
        set = function(value)
            assert(value == nil)
            damaged = false
        end },
} }))
local rows = ns.categories.display
local anchor, reset = rows[#rows - 1], rows[#rows]
local reported = #errors
assert(ns.ReadSetting(anchor) == ns.labels.error and reads == 1)
assert(#errors == reported + 1 and errors[#errors]:find("broken override", 1, true), "describe error reported")
assert(ns.ReadSetting(anchor) == ns.labels.error and #errors == reported + 1, "describe error once")
reads = 1
assert(ns.ReadSetting(reset) == false and ns.ActivateSetting(reset) and reads == 1,
    "reset can repair state without reading it")
assert(ns.ReadSetting(anchor) == ns.labels.anchors.TOP and not damaged)
print("placement reset recovers a throwing getter: ok")

assert(DeckCentered.supportsOffset == true)
local saved
local function offset(id, defaults)
    return { version = 1, id = id, name = id, settings = {
        { id = "panel", type = "offset", category = "extensions", label = "Row", defaults = defaults,
            get = function() return saved end, set = function(value) saved = value end },
    } }
end
for _, defaults in ipairs({ false, {}, { x = 0 }, { x = 0, y = "1" }, { x = math.huge, y = 0 },
    { x = 0, y = -math.huge }, { x = 0 / 0, y = 0 } }) do
    reject(offset("Bad", defaults or nil), "invalid offset default")
end
local mixed = offset("Mixed", { x = 0 })
table.insert(mixed.settings, 1, provider("x").settings[1])
reject(mixed, "invalid offset in a mixed contribution")

local count = #ns.categories.extensions
assert(DeckCentered:RegisterSettings(offset("Moved", { x = 0, y = -220 })))
assert(#ns.categories.extensions == count + 3, "horizontal, vertical and reset rows")
local x, y, back = ns.categories.extensions[count + 1], ns.categories.extensions[count + 2],
    ns.categories.extensions[count + 3]
assert(x.label == "Row \226\128\148 Horizontal offset" and y.label == "Row \226\128\148 Vertical offset")
assert(back.label == "Row \226\128\148 Reset placement" and ns.ReadSetting(back) == false)
assert(ns.ReadSetting(x) == "0 px" and ns.ReadSetting(y) == "-220 px")

local steps = { -512, -384, -256, -192, -128, -96, -64, -48, -32, -24, -16, -8,
    0, 8, 16, 24, 32, 48, 64, 96, 128, 192, 256, 384, 512 }
saved = { x = -512 }
for i = 2, #steps + 1 do
    assert(ns.ActivateSetting(x))
    assert(saved.x == steps[(i - 1) % #steps + 1] and saved.y == -220, "ascending steps with wrap")
end
for current, expected in pairs({ [-220] = -192, [5] = 8, [-1000] = -512, [1000] = -512 }) do
    saved = { x = 1, y = current }
    assert(ns.ActivateSetting(y) and saved.y == expected and saved.x == 1, "off-step value " .. current)
end
saved = { x = "no", y = 0 / 0 }
assert(ns.ReadSetting(x) == "0 px" and ns.ReadSetting(y) == "-220 px", "damaged values use defaults")
assert(ns.ActivateSetting(back) and saved == nil, "reset")
print("signed offset rows, stepping, reset and rejection: ok")
