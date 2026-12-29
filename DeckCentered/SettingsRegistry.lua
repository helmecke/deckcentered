local _, ns = ...
-- Each accepted provider as { id, name, controls }, in registration order.
-- SettingsPages.lua turns the controls into native ones.
ns.providers = {}
local ids = {}

local function text(value)
    return type(value) == "string" and value:find("%S")
end

local function identifier(value)
    return type(value) == "string" and value:match("^[%w_%-]+$")
end

local function Finite(value)
    return type(value) == "number" and value > -math.huge and value < math.huge
end

local anchors = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT",
    "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }
local distances = { 0, 8, 16, 24, 32, 48, 64, 96, 128, 192, 256 }
local offsets = { -512, -384, -256, -192, -128, -96, -64, -48, -32, -24, -16, -8,
    0, 8, 16, 24, 32, 48, 64, 96, 128, 192, 256, 384, 512 }
-- A Slider holds single-precision numbers: a few units in their last place.
local function Noise(position)
    return math.max(1, math.abs(position)) * 2 ^ -22
end

local function Write(write)
    return xpcall(write, geterrorhandler())
end

-- Controls reread often, so report a broken getter only once per option.
local function Reader(get)
    local reported
    local function Report(err)
        if reported then return end
        reported = true
        geterrorhandler()(err)
    end
    return function()
        local ok, value = xpcall(get, Report)
        if ok then return true, value end
        return false
    end
end

