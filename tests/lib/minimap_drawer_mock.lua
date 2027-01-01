-- What DeckCentered_Minimap's drawer parts meet, on top of minimap_mock.lua
-- and list_mock.lua:
-- the addon drawer and its menu (Blizzard_Minimap, Blizzard_Menu), the gamepad
-- radial (Blizzard_Gamepad), LibDBIcon-1.0, the addon list and timers, as read
-- from Forever 71619 and the installed library. Simulation only.
--
-- World(spec) loads the module into it. "spec" holds the minimap mock's options
-- and:
--   addons   { name, title, compartment = true, loaded = false, click }
--   icons    { name, compartment = true, hide = true } made before the module
--   setup    function(M) run before the module loads
--   without  { drawer = true, library = true, list = true }
local function World(spec)
    spec = spec or {}
    local without = spec.without or {}
    local M = assert(loadfile("tests/lib/minimap_mock.lua"))()
    M.clicks, M.gamepad, M.bound, M.ruleOff, M.opened, M.menuOpen = {}, true, false, false, 0, false
    local timers, tickers = {}, {}

    -- One frame: what waits for the next one, then every OnUpdate.
    function M.Frame(seconds)
        local due = timers
        timers = {}
        for _, fn in ipairs(due) do fn() end
        M.Tick(seconds or 0.016)
    end
    function M.Settle()
        for _ = 1, 10 do
            for _, fn in ipairs(tickers) do fn() end
            M.Frame()
        end
        assert(#M.errors == 0, M.errors[1])
    end
    function M.Trigger(event)
        for _, callback in ipairs(M.callbacks[event] or {}) do callback.fn(callback.owner) end
    end

    -- A click function that records what it got.
    local function Click(name)
        return function(first, second, third)
            M.clicks[#M.clicks + 1] = { name = name, first = first, second = second, third = third }
        end
    end

    local function Drawer()
        local drawer = M.CreateFrame("Button", M.holder)
        drawer.registeredAddons = {}
        drawer:Hide()
        function drawer:UpdateDisplay()
            self:SetShown(not M.ruleOff and #self.registeredAddons > 0)
        end
        function drawer:RegisterAddon(data)
            table.insert(self.registeredAddons, data)
            self:UpdateDisplay()
        end
        -- Generates the menu anew, as DropdownButtonMixin:OpenMenu does.
        function drawer:OpenMenu()
            local elements = {}
            table.sort(self.registeredAddons, function(a, b)
                return strcmputf8i(C_StringUtil.StripHyperlinks(a.text), C_StringUtil.StripHyperlinks(b.text)) < 0
            end)
            for _, data in ipairs(self.registeredAddons) do
                elements[#elements + 1] = { text = data.text, data = data, responder = data.func }
            end
            M.entries, M.menuOpen = elements, true
            M.opened = M.opened + 1
        end
        drawer:RegisterEvent("PLAYER_ENTERING_WORLD")
        drawer:SetScript("OnEvent", function()
            drawer:UnregisterEvent("PLAYER_ENTERING_WORLD")
            for _, addon in ipairs(M.addons) do
                if addon.compartment then
                    drawer.registeredAddons[#drawer.registeredAddons + 1] =
                        { text = addon.title or addon.name, func = Click(addon.name) }
                end
            end
            drawer:UpdateDisplay()
        end)
        AddonCompartmentFrame = drawer
        M.drawer = drawer
    end

    -- The drawer's entries with this text.
    function M.Listed(text)
        local found = {}
        for _, data in ipairs(M.drawer.registeredAddons) do
            if data.text == text then found[#found + 1] = data end
        end
        return #found, found[1]
    end

    -- Picks an entry of the open menu and returns what its function got.
    function M.Pick(text, buttonName)
        for _, element in ipairs(M.entries) do
            if element.text == text then
                local before, menu = #M.clicks, { menu = text }
                element.responder(element.data, { context = "MouseButton", buttonName = buttonName or "LeftButton" }, menu)
                assert(#M.clicks == before + 1, "the addon was not clicked: " .. text)
                return M.clicks[#M.clicks], element, menu
            end
        end
        error("not in the menu: " .. text)
    end

    local function Library()
        local lib = { objects = {}, listeners = {}, loggedIn = false }
        function lib.RegisterCallback(owner, event, fn)
            assert(event == "LibDBIcon_IconCreated")
            lib.listeners[owner] = fn
        end
        function lib:Register(name, object, db)
            assert(not self.objects[name], name)
            local button = M.CreateFrame("Button", Minimap)
            button.name, button.dataObject, button.db = "LibDBIcon10_" .. name, object, db
            self.objects[name] = button
            button:Hide()
            if self.loggedIn and not (db and db.hide) then button:Show() end
            if db and db.showInCompartment then self:AddButtonToCompartment(name) end
            for _, fn in pairs(self.listeners) do fn("LibDBIcon_IconCreated", button, name) end
        end
        function lib:AddButtonToCompartment(name)
            local object = self.objects[name]
            if not AddonCompartmentFrame or object.compartmentData then return end
            if object.db then object.db.showInCompartment = true end
            object.compartmentData = { text = name, icon = object.dataObject.icon,
                func = function(_, input, menu) object.dataObject.OnClick(menu, input.buttonName) end }
            AddonCompartmentFrame:RegisterAddon(object.compartmentData)
        end
        function lib:RemoveButtonFromCompartment(name)
            local object = self.objects[name]
            for i, entry in ipairs(AddonCompartmentFrame.registeredAddons) do
                if entry == object.compartmentData then
                    object.compartmentData = nil
                    if object.db then object.db.showInCompartment = nil end
                    table.remove(AddonCompartmentFrame.registeredAddons, i)
                    AddonCompartmentFrame:UpdateDisplay()
                    return
                end
            end
        end
        function lib:Hide(name) self.objects[name]:Hide() end
        function lib:Show(name) self.objects[name]:Show() end
        function lib:Refresh(name)
            local button = self.objects[name]
            if button.db and button.db.hide then button:Hide() else button:Show() end
        end
        -- PLAYER_LOGIN: shows the icons not switched off.
        function lib.Login()
            for name in pairs(lib.objects) do lib:Refresh(name) end
            lib.loggedIn = true
        end
        M.lib = lib
        LibStub = setmetatable({}, { __call = function(_, major, silent)
            assert(silent, "asked for silently")
            if major == "LibDBIcon-1.0" then return lib end
        end })
    end

    -- An addon's library icon. Returns its button.
    function M.Icon(name, options)
        options = options or {}
        local db = { hide = options.hide, showInCompartment = options.compartment, minimapPos = 200 }
        M.lib:Register(name, { icon = "icon-" .. name, OnClick = options.click or Click(name) }, db)
        return M.lib.objects[name], db
    end

    -- A button an addon puts on the minimap itself.
    function M.Button(name, parent)
        local button = M.CreateFrame("Button", parent or Minimap)
        button.name = name
        return button
    end

    local function Radial()
        local radial = M.CreateFrame("Frame", UIParent)
        radial:Hide()
        local right = { buttons = { "time", "calendar", [5] = "pvp" } }
        radial.mainMenuPages = { { buttons = {} }, { buttons = {} }, right }
        radial.inputBindings, radial.SegmentList = {}, {}
        radial.SegmentHighlight = radial:CreateTexture()
        radial.Background = radial:CreateTexture()
        radial.currentIndex, radial.lastDistanceSq, radial.isCancelled = 0, 0, false
        for i = 1, 8 do
            local segment = M.CreateFrame("Frame", radial)
            segment.GetIconOffset = function() return 0, 0 end
            segment.GetIconLabelAnchor = segment.GetIconOffset
            segment.IsEnabled = function(self) return self.handler and true end
            segment.GetSegmentRotationAndOffset = function() return i / 10, i * 10, -i end
            radial.SegmentList[i] = segment
        end
        radial:SetScript("OnHide", function()
            M.bound = false
            M.Trigger("Gamepad.HideMainMenu")
        end)
        GamepadRadial = radial
        M.radial, M.right = radial, right
    end

    -- What the game's entries do when picked.
    M.used = {}
    function M.Turn(number)
        local radial = M.radial
        local page = radial.mainMenuPages[number]
        radial.currentPage = page
        for i, segment in ipairs(radial.SegmentList) do
            local key = page.buttons[i]
            segment.handler = key and function() M.used[#M.used + 1] = key end or nil
        end
    end
    function M.OpenRadial(number)
        M.menuOpen, M.bound = false, true
        M.radial.currentIndex, M.radial.lastDistanceSq, M.radial.isCancelled = 0, 0, false
        M.radial:Show()
        M.Turn(number or 3)
        M.Trigger("Gamepad.ShowMainMenu")
        M.Frame()
    end
    -- The stick at a place (0 for none) as GamepadRadialMixin:ProcessInput leaves it.
    function M.Stick(index, distance)
        local radial = M.radial
        radial.lastDistanceSq = distance or (index == 0 and 0 or 1)
        if index == 0 and radial.currentIndex ~= 0 then
            local segment = radial.SegmentList[radial.currentIndex]
            if segment.handler then
                segment.handler()
                radial:Hide()
            end
        end
        if index ~= radial.currentIndex and index ~= 0 then
            radial.SegmentHighlight:SetDesaturated(not radial.SegmentList[index]:IsEnabled())
        end
        radial.currentIndex = index
        M.Frame()
    end
    function M.Cancel()
        M.radial.isCancelled, M.radial.currentIndex = true, 0
        M.Frame()
    end
    -- The addon's entry while it is on screen.
    function M.Entry()
        for _, frame in ipairs(M.frames) do
            if frame.strata == "FULLSCREEN_DIALOG" and frame:IsVisible() then
                local entry = { frame = frame, place = 0 }
                for _, child in ipairs(frame.children) do
                    if child.kind ~= "Texture" then entry.label = child
                    elseif child.atlas then entry.art = child
                    else entry.icon = child end
                end
                for i, segment in ipairs(M.radial.SegmentList) do
                    if frame.point[2] == segment then entry.place = i end
                end
                return entry
            end
        end
    end

    -- A mouse click on an entry of the game's open drawer menu. Returns what
    -- the entry's function got.
    function M.Mouse(text, buttonName)
        for _, element in ipairs(M.entries) do
            if element.text == text then
                local before = #M.clicks
                element.responder(element.data, { context = "MouseButton", buttonName = buttonName }, { menu = text })
                assert(#M.clicks == before + 1, "the addon was not clicked: " .. text)
                return M.clicks[#M.clicks]
            end
        end
        error("not in the menu: " .. text)
    end

    -- How often the addon's list has opened.
    function M.Lists()
        local count = 0
        for _, sound in ipairs(M.sounds) do
            if sound == "open" then count = count + 1 end
        end
        return count
    end
    -- In the open list: moves down to the row with this text and presses A.
    -- Returns what the addon's click function got, if it records it.
    function M.Choose(text)
        for _ = 1, #M.drawer.registeredAddons do
            local _, selected = M.Shown()
            if selected == text then
                local before = #M.clicks
                M.Tap(GAMEPAD_FACE_BOTTOM)
                assert(not M.List() and M.Bound() == 0, "closed")
                return M.clicks[before + 1]
            end
            M.Tap(GAMEPAD_DPAD_BOTTOM)
        end
        error("not in the list: " .. text)
    end

    local function Install(W)
        C_Timer = {
            After = function(_, fn) timers[#timers + 1] = fn end,
            NewTicker = function(_, fn) tickers[#tickers + 1] = fn end,
        }
        C_AddOns = {
            GetNumAddOns = function() return #W.addons end,
            GetAddOnMetadata = function(index, field)
                assert(field == "AddonCompartmentFunc", field)
                return W.addons[index].compartment and "Func" or nil
            end,
            GetAddOnInfo = function(index) return W.addons[index].name, W.addons[index].title end,
        }
        InputUtil = { IsGamepadUIEnabled = function() return W.gamepad end }
        NORMAL_FONT_COLOR = { GetRGB = function() return 1, 0.82, 0 end }
        DISABLED_FONT_COLOR = { GetRGB = function() return 0.5, 0.5, 0.5 end }
        GamepadMode = { IsBindingGroupActive = function() return W.bound end }
        Menu = {
            GetManager = function() return { IsAnyMenuOpen = function() return W.menuOpen end } end,
            ModifyMenu = function() error("the game's menu is left alone") end,
        }
        AddonCompartmentFrame, LibStub, GamepadRadial = nil, nil, nil
        if not without.drawer then Drawer() end
        if not without.library then Library() end
        Radial()
        assert(loadfile("tests/lib/list_mock.lua"))()(W)
        for _, icon in ipairs(spec.icons or {}) do
            W.Icon(icon.name, icon)
        end
    end

    M.addons = spec.addons or {}
    local options = {}
    for key, value in pairs(spec) do options[key] = value end
    options.loading = true
    -- The registry, and the core's parts that the list is made of.
    options.core = spec.core or function(ns)
        for _, file in ipairs({ "Locales", "SettingsRegistry", "InputState", "BindingOwner", "Wheel", "Footer", "Glow", "List" }) do
            assert(loadfile("DeckCentered/" .. file .. ".lua"))("DeckCentered", ns)
        end
        if without.list then DeckCentered.CanUseList = nil end
    end
    options.setup = function(W)
        Install(W)
        if spec.setup then spec.setup(W) end
    end
    M.Load(options, spec.saved)
    -- PLAYER_LOGIN comes between the addons' loading and the world.
    if M.lib and not spec.loading then M.lib.Login() end
    if not spec.loading then
        M.Fire("PLAYER_ENTERING_WORLD", true, false)
        M.Settle()
    end
    return M
end

return World
