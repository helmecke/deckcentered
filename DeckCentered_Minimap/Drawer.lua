-- The game's addon drawer, AddonCompartmentFrame, and its entries as a list of
-- DeckCentered's. The game's menu is not opened: a menu opened by addon code
-- takes no controller input. Nothing here writes to the drawer.
local _, ns = ...

-- The drawer, or nothing when the client lacks a part of it.
function ns.DrawerButton()
    local drawer = AddonCompartmentFrame
    if drawer and drawer.registeredAddons and drawer.RegisterAddon and drawer.UpdateDisplay then
        return drawer
    end
end

-- A name as it is compared: without color codes, spaces and case.
function ns.Plain(text)
    local plain = tostring(text or ""):gsub("|cn[^:]*:", ""):gsub("|c%x%x%x%x%x%x%x%x", "")
    return (plain:gsub("|r", ""):gsub("%s", ""):lower())
end

-- The folders of the addons whose TOC entry has one of these names: by title
-- in, by folder out, both plain.
---@param names table<string, boolean>
function ns.Folders(names)
    local folders = {}
    for index = 1, C_AddOns.GetNumAddOns() do
        if C_AddOns.GetAddOnMetadata(index, "AddonCompartmentFunc") then
            local folder, title = C_AddOns.GetAddOnInfo(index)
            if names[ns.Plain(title)] then folders[ns.Plain(folder)] = true end
        end
    end
    return folders
end

-- The library icon that carries one of the entry's names.
local function Icon(data)
    ---@type any
    local library = LibStub and LibStub("LibDBIcon-1.0", true)
    if not (library and library.objects) then return end
    local names = { [ns.Plain(data.text)] = true }
    local folders = ns.Folders(names)
    local found
    for name, button in pairs(library.objects) do
        if button.dataObject and button.dataObject.OnClick then
            if names[ns.Plain(name)] then return button end
            if folders[ns.Plain(name)] then found = button end
        end
    end
    return found
end

-- What picking the entry does: a left click on its library icon, which may
-- differ from its drawer entry, else a left click on the entry.
local function Activate(data)
    local button = Icon(data)
    if button then
        return function() button.dataObject.OnClick(button, "LeftButton") end
    end
    -- "list" stands in place of the menu.
    return function(list)
        if data.func then data.func(data, { buttonName = "LeftButton" }, list) end
    end
end

-- The game calls an entry's tooltip handler with the row's button and the menu's
-- element description, whose text the library's entries read. The entry itself
-- stands in for the description.
local function Tooltip(handler, data)
    if handler then
        return function(row) handler(row, data) end
    end
end

-- Another addon may have registered an entry without a name.
local function Name(data)
    return tostring(data.text or "")
end

local function Before(a, b)
    return strcmputf8i(C_StringUtil.StripHyperlinks(Name(a)), C_StringUtil.StripHyperlinks(Name(b))) < 0
end

-- Opens a list of what the drawer holds, in the order of its menu, at the
-- drawer button. Returns what DeckCentered:OpenList returns.
function ns.OpenAddonList()
    local drawer = ns.DrawerButton()
    if not drawer then return false end
    local entries = {}
    for index, data in ipairs(drawer.registeredAddons) do entries[index] = data end
    table.sort(entries, Before)
    local rows = {}
    for index, data in ipairs(entries) do
        rows[index] = { text = Name(data), icon = data.icon, activate = Activate(data),
            enter = Tooltip(data.funcOnEnter, data), leave = Tooltip(data.funcOnLeave, data) }
    end
    return DeckCentered:OpenList({ anchor = drawer, rows = rows })
end
