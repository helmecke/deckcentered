local _, ns = ...
local providers = {}
ns.categories = { display = {}, extensions = {} }

local function text(value)
    return type(value) == "string" and value:find("%S")
end

local function identifier(value)
    return type(value) == "string" and value:match("^[%w_%-]+$")
end

-- Only this table crosses the addon boundary. Keep the registry private.
_G.DeckCentered = {}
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
            or item.type ~= "toggle" or not text(item.label) or not text(item.category)
            or type(item.get) ~= "function" or type(item.set) ~= "function" then
            return false, "Invalid or duplicate toggle at " .. i
        end
        ids[item.id] = true
        rows[i] = {
            source = spec.name, label = item.label, get = item.get, set = item.set,
            category = item.category == "display" and "display" or "extensions",
        }
    end
    -- Commit only once the entire contribution has passed validation.
    providers[spec.id] = true
    for _, row in ipairs(rows) do
        local category = ns.categories[row.category]
        category[#category + 1] = row
    end
    if ns.SettingsChanged then ns.SettingsChanged() end
    return true
end

function ns.ReadToggle(row)
    local ok, value = pcall(row.get)
    if ok and type(value) == "boolean" then return value end
end

function ns.Toggle(row)
    local value = ns.ReadToggle(row)
    if value == nil then return false end
    local ok = pcall(row.set, not value)
    return ok
end
