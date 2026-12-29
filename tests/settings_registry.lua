-- Run from the repository root with Lua 5.1. No UI or saved variables required.
function GetLocale() return "enUS" end
local ns, added = {}, {}
assert(loadfile("DeckCentered/Locales.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/ScreenPlacement.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/SettingsRegistry.lua"))("DeckCentered", ns)
function ns.ProviderAdded(provider) added[#added + 1] = provider end
local errors = {}
function geterrorhandler()
    return function(err) errors[#errors + 1] = err end
end

local function Keys(provider)
    local keys = {}
    for i, control in ipairs(provider.controls) do keys[i] = control.key end
    return table.concat(keys, " ")
end
local function Kinds(provider)
    local kinds = {}
    for i, control in ipairs(provider.controls) do kinds[i] = control.kind end
    return table.concat(kinds, " ")
end
local function Register(id, ...)
    assert(DeckCentered:RegisterSettings({ version = 1, id = id, name = id, settings = { ... } }))
    local provider = ns.providers[#ns.providers]
    assert(provider.id == id and provider.name == id and added[#added] == provider)
    return provider.controls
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
    local before = #ns.providers
    local ok, message = DeckCentered:RegisterSettings(spec)
    assert(ok == false and type(message) == "string" and message:find("%S"), "accepted: " .. reason)
    assert(#ns.providers == before and #added == before, "partial registration: " .. reason)
end

assert(DeckCentered.supportsPlacement == true and DeckCentered.supportsOffset == true
    and DeckCentered.supportsControls == true)

-- Atomic registration, unchanged from before native pages.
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
for key, value in pairs({ id = "first", type = "color", label = "", category = " ",
    get = true, set = "not callable" }) do
    local original = second[key]
    second[key] = value
    reject(invalid, "bad second row: " .. key)
    second[key] = original
end
assert(DeckCentered:RegisterSettings(invalid), "corrected provider can retry")
reject(provider("Retry"), "duplicate provider")
assert(DeckCentered:RegisterSettings(provider("Late")), "item IDs are local to a provider")
assert(#ns.providers == 2 and #added == 2)
assert(Keys(ns.providers[1]) == "first second" and Kinds(ns.providers[1]) == "toggle toggle")
local healthy, late = ns.providers[1].controls[1], ns.providers[2].controls[1]
assert(healthy.label == "First" and healthy.type == "boolean" and healthy.default == nil
    and healthy.tooltip == nil and healthy.neutral == false and healthy.enabled())
healthy.set(true)
assert(healthy.get() == true and late.get() == false)
print("registration atomicity, retry and version 1 toggles: ok")

-- Failures stay local.
local calls, fail = 0, true
local fault = provider("Fault")
fault.settings[1].get = function() return "false" end
fault.settings[1].set = function() calls = calls + 1 end
fault.settings[2].set = function(value)
    calls = calls + 1
    if fail then error("provider unavailable") end
    assert(value == false)
end
assert(DeckCentered:RegisterSettings(fault))
local mistyped, throwing = unpack(ns.providers[3].controls)
assert(mistyped.get() == nil and not mistyped.enabled())
mistyped.set(true)
assert(calls == 0, "invalid read must not write")
assert(#errors == 0, "a nonboolean read is not a thrown error")
throwing.set(false)
throwing.set(false)
assert(calls == 2 and #errors == 2 and errors[1]:find("provider unavailable", 1, true),
    "every setter error reaches the handler")
late.set(true)
assert(late.get(), "other provider still writable")
fail = false
throwing.set(false)
assert(calls == 3 and #errors == 2)

local broken = provider("Broken")
broken.settings[1].get = function() error("getter unavailable") end
broken.settings[2].get = function() error("other getter unavailable") end
assert(DeckCentered:RegisterSettings(broken))
local a, b = unpack(ns.providers[4].controls)
for _ = 1, 3 do assert(a.get() == nil and not a.enabled()) end
assert(#errors == 3 and errors[3]:find("getter unavailable", 1, true), "getter error once per option")
assert(b.get() == nil and #errors == 4 and errors[4]:find("other getter", 1, true))
assert(late.get() == true and late.enabled(), "other options unaffected")
print("callback isolation: ok")

-- Placement: anchor dropdown, two inset sliders and a reset.
local saved, writes
local function Placement(id, defaults, editable)
    return { id = id, type = "placement", category = "display", label = "Panel",
        defaults = defaults or { anchor = "TOP", x = 0, y = 220 },
        editable = editable or { anchor = true, x = true, y = true },
        get = function() return saved end,
        set = function(value) saved = value; writes = writes + 1 end }
end
saved, writes = nil, 0
local controls = Register("Placed", Placement("panel"))
assert(Kinds(ns.providers[#ns.providers]) == "dropdown slider slider button")
assert(Keys(ns.providers[#ns.providers]) == "panel.anchor panel.x panel.y panel.reset")
local anchor, x, y, reset = unpack(controls)
assert(anchor.label == "Panel \226\128\148 Anchor" and anchor.default == "TOP" and anchor.type == "string")
assert(#anchor.options == 9 and anchor.options[1].value == "TOPLEFT"
    and anchor.options[1].label == "Top left")
assert(x.parent == anchor and y.parent == anchor and anchor.parent == nil and reset.parent == nil)
assert(reset.label == "Panel \226\128\148 Reset placement" and reset.enabled())
-- The default 220 is one of the positions: 0 ... 192, 220, 256.
local steps = { 0, 8, 16, 24, 32, 48, 64, 96, 128, 192, 220, 256 }
assert(y.max == #steps - 1 and y.default == 10 and y.get() == 10 and y.text() == "220 px")
assert(x.max == 10 and x.default == 0)

-- A centered axis reads so and never writes.
assert(not x.enabled() and x.text() == "Centered" and x.get() == 0 and y.enabled())
x.set(3)
x.set(x.default)
assert(writes == 0 and saved == nil)

-- One step up or down, without wrapping.
for position = 9, 0, -1 do
    y.set(position)
    assert(saved.y == steps[position + 1] and y.get() == position and y.text() == steps[position + 1] .. " px")
    assert(saved.anchor == "TOP" and saved.x == 0)
end
for position = 1, 11 do
    y.set(position)
    assert((saved and saved.y or 220) == steps[position + 1])
    assert((position == 10) == (saved == nil), "the defaults are stored as no override")
end

-- A value between two steps shows exactly and moves to the nearest step.
saved = { y = 100 }
local between = y.get()
assert(between > 7 and between < 8 and y.text() == "100 px")
writes = 0
y.set(between)
y.set(between + 0.00000005)
assert(writes == 0, "nothing is written until the slider moves")
y.set(between + 1)
assert(saved.y == 128)
saved = { y = 100 }
y.set(y.get() - 1)
assert(saved.y == 96)
saved = { y = 100 }
y.set(8)
assert(saved.y == 128, "a drag selects a step")

-- Beyond the last step: shown exactly, one step leads back.
saved = { y = 1000 }
assert(y.get() == y.max and y.text() == "1000 px")
y.set(y.max - 1)
assert(saved.y == 256)

-- Another anchor restores both insets.
saved = { anchor = "TOPLEFT", x = 64, y = 96 }
anchor.set("BOTTOMRIGHT")
assert(saved.anchor == "BOTTOMRIGHT" and saved.x == 0 and saved.y == 220)
assert(x.enabled() and x.text() == "0 px" and y.text() == "220 px")
x.set(1)
assert(saved.x == 8)
anchor.set("TOP")
assert(saved == nil, "back to the defaults")
anchor.set("LEFT")
assert(y.text() == "Centered" and not y.enabled() and x.enabled())
reset.click()
assert(saved == nil and anchor.get() == "TOP")

-- Without an anchor field the insets depend on nothing.
saved, writes = nil, 0
controls = Register("Fixed", Placement("panel", { anchor = "TOPLEFT", x = 3, y = 0 }, { x = true }))
assert(#controls == 2 and controls[1].kind == "slider" and controls[1].parent == nil
    and controls[1].get() == 1 and controls[1].text() == "3 px")
controls[1].set(0)
assert(saved.x == 0)

-- Reset repairs state without reading it.
local damaged = true
controls = Register("Damaged", { id = "panel", type = "placement", category = "display", label = "Panel",
    defaults = { anchor = "TOP", x = 0, y = 8 }, editable = { anchor = true },
    get = function()
        if damaged then error("broken override") end
    end,
    set = function(value)
        assert(value == nil)
        damaged = false
    end })
local reported = #errors
assert(controls[1].get() == nil and not controls[1].enabled() and controls[1].neutral == "TOP")
assert(#errors == reported + 1 and controls[1].get() == nil and #errors == reported + 1)
assert(controls[2].enabled())
controls[2].click()
assert(controls[1].get() == "TOP" and controls[1].enabled())

for _, bad in ipairs({ Placement("panel", { anchor = "MIDDLE", x = 0, y = 0 }),
    Placement("panel", { anchor = "TOP", x = -1, y = 0 }), Placement("panel", nil, {}) }) do
    local mixed = provider("Mixed")
    mixed.settings[3] = bad
    reject(mixed, "invalid placement in a mixed contribution")
end
print("placement controls, steps, centered axes and reset: ok")

-- Signed offsets.
local function Offset(id, defaults)
    return { id = id, type = "offset", category = "extensions", label = "Row", defaults = defaults,
        get = function() return saved end, set = function(value) saved = value end }
end
for _, defaults in ipairs({ false, {}, { x = 0 }, { x = 0, y = "1" }, { x = math.huge, y = 0 },
    { x = 0, y = -math.huge }, { x = 0 / 0, y = 0 } }) do
    reject({ version = 1, id = "Bad", name = "Bad", settings = { Offset("panel", defaults or nil) } },
        "invalid offset default")
end
saved = nil
controls = Register("Moved", Offset("panel", { x = 0, y = -220 }))
assert(Keys(ns.providers[#ns.providers]) == "panel.x panel.y panel.reset")
local left, down, back = unpack(controls)
assert(left.label == "Row \226\128\148 Horizontal offset" and down.label == "Row \226\128\148 Vertical offset")
assert(back.label == "Row \226\128\148 Reset placement")
assert(left.text() == "0 px" and down.text() == "-220 px")
local signed = { -512, -384, -256, -192, -128, -96, -64, -48, -32, -24, -16, -8,
    0, 8, 16, 24, 32, 48, 64, 96, 128, 192, 256, 384, 512 }
saved = { x = -512 }
assert(left.get() == 0 and left.max == #signed - 1)
for i = 2, #signed do
    left.set(left.get() + 1)
    assert((saved and saved.x or 0) == signed[i] and (saved == nil or saved.y == -220))
end
left.set(left.max)
assert(saved.x == 512, "no wrapping")
for _, case in ipairs({ { -220, 1, -192 }, { -215, -1, -220 }, { 5, 1, 8 }, { 5, -1, 0 },
    { -1000, 1, -512 } }) do
    saved = { x = 1, y = case[1] }
    down.set(math.max(0, math.min(down.max, down.get() + case[2])))
    assert(saved.y == case[3] and saved.x == 1, "off-step value " .. case[1] .. " " .. case[2])
end
saved = { x = "no", y = 0 / 0 }
assert(left.text() == "0 px" and down.text() == "-220 px", "damaged values use defaults")
back.click()
assert(saved == nil)
assert(down.default == down.get(), "the default is a position")
print("signed offset controls, steps, reset and rejection: ok")

-- Sliders.
local number = 50
local function Slider(overrides)
    local item = { id = "size", type = "slider", category = "c", label = "Size", min = 0, max = 100, step = 5,
        get = function() return number end, set = function(value) number = value end }
    for key, value in pairs(overrides or {}) do item[key] = value end
    return item
end
controls = Register("Numbers", Slider({ default = 25, tooltip = "How large." }))
local size = controls[1]
assert(size.kind == "slider" and size.type == "number" and size.max == 20 and size.default == 5
    and size.tooltip == "How large." and size.get() == 10 and size.text() == "50")
size.set(11)
assert(number == 55)
number = 52
assert(size.text() == "52")
size.set(size.get() - 1)
assert(number == 50)
-- Decimal steps come out clean, and a default between two of them is one more.
number = 0.2
controls = Register("Decimals", Slider({ min = 0, max = 1, step = 0.1, default = 0.25,
    format = function(value) return value * 100 .. " %" end }))
local part = controls[1]
assert(part.max == 11 and part.default == 3 and part.text() == "20 %")
part.set(3)
assert(number == 0.25)
part.set(4)
assert(number == 0.3)
reported = #errors
controls = Register("Format", Slider({ format = function() error("format") end }))
number = 5
assert(controls[1].text() == "5" and controls[1].text() == "5" and #errors == reported + 1)
controls = Register("Text", Slider({ get = function() return "5" end }))
assert(controls[1].get() == nil and not controls[1].enabled() and controls[1].text() == "Error")

local function Bad(item, reason)
    reject({ version = 1, id = "Bad", name = "Bad", settings = { item } }, reason)
end
for reason, overrides in pairs({ ["min above max"] = { min = 100, max = 0 }, ["min at max"] = { max = 0 },
    ["zero step"] = { step = 0 }, ["negative step"] = { step = -5 }, ["uneven range"] = { step = 3 },
    ["text min"] = { min = "0" }, ["infinite max"] = { max = math.huge }, ["format"] = { format = "%d" },
    ["default above"] = { default = 101 }, ["default text"] = { default = "5" },
    ["blank tooltip"] = { tooltip = " " }, ["numeric tooltip"] = { tooltip = 1 } }) do
    Bad(Slider(overrides), reason)
end
local nostep = Slider()
nostep.step = nil
Bad(nostep, "missing step")

-- Dropdowns.
local choice = "a"
local function Dropdown(overrides)
    local item = { id = "mode", type = "dropdown", category = "c", label = "Mode",
        options = { { value = "a", label = "A" }, { value = "b", label = "B" } },
        get = function() return choice end, set = function(value) choice = value end }
    for key, value in pairs(overrides or {}) do item[key] = value end
    return item
end
controls = Register("Choices", Dropdown({ default = "b" }))
local mode = controls[1]
assert(mode.kind == "dropdown" and mode.type == "string" and mode.default == "b" and mode.neutral == "b"
    and mode.get() == "a" and #mode.options == 2 and mode.options[2].label == "B")
mode.set("b")
assert(choice == "b")
controls = Register("Counts", Dropdown({ options = { { value = 1, label = "One" }, { value = 2, label = "Two" } } }))
choice = 2
assert(controls[1].type == "number" and controls[1].neutral == 1 and controls[1].get() == 2)
choice = "2"
assert(controls[1].get() == nil and not controls[1].enabled())
for reason, options in pairs({ ["no options"] = {}, ["sparse"] = { [2] = { value = "a", label = "A" } },
    ["no table"] = "a", ["repeated"] = { { value = "a", label = "A" }, { value = "a", label = "B" } },
    ["mixed"] = { { value = "a", label = "A" }, { value = 2, label = "B" } },
    ["boolean"] = { { value = true, label = "A" } }, ["infinite"] = { { value = math.huge, label = "A" } },
    ["blank label"] = { { value = "a", label = " " } } }) do
    Bad(Dropdown({ options = options }), reason)
end
local nooptions = Dropdown()
nooptions.options = nil
Bad(nooptions, "missing options")
Bad(Dropdown({ default = "c" }), "default not among the options")
local function Toggle(id, value, overrides)
    local item = { id = id, type = "toggle", category = "c", label = id,
        get = function() return value[1] end, set = function(v) value[1] = v end }
    for key, v in pairs(overrides or {}) do item[key] = v end
    return item
end
Bad(Toggle("on", { true }, { default = 1 }), "toggle default")
print("slider and dropdown types, defaults and rejection: ok")

-- Dependencies, chained.
local main, sub = { true }, { true }
saved, choice = nil, "a"
controls = Register("Chain",
    Toggle("main", main, { tooltip = "Main.", default = true }),
    Dropdown({ parent = "main" }),
    Toggle("sub", sub, { parent = "mode", parentValue = "b" }),
    { id = "row", type = "offset", category = "c", label = "Row", defaults = { x = 0, y = 0 },
        parent = "sub", get = function() return saved end, set = function(value) saved = value end })
local root, layout, leaf, rx, ry, rr = unpack(controls)
assert(root.tooltip == "Main." and root.default == true and layout.parent == root and leaf.parent == layout)
assert(rx.parent == leaf and ry.parent == leaf and rr.parent == leaf)
assert(root.enabled() and layout.enabled() and not leaf.enabled() and not rx.enabled() and not rr.enabled())
layout.set("b")
assert(leaf.enabled() and rx.enabled() and ry.enabled() and rr.enabled())
root.set(false)
assert(not layout.enabled() and not leaf.enabled() and not rx.enabled() and not rr.enabled())
assert(leaf.get() == true and choice == "b", "values are kept")
root.set(true)
assert(rx.enabled())
main[1] = nil
assert(not layout.enabled() and not rx.enabled(), "an unreadable parent disables")
for reason, list in pairs({
    unknown = { Toggle("a", { true }, { parent = "nothing" }) },
    itself = { Toggle("a", { true }, { parent = "a" }) },
    later = { Toggle("a", { true }, { parent = "b" }), Toggle("b", { true }) },
    unsuitable = { Slider(), Toggle("a", { true }, { parent = "size" }) },
    ["no value"] = { Dropdown(), Toggle("a", { true }, { parent = "mode" }) },
    ["other value"] = { Dropdown(), Toggle("a", { true }, { parent = "mode", parentValue = "z" }) },
}) do
    reject({ version = 1, id = "Bad", name = "Bad", settings = list }, reason .. " parent")
end
print("declared dependencies: ok")


-- DEVELOPMENT.md's example registers as written.
local document = assert(io.open("DEVELOPMENT.md", "r")):read("*a")
local contract = assert(document:match("## Settings providers %(v1%)(.*)"), "contract section")
local example = assert(contract:match("```lua\r?\n(.-)```"), "example")
local before = #ns.providers
MyAddonDB = { enabled = true, style = "bar", width = 100 }
assert(loadstring(example))()
assert(#ns.providers == before + 1, "the documented example registers")
local documented = ns.providers[#ns.providers].controls
assert(#documented == 3, "with sliders and dropdowns")
for _, control in ipairs(documented) do assert(control.get() ~= nil and control.enabled(), control.key) end
print("documented example: ok")
