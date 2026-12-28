local ADDON_NAME, ns = ...
local providers = {}
ns.categories = { general = {}, display = {}, extensions = {} }
ns.features = {}

-- A built-in module: its account-wide key and default, its General row and the
-- start that receives the settings opener. changed runs after the row is set.
function ns.AddFeature(feature)
    ns.features[#ns.features + 1] = feature
    local key, changed = feature.key, feature.changed
    local rows = ns.categories.general
    rows[#rows + 1] = {
        source = ADDON_NAME, label = feature.label,
        get = function() return DeckCenteredDB[key] end,
        set = function(value)
            DeckCenteredDB[key] = value
            if changed then changed() end
        end,
    }
end

local function text(value)
    return type(value) == "string" and value:find("%S")
end

local function identifier(value)
    return type(value) == "string" and value:match("^[%w_%-]+$")
end

local anchors = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT",
    "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }
local distances = { 0, 8, 16, 24, 32, 48, 64, 96, 128, 192, 256 }
local offsets = { -512, -384, -256, -192, -128, -96, -64, -48, -32, -24, -16, -8,
    0, 8, 16, 24, 32, 48, 64, 96, 128, 192, 256, 384, 512 }

local function NextValue(list, current)
    for i, value in ipairs(list) do
        if value == current then return list[i % #list + 1] end
    end
    return list[1]
end

local function AddPlacementRows(rows, item, source, category)
    local placement, labels = ns.ScreenPlacement, ns.labels
    local defaults, editable = item.defaults, item.editable
    if type(defaults) ~= "table" or not placement.points[defaults.anchor]
        or not placement.validDistance(defaults.x) or not placement.validDistance(defaults.y)
        or type(editable) ~= "table" or not (editable.anchor or editable.x or editable.y) then return false end
    defaults = { anchor = defaults.anchor, x = defaults.x, y = defaults.y }

    local get, set = item.get, item.set
    local function Add(field, label, describe, update)
        if field ~= "reset" and not editable[field] then return end
        rows[#rows + 1] = {
            source = source, category = category, label = item.label .. " — " .. label,
            describe = function()
                if field == "reset" then return false end
                return describe(placement.resolve(defaults, get()))
            end,
            activate = function()
                if field == "reset" then return set(nil) end
                update(placement.resolve(defaults, get()))
            end,
        }
    end
    Add("anchor", labels.anchor, function(value) return labels.anchors[value.anchor] end, function(value)
        set({ anchor = NextValue(anchors, value.anchor), x = defaults.x, y = defaults.y })
    end)
    for axis, field in ipairs({ "x", "y" }) do
        Add(field, labels[field] --[[@as string]], function(value)
            if placement.points[value.anchor][axis] == 0 then return labels.centeredAxis end
            return ("%g px"):format(value[field])
        end, function(value)
            if placement.points[value.anchor][axis] == 0 then return end
            value[field] = NextValue(distances, value[field])
            set(value)
        end)
    end
    Add("reset", labels.resetPlacement)
    return true
end

local function Finite(value)
    return type(value) == "number" and value > -math.huge and value < math.huge
end

local function AddOffsetRows(rows, item, source, category)
    local labels, defaults = ns.labels, item.defaults
    if type(defaults) ~= "table" or not Finite(defaults.x) or not Finite(defaults.y) then return false end
    defaults = { x = defaults.x, y = defaults.y }

    local get, set = item.get, item.set
    local function Value()
        local saved = get()
        saved = type(saved) == "table" and saved or {}
        return {
            x = Finite(saved.x) and saved.x or defaults.x,
            y = Finite(saved.y) and saved.y or defaults.y,
        }
    end
    for _, field in ipairs({ "x", "y" }) do
        rows[#rows + 1] = {
            source = source, category = category,
            label = item.label .. " — " .. (field == "x" and labels.offsetX or labels.offsetY),
            describe = function() return ("%g px"):format(Value()[field]) end,
            activate = function()
                local value = Value()
                -- The next larger step, so an off-step value moves up too.
                local step = offsets[1]
                for _, candidate in ipairs(offsets) do
                    if candidate > value[field] then
                        step = candidate
                        break
                    end
                end
                value[field] = step
                set(value)
            end,
        }
    end
    rows[#rows + 1] = {
        source = source, category = category, label = item.label .. " — " .. labels.resetPlacement,
        describe = function() return false end,
        activate = function() set(nil) end,
    }
    return true
end

-- Only this table crosses the addon boundary. Keep the registry private.
-- ScreenPlacement is for our own modules, which require this addon.
_G.DeckCentered = { supportsPlacement = true, supportsOffset = true, ScreenPlacement = ns.ScreenPlacement }
function DeckCentered:RegisterSettings(spec)
    if type(spec) ~= "table" or spec.version ~= 1 then return false, "Unsupported version" end
    if not identifier(spec.id) or not text(spec.name) then return false, "Invalid provider" end
    if providers[spec.id] then return false, "Duplicate provider" end
    local list = spec.settings
    if type(list) ~= "table" or #list == 0 then return false, "Expected settings" end
    local rows, ids = {}, {}
    for key in pairs(list) do
        if type(key) ~= "number" or key < 1 or key > #list or key % 1 ~= 0 then
            return false, "Expected an ordered list"
        end
    end
    for i = 1, #list do
        local item = list[i]
        if type(item) ~= "table" or not identifier(item.id) or ids[item.id]
            or not text(item.label) or not text(item.category)
            or type(item.get) ~= "function" or type(item.set) ~= "function" then
            return false, "Invalid or duplicate setting at " .. i
        end
        ids[item.id] = true
        local category = item.category == "display" and "display" or "extensions"
        if item.type == "toggle" then
            rows[#rows + 1] = {
                source = spec.name, label = item.label, get = item.get, set = item.set,
                category = category,
            }
        else
            local add = item.type == "placement" and AddPlacementRows
                or item.type == "offset" and AddOffsetRows
            if not add or not add(rows, item, spec.name, category) then
                return false, "Invalid setting at " .. i
            end
        end
    end
    -- Commit only once the entire contribution has passed validation.
    providers[spec.id] = true
    for _, row in ipairs(rows) do
        local category = assert(ns.categories[row.category])
        category[#category + 1] = row
    end
    if ns.SettingsChanged then ns.SettingsChanged() end
    return true
end

-- Refresh rereads rows often, so report a broken getter only once per row.
local function Read(row, get)
    local ok, value = xpcall(get, function(err)
        if row.reported then return end
        row.reported = true
        geterrorhandler()(err)
    end)
    if ok then return true, value end
end

local function Write(write)
    local ok = xpcall(write, geterrorhandler())
    return ok
end

function ns.ReadToggle(row)
    local ok, value = Read(row, row.get)
    if ok and type(value) == "boolean" then return value end
end

function ns.Toggle(row)
    local value = ns.ReadToggle(row)
    if value == nil then return false end
    return Write(function() row.set(not value) end)
end

function ns.ReadSetting(row)
    if row.describe then
        local ok, value = Read(row, row.describe)
        if ok then return value end
    else
        local value = ns.ReadToggle(row)
        if value ~= nil then return value and ns.labels.on or ns.labels.off end
    end
    return ns.labels.error
end

function ns.ActivateSetting(row)
    if row.activate then return Write(row.activate) end
    return ns.Toggle(row)
end
