-- What DeckCentered/List.lua meets, added to a minimap_drawer_mock.lua client:
-- override bindings and their state driver, the controller, the drawer menu's
-- style and sounds (Blizzard_Menu), and native focus that must only be read.
-- M.Press and M.Release model a controller button. Simulation only.
return function(M)
    local Region = getmetatable(M.CreateFrame("Frame"))
    function Region:SetAttribute(name, value) self.attributes = self.attributes or {} self.attributes[name] = value end
    function Region:RegisterForClicks(...) self.clicks = { ... } end
    function Region:SetHeight(height) self.height = height end
    function Region:GetHeight() return self.height end
    function Region:SetJustifyH(value) self.justifyH = value end
    function Region:SetMaxLines(value) self.maxLines = value end
    function Region:GetStringWidth() return 7 * #(self.text or "") end
    function Region:SetAtlas(atlas, atlasSize)
        self.atlas, self.texture, self.coords, self.atlasSize = atlas, nil, "atlas", atlasSize
    end
    function Region:SetTexCoord(...) self.coords = { ... } end
    local setTexture = Region.SetTexture
    function Region:SetTexture(file)
        self.atlas = nil
        return setTexture(self, file)
    end
    function Region:SetClampedToScreen(value) self.clamped = value end
    function Region:SetClampRectInsets(...) self.clampInsets = { ... } end
    function Region:EnableMouseWheel(value) self.wheel = value end
    function Region:CreateAnimationGroup()
        local group = {}
        function group:CreateAnimation(kind)
            assert(kind == "Translation")
            return setmetatable({}, { __index = function() return function() end end })
        end
        function group:SetLooping(value) self.looping = value end
        function group:Play() self.playing = true end
        return group
    end

    local create = CreateFrame
    CreateFrame = function(kind, name, parent, template)
        local frame = create(kind, name, parent, template)
        frame.level = parent and parent.level + 1 or 0
        if template == "FrameGlowTemplate" then M.Glow(frame, parent) end
        if template == "GamepadScrollBarHintTemplate" then M.ScrollHint(frame) end
        if name then
            frame.name = name
            _G[name] = frame
        end
        return frame
    end
    UIParent:SetSize(1280, 768)

    function Region:GetFrameLevel() return self.level end
    function Region:GetFrameStrata() return self.strata or self.parent and self.parent:GetFrameStrata() or "MEDIUM" end

    -- The game's CVars, and FrameGlowTemplate as FocusEffects.lua loads it: the
    -- atlas by the parent's layout, colour and opacity only when a setting
    -- changes.
    M.cvars = { GamepadFocusStateColor = "1", GamepadFocusStateOpacity = "0.8" }
    C_CVar = { GetCVar = function(name) return M.cvars[name] end }
    local watching = {}
    CVarCallbackRegistry = { RegisterCallback = function(_, name, callback, owner)
        watching[name] = watching[name] or {}
        watching[name][owner] = callback
    end }
    function M.SetCVar(name, value)
        M.cvars[name] = value
        for _, callback in pairs(watching[name] or {}) do callback() end
    end
    local atlases = { PortraitFrameTemplate = "gamepad-uiframemetal-largeportrait-focus",
        Dialog = "gamepad-uiframediamondmetal-focus-large",
        MenuProxyTemplate = "gamepad-menuproxy-focus-prototype" }
    local colors = { { 1, 0.9, 0.4 }, { 0, 0, 0 }, { 0.3, 0.5, 1 } }
    function M.Glow(frame, parent)
        assert(not M.noGlowTemplate, "unknown template FrameGlowTemplate")
        frame.GlowTexture = frame:CreateTexture()
        frame.GlowTexture:SetAtlas(atlases[parent.layoutType] or "")
        CVarCallbackRegistry:RegisterCallback("GamepadFocusStateColor", function()
            frame.GlowTexture:SetVertexColor(unpack(colors[tonumber(M.cvars.GamepadFocusStateColor)]))
        end, frame)
        CVarCallbackRegistry:RegisterCallback("GamepadFocusStateOpacity", function()
            frame:SetAlpha(tonumber(M.cvars.GamepadFocusStateOpacity))
        end, frame)
    end
    -- The game's GamepadScrollBarHintTemplate: 32 wide and high, hidden, with
    -- art 8 beyond.
    function M.ScrollHint(frame)
        assert(not M.noScrollTemplate, "unknown template GamepadScrollBarHintTemplate")
        frame.scrollHint = true
        frame:SetSize(32, 32)
        frame.Texture = frame:CreateTexture()
        frame.Texture:SetAtlas("gamepad-xbox1-stick-updown-flat-normal")
        frame:Hide()
    end
    -- The scrollbar icons on screen.
    function M.ScrollHints()
        local shown = {}
        for _, frame in ipairs(M.frames) do
            if frame.scrollHint and frame:IsVisible() then shown[#shown + 1] = frame end
        end
        return shown
    end

    -- The glows on screen.
    function M.Glows()
        local shown = {}
        for _, frame in ipairs(M.frames) do
            if frame.GlowTexture and frame:IsVisible() then shown[#shown + 1] = frame end
        end
        return shown
    end

    -- Keys: the game's own actions, another addon's overrides and ours.
    -- The overrides of each key, the latest last: it wins. M.foreign models one
    -- that wins even over a later one.
    local held, override, took = {}, {}, {}
    M.held, M.foreign, M.game, M.fell = held, {}, {}, {}
    GAMEPAD_DPAD_TOP, GAMEPAD_DPAD_BOTTOM = "PADDUP", "PADDDOWN"
    GAMEPAD_FACE_BOTTOM, GAMEPAD_FACE_RIGHT = "PAD1", "PAD2"
    GAMEPAD_SHOULDER_LEFT, GAMEPAD_SHOULDER_RIGHT = "PADLSHOULDER", "PADRSHOULDER"
    local drivers = {}
    local function Set(owner, key, action)
        local stack = override[key] or {}
        override[key] = stack
        for index = #stack, 1, -1 do
            if stack[index].owner == owner then table.remove(stack, index) end
        end
        if action then stack[#stack + 1] = { owner = owner, action = action } end
    end
    local function Ours(key)
        for _, entry in ipairs(override[key] or {}) do
            if drivers[entry.owner] then return true end
        end
        return false
    end
    local function Top(key)
        local stack = override[key]
        return stack and stack[#stack] and stack[#stack].action
    end
    -- Another addon, or the game, binds a key; nil takes its binding away.
    M.binds = 0
    function M.Override(key, action) Set("other", key, action) end
    function RegisterAttributeDriver(owner, attribute, values)
        assert(attribute == "state-combat" and values == "[combat] combat; normal")
        drivers[owner] = true
    end
    function SetOverrideBindingClick(owner, priority, key, name, button)
        assert(not M.combat and drivers[owner] and priority == true)
        M.binds = M.binds + 1
        Set(owner, key, "CLICK " .. name .. ":" .. button)
    end
    function ClearOverrideBindings(owner)
        assert(not M.combat and drivers[owner])
        for key in pairs(override) do Set(owner, key) end
    end
    function GetBindingAction(key, checkOverride)
        if checkOverride then return M.foreign[key] or Top(key) or "GAME_" .. key end
        return "GAME_" .. key
    end
    function IsKeyDown(key) return held[key] == true end
    function M.Bound()
        local count = 0
        for key in pairs(override) do
            if Ours(key) then count = count + 1 end
        end
        return count
    end

    -- Down and up go where the binding points at that moment.
    function M.Press(key)
        held[key] = true
        local action = GetBindingAction(key, true)
        local name = action:match("^CLICK (.+):LeftButton$")
        if name then
            took[key] = true
            _G[name].scripts.OnClick(_G[name], "LeftButton", true)
        else
            took[key] = false
            M.game[#M.game + 1] = key
        end
    end
    function M.Release(key)
        held[key] = nil
        if took[key] and not Ours(key) then M.fell[#M.fell + 1] = key end
        took[key] = nil
    end
    function M.Tap(key)
        M.Press(key)
        M.Frame()
        M.Release(key)
        M.Frame()
        M.Frame()
    end

    -- The secure state driver clears the bindings as combat starts.
    local combat = M.Combat
    function M.Combat(on)
        if on then
            M.combat = false
            for key in pairs(override) do
                for owner in pairs(drivers) do Set(owner, key) end
            end
        end
        combat(on)
    end

    M.pad, M.devices = true, { 1 }
    C_GamePad = {
        IsEnabled = function() return M.pad end,
        GetAllDeviceIDs = function() return M.devices end,
    }
    M.iconSet = "xbox"
    InputIconTextureSetUtility = { GetNormalActiveInputIconButtonTexture = function(key)
        return M.iconSet .. "-" .. key
    end }

    M.missing = {}
    C_Texture = { GetAtlasInfo = function(atlas)
        if M.missing[atlas] then return end
        if atlas == "gamepad-largecursor-white" then return { width = 50, height = 40 } end
        if atlas:find("^atlas%-") or atlas:find("^gamepad%-") then return { width = 64, height = 64 } end
        if atlas:find("%-PAD") then return { width = 64, height = 64 } end
    end }

    M.sounds = {}
    function PlaySound(kit) M.sounds[#M.sounds + 1] = kit end
    local style = {}
    function style:Generate()
        local background = self:AttachTexture()
        background:SetAtlas("common-dropdown-bg")
        background:SetPoint("TOPLEFT", -10, 3)
        self.background = background
    end
    function style:GetInset() return { left = 8, top = 8, right = 8, bottom = 15 } end
    function style:GetChildExtentPadding() return { width = 20, height = 0 } end
    MenuVariants = {
        GetDefaultMenuMixin = function() return style end,
        GetDropdownOpenSoundKit = function() return "open" end,
        GetDropdownCloseSoundKit = function() return "close" end,
        GetButtonSoundKit = function() return "pick" end,
    }
    GameFontHighlight, GameFontNormal = {}, {}
    local de = GetLocale() == "deDE"
    ACTION_LABEL_SELECT, FRAME_ACTION_CLOSE = de and "Auswählen" or "Select", de and "Schließen" or "Close"
    GAMEPAD_SMARTNAV_CURSOR_COLOR = { GetRGBA = function() return 1, 0.9, 0, 1 end }
    strcmputf8i = function(a, b)
        a, b = a:lower(), b:lower()
        return a < b and -1 or a > b and 1 or 0
    end
    C_StringUtil = { StripHyperlinks = function(text) return (text:gsub("|H.-|h(.-)|h", "%1")) end }

    -- Native focus and smart navigation: read at most, never touched.
    M.focused = false
    local function Untouched(what)
        return function() error("addon code touched " .. what) end
    end
    GamepadMode.FrameControlsManager = setmetatable({}, {
        __index = function(_, key)
            if key == "isUIFocused" then return M.focused end
            error("addon code touched FrameControlsManager." .. key)
        end,
        __newindex = Untouched("FrameControlsManager"),
    })
    SmartNavigation = setmetatable({}, { __index = Untouched("SmartNavigation"),
        __newindex = Untouched("SmartNavigation") })
    StaticPopup1 = M.CreateFrame("Frame", UIParent)
    StaticPopup1:Hide()

    -- The list while it is on screen: its frame and the shown rows.
    function M.List()
        for _, frame in ipairs(M.frames) do
            if frame.measure and frame:IsVisible() then
                local shown = {}
                for _, child in ipairs(frame.children) do
                    if child.kind == "Button" and child.shown then shown[#shown + 1] = child end
                end
                return frame, shown
            end
        end
    end
    -- The shown rows' texts, and the selected one.
    function M.Shown()
        local frame, rows = M.List()
        if not frame then return end
        local texts, selected = {}, nil
        for index, row in ipairs(rows) do
            texts[index] = row.label.text
            if row.highlight.shown then
                assert(not selected, "one highlight")
                selected = row.label.text
            end
        end
        return texts, selected
    end
end