local function WithDefault(values, default)
    local list = {}
    for _, value in ipairs(values) do list[#list + 1] = value end
    for i, value in ipairs(list) do
        if value == default then return list end
        if value > default then
            table.insert(list, i, default)
            return list
        end
    end
    list[#list + 1] = default
    return list
end

-- A single interval gets two positions, so that a value inside it has room
-- for both arrows.
local function Scale(values)
    return #values == 2 and 2 or 1
end

-- A slider runs over positions, one per step. A value between two steps is a
-- fraction, so it shows exactly and differs from every step. Next to an end the
-- fraction stays more than half a position away from it: Blizzard disables the
-- arrow within that distance.
local function Position(values, value)
    local scale = Scale(values)
    local last = (#values - 1) * scale
    if value <= values[1] then return 0 end
    for i = 2, #values do
        if value < values[i] then
            local position = (i - 2 + (value - values[i - 1]) / (values[i] - values[i - 1])) * scale
            return math.max(0.501, math.min(last - 0.501, position))
        elseif value == values[i] then
            return (i - 1) * scale
        end
    end
    return last
end

-- The step a move to this position selects: the nearest one in that direction.
-- nil when the slider has not moved.
local function Moved(values, value, position)
    local from, scale = Position(values, value), Scale(values)
    local noise = Noise(from)
    if math.abs(position - from) <= noise then return end
    local up = position > from
    local index = up and math.floor((position + noise) / scale) or math.ceil((position - noise) / scale)
    if (value < values[1] or value > values[#values]) and math.abs(position - from) <= 1 + noise then
        -- A value beyond the ends sits on the end, so the first step leads to it.
        index = from / scale
    elseif up and values[index + 1] <= value then
        index = index + 1
    elseif not up and values[index + 1] >= value then
        index = index - 1
    end
    return values[index + 1]
end

-- A control over one value. read() returns nil while the value cannot be read,
-- write(value) sends a change, depends() is false while another option leaves
-- this one without effect.
local function Control(control, read, write, depends)
    control.get = read
    control.set = function(value)
        -- Nothing is written over a value that cannot be read.
        if read() ~= nil then write(value) end
    end
    control.enabled = function()
        return (not depends or depends()) and read() ~= nil
    end
    return control
end

local function Button(control, set, depends)
    control.kind = "button"
    control.click = function() return Write(function() set(nil) end) end
    control.enabled = function() return not depends or depends() end
    return control
end

local function Slider(control, values, default, read, write, depends, format)
    control.kind, control.type, control.max = "slider", "number", (#values - 1) * Scale(values)
    if default ~= nil then
        control.default = Position(values, default)
        -- Restoring writes the provider's value itself: moving to its position
        -- would stop next to it from a saved value beyond the range.
        control.atDefault = function() return read() == default end
        control.restore = function()
            local current = read()
            if current ~= nil and current ~= default then write(default) end
        end
    end
    control.neutral = control.default or 0
    Control(control, function()
        local value = read()
        if value ~= nil then return Position(values, value) end
    end, function(position)
        local current = read()
        if current == nil then return end
        local value = Moved(values, current, position)
        if value ~= nil then write(value) end
    end, depends)
    control.text = function()
        local value = read()
        if value == nil then return ns.labels.error end
        return format(value)
    end
    return control
end

local function Pixels(value)
    return ("%g px"):format(value)
end

local builders = {}

function builders.toggle(add, item, depends)
    if item.default ~= nil and type(item.default) ~= "boolean" then return end
    local set, read = item.set, Reader(item.get)
    local control = { kind = "toggle", type = "boolean", key = item.id, label = item.label,
        tooltip = item.tooltip, default = item.default, neutral = item.default == true }
    return add(Control(control, function()
        local ok, value = read()
        if ok and type(value) == "boolean" then return value end
    end, function(value)
        Write(function() set(value) end)
    end, depends))
end

function builders.dropdown(add, item, depends)
    local list = item.options
    if type(list) ~= "table" or #list == 0 then return end
    for key in pairs(list) do
        if type(key) ~= "number" or key < 1 or key > #list or key % 1 ~= 0 then return end
    end
    local options, values, kind = {}, {}, nil
    for i = 1, #list do
        local option = list[i]
        if type(option) ~= "table" or not text(option.label) then return end
        local value = option.value
        kind = kind or type(value)
        if type(value) ~= kind or not (kind == "string" or Finite(value)) or values[value] then return end
        values[value] = true
        options[i] = { value = value, label = option.label }
    end
    if item.default ~= nil and not values[item.default] then return end
    local set, read = item.set, Reader(item.get)
    local neutral = item.default
    if neutral == nil then neutral = options[1].value end
    local control = { kind = "dropdown", type = kind, key = item.id, label = item.label,
        tooltip = item.tooltip, default = item.default, neutral = neutral, options = options, values = values }
    return add(Control(control, function()
        local ok, value = read()
        if ok and type(value) == kind and (kind == "string" or Finite(value)) then return value end
    end, function(value)
        Write(function() set(value) end)
    end, depends))
end

function builders.slider(add, item, depends)
    local min, max, step, format, default = item.min, item.max, item.step, item.format, item.default
    if not (Finite(min) and Finite(max) and Finite(step)) or min >= max or step <= 0
        or (format ~= nil and type(format) ~= "function") then return end
    local count = (max - min) / step
    if not Finite(count) or math.abs(count - math.floor(count + 0.5)) > 1e-6 then return end
    count = math.floor(count + 0.5)
    if count < 1 or (default ~= nil and not (Finite(default) and default >= min and default <= max)) then return end
    local values = {}
    for i = 0, count do
        -- Drop the binary noise of adding decimal steps.
        values[i + 1] = i == count and max or tonumber(("%.14g"):format(min + i * step))
    end
    if default ~= nil then values = WithDefault(values, default) end

    local set, read, reported = item.set, Reader(item.get), false
    local function Value()
        local ok, value = read()
        if ok and Finite(value) then return value end
    end
    local function Format(value)
        if format then
            local ok, result = xpcall(function() return format(value) end, function(err)
                if not reported then
                    reported = true
                    geterrorhandler()(err)
                end
            end)
            if ok and type(result) == "string" then return result end
        end
        return ("%g"):format(value)
    end
    return add(Slider({ key = item.id, label = item.label, tooltip = item.tooltip }, values, default,
        Value, function(value) Write(function() set(value) end) end, depends, Format))
end

function builders.placement(add, item, depends)
    local placement, labels = ns.ScreenPlacement, ns.labels
    local defaults, editable = item.defaults, item.editable
    if type(defaults) ~= "table" or not placement.points[defaults.anchor]
        or not placement.validDistance(defaults.x) or not placement.validDistance(defaults.y)
        or type(editable) ~= "table" or not (editable.anchor or editable.x or editable.y) then return end
    defaults = { anchor = defaults.anchor, x = defaults.x, y = defaults.y }

    local set, read = item.set, Reader(item.get)
    local function Current()
        local ok, saved = read()
        if ok then return placement.resolve(defaults, saved) end
    end
    local function Save(value)
        local standard = placement.resolve(defaults)
        local edited = placement.resolve(defaults, value)
        if edited.anchor == standard.anchor and edited.x == standard.x and edited.y == standard.y then
            value = nil
        end
        Write(function() set(value) end)
    end
    local function Label(label)
        return item.label .. " — " .. label
    end

    local anchor
    if editable.anchor then
        local options, values = {}, {}
        for i, value in ipairs(anchors) do
            options[i] = { value = value, label = labels.anchors[value] }
            values[value] = true
        end
        anchor = add(Control({ kind = "dropdown", type = "string", key = item.id .. ".anchor",
            label = Label(labels.anchor), tooltip = item.tooltip, default = defaults.anchor,
            neutral = defaults.anchor, options = options, values = values },
            function()
                local current = Current()
                if current then return current.anchor end
            end,
            function(value)
                Save({ anchor = value, x = defaults.x, y = defaults.y })
            end, depends))
    end
    for axis, field in ipairs({ "x", "y" }) do
        if editable[field] then
            local function Centered()
                local current = Current()
                return current ~= nil and assert(placement.points[current.anchor])[axis] == 0
            end
            local control = add(Slider({ key = item.id .. "." .. field,
                label = Label(labels[field] --[[@as string]]), tooltip = item.tooltip },
                WithDefault(distances, defaults[field]), defaults[field],
                function()
                    local current = Current()
                    if current then return current[field] end
                end,
                function(value)
                    local current = Current()
                    if not current or Centered() then return end
                    current[field] = value
                    Save(current)
                end,
                function()
                    return (not depends or depends()) and not Centered()
                end,
                function(value)
                    if Centered() then return labels.centeredAxis end
                    return Pixels(value)
                end))
            control.parent = anchor or control.parent
        end
    end
    add(Button({ key = item.id .. ".reset", label = Label(labels.resetPlacement), tooltip = item.tooltip },
        set, depends))
    return true
end

function builders.offset(add, item, depends)
    local labels, defaults = ns.labels, item.defaults
    if type(defaults) ~= "table" or not Finite(defaults.x) or not Finite(defaults.y) then return end
    defaults = { x = defaults.x, y = defaults.y }

    local set, read = item.set, Reader(item.get)
    local function Current()
        local ok, saved = read()
        if not ok then return end
        saved = type(saved) == "table" and saved or {}
        return {
            x = Finite(saved.x) and saved.x or defaults.x,
            y = Finite(saved.y) and saved.y or defaults.y,
        }
    end
    for _, field in ipairs({ "x", "y" }) do
        add(Slider({ key = item.id .. "." .. field, tooltip = item.tooltip,
            label = item.label .. " — " .. (field == "x" and labels.offsetX or labels.offsetY) },
            WithDefault(offsets, defaults[field]), defaults[field],
            function()
                local current = Current()
                if current then return current[field] end
            end,
            function(value)
                local current = Current()
                if not current then return end
                current[field] = value
                if current.x == defaults.x and current.y == defaults.y then current = nil end
                Write(function() set(current) end)
            end, depends, Pixels))
    end
    add(Button({ key = item.id .. ".reset", label = item.label .. " — " .. labels.resetPlacement,
        tooltip = item.tooltip }, set, depends))
    return true
end

-- Only this table crosses the addon boundary. Keep the registry private.
-- ScreenPlacement is for our own modules, which require this addon.
_G.DeckCentered = { supportsPlacement = true, supportsOffset = true, supportsControls = true,
    ScreenPlacement = ns.ScreenPlacement }
function DeckCentered:RegisterSettings(spec)
    if type(spec) ~= "table" or spec.version ~= 1 then return false, "Unsupported version" end
    if not identifier(spec.id) or not text(spec.name) then return false, "Invalid provider" end
    if ids[spec.id] then return false, "Duplicate provider" end
    local list = spec.settings
    if type(list) ~= "table" or #list == 0 then return false, "Expected settings" end
    for key in pairs(list) do
        if type(key) ~= "number" or key < 1 or key > #list or key % 1 ~= 0 then
            return false, "Expected an ordered list"
        end
    end
    local controls, seen, parents = {}, {}, {}
    for i = 1, #list do
        local item = list[i]
        if type(item) ~= "table" or not identifier(item.id) or seen[item.id]
            or not text(item.label) or not text(item.category)
            or type(item.get) ~= "function" or type(item.set) ~= "function"
            or (item.tooltip ~= nil and not text(item.tooltip)) then
            return false, "Invalid or duplicate setting at " .. i
        end
        seen[item.id] = true

        local depends, parent
        if item.parent ~= nil then
            parent = parents[item.parent]
            if not parent then return false, "Invalid parent at " .. i end
            local wanted = true
            if parent.kind == "dropdown" then
                wanted = item.parentValue
                if wanted == nil or not parent.values[wanted] then return false, "Invalid parent value at " .. i end
            end
            depends = function() return parent.get() == wanted and parent.enabled() end
        end
        local build = builders[item.type]
        local built = build and build(function(control)
            control.parent = parent
            controls[#controls + 1] = control
            return control
        end, item, depends)
        if not built then return false, "Invalid setting at " .. i end
        if item.type == "toggle" or item.type == "dropdown" then parents[item.id] = built end
    end
    -- Commit only once the entire contribution has passed validation.
    ids[spec.id] = true
    local provider = { id = spec.id, name = spec.name, controls = controls }
    ns.providers[#ns.providers + 1] = provider
    if ns.ProviderAdded then ns.ProviderAdded(provider) end
    return true
end
