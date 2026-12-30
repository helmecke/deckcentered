-- Takes the addon icons that the drawer can open off the minimap, and adds
-- library icons to the drawer that are missing there. Other addons' saved
-- settings are only read.
local _, ns = ...

-- A name as it is compared: without color codes, spaces and case.
local function Plain(text)
    local plain = tostring(text or ""):gsub("|cn[^:]*:", ""):gsub("|c%x%x%x%x%x%x%x%x", "")
    return (plain:gsub("|r", ""):gsub("%s", ""):lower())
end

function ns.StartIcons()
    local drawer = ns.DrawerButton()
    if not (drawer and Minimap and C_Timer and C_Timer.NewTicker and C_AddOns and hooksecurefunc) then return end
    ---@cast drawer -?

    -- Per minimap button: what its addon wants, whether it is to be hidden and
    -- whether it is this module that hid it.
    local buttons = {}
    -- The entries this module made: by icon name, and all there ever were.
    local added, ours = {}, {}
    local ready, queued, own, listening, children
    local Pass

    local function Schedule()
        if ready and not queued then
            queued = true
            C_Timer.After(0, Pass)
        end
    end

    local function Allowed(button)
        return not (InCombatLockdown() and button:IsProtected())
    end

    local function Apply(button, state, library)
        if not Allowed(button) then return end
        own = true
        if state.hide then
            if button:IsShown() then
                state.took = true
                button:Hide()
            end
        elseif state.took then
            state.took = false
            if state.wanted then
                -- The library decides from the addon's own settings.
                if state.icon then
                    ---@cast library -?
                    library:Refresh(state.icon)
                else
                    button:Show()
                end
            end
        end
        own = false
    end

    local function Watch(button)
        local state = buttons[button]
        if state then return state end
        state = { wanted = button:IsShown() }
        buttons[button] = state
        for _, method in ipairs({ "Show", "Hide", "SetShown" }) do
            hooksecurefunc(button, method, function(_, value)
                if own then return end
                local wanted = method == "Show" or (method == "SetShown" and value and true) or false
                if wanted ~= state.wanted then
                    state.wanted = wanted
                    Schedule()
                end
            end)
        end
        button:HookScript("OnShow", function()
            if state.hide then Apply(button, state) end
        end)
        return state
    end

    local function Library()
        local library = LibStub and LibStub("LibDBIcon-1.0", true)
        if not library or not (library.objects and library.Refresh) then return end
        if not listening and library.RegisterCallback then
            listening = true
            library.RegisterCallback(ns, "LibDBIcon_IconCreated", Schedule)
        end
        return library
    end

    -- The names that have a drawer entry someone else made: the entries' texts,
    -- and the folder of an addon whose TOC entry is among them.
    local function Names()
        local names, folders = {}, {}
        for _, data in ipairs(drawer.registeredAddons) do
            if not ours[data] then names[Plain(data.text)] = true end
        end
        for index = 1, C_AddOns.GetNumAddOns() do
            if C_AddOns.GetAddOnMetadata(index, "AddonCompartmentFunc") then
                local folder, title = C_AddOns.GetAddOnInfo(index)
                if names[Plain(title)] then folders[Plain(folder)] = true end
            end
        end
        for folder in pairs(folders) do names[folder] = true end
        names[""] = nil
        return names
    end

    local function Add(name, button)
        local entry = {
            text = name,
            icon = button.dataObject.icon,
            notCheckable = true,
            registerForAnyClick = true,
            -- As the library's own entries do.
            func = function(_, input, menu)
                if button.dataObject.OnClick then button.dataObject.OnClick(menu, input.buttonName) end
            end,
        }
        added[name], ours[entry] = entry, true
        drawer:RegisterAddon(entry)
    end

    local function Remove(name)
        local entry = added[name]
        if not entry then return end
        added[name] = nil
        for index, data in ipairs(drawer.registeredAddons) do
            if data == entry then
                table.remove(drawer.registeredAddons, index)
                drawer:UpdateDisplay()
                return
            end
        end
    end

    function Pass()
        queued = false
        children = Minimap:GetNumChildren()
        local library = Library()
        if not DeckMinimapDB.hideIcons then
            for name in pairs(added) do Remove(name) end
            for button, state in pairs(buttons) do
                state.hide = false
                Apply(button, state, library)
            end
            return
        end

        local names = Names()
        local listed, icons = {}, {}
        for name, button in pairs(library and library.objects or {}) do
            icons[button] = true
            local state = Watch(button)
            state.icon = name
            local found = names[Plain(name)]
            -- Switched off in its own addon.
            local off = not state.wanted or (button.db and button.db.hide)
            if found or off then
                Remove(name)
            elseif not added[name] and button.dataObject then
                Add(name, button)
            end
            listed[button] = found or added[name]
        end

        -- Buttons an addon made itself, told by their name.
        for _, child in ipairs({ Minimap:GetChildren() }) do
            if not icons[child] and not child:IsForbidden() and child:GetObjectType() == "Button" then
                local name = child:GetName()
                local bare = name and (name:match("^LibDBIcon10_(.+)$") or name:match("^(.+)MinimapButton$"))
                if bare and names[Plain(bare)] then Watch(child).bare = bare end
            end
        end

        -- A drawer button the player cannot see hides nothing: a skin may keep it
        -- shown under a hidden frame.
        local open = drawer:IsVisible()
        for button, state in pairs(buttons) do
            local found = listed[button] or (state.bare and names[Plain(state.bare)])
            state.hide = open and found and true or false
            Apply(button, state, library)
        end
    end

    ns.RefreshIcons = function()
        if ready then Pass() end
    end

    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("ADDON_LOADED")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:SetScript("OnEvent", function(_, event)
        -- The game reads the TOC entries at this event; the pass runs a frame later.
        if event == "PLAYER_ENTERING_WORLD" then ready = true end
        Schedule()
    end)
    hooksecurefunc(drawer, "UpdateDisplay", Schedule)
    drawer:HookScript("OnShow", Schedule)
    drawer:HookScript("OnHide", Schedule)
    -- A button made without any of these gives no sign of itself.
    C_Timer.NewTicker(1, function()
        if ready and Minimap:GetNumChildren() ~= children then Schedule() end
    end)
end
