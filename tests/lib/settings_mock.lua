-- The parts of Forever's Settings panel that DeckCentered uses, following
-- Gethe/wow-ui-source 2b3f0932 (Blizzard_Settings_Shared, MinimalSlider.lua):
-- a proxy setting writes only a different value and then shows the requested
-- one, a control re-evaluates only when its direct parent's setting reports,
-- Defaults skips settings without a default, a slider repeats a changed value
-- to its setting, and the inbound layer refuses bare function arguments.
local M = { categories = {}, listed = {}, variables = {}, timers = {}, views = {}, combat = false,
    opened = {}, messages = {}, reverse = false, sounds = 0 }

-- A Slider holds single-precision numbers.
local function Single(value)
    local mantissa, exponent = math.frexp(value)
    return math.ldexp(math.floor(mantissa * 2 ^ 24 + 0.5) / 2 ^ 24, exponent)
end

local function Secure(...)
    for i = 1, select("#", ...) do
        assert(type((select(i, ...))) ~= "function", "Function values are not allowed for settings APIs")
    end
end

local Setting = {}
Setting.__index = Setting

function Setting:GetValue() return self.get() end
function Setting:GetVariable() return self.variable end
function Setting:Trigger(value)
    assert(value ~= nil, "OnSettingValueChanged asserts a value")
    local callbacks = {}
    for _, callback in pairs(self.callbacks) do
        table.insert(callbacks, M.reverse and 1 or #callbacks + 1, callback)
    end
    for _, callback in ipairs(callbacks) do callback(value) end
end
function Setting:ApplyValue(value)
    if self.get() ~= value then
        assert(type(value) == self.type, "SetValue requires " .. self.type .. " type, not " .. type(value))
        self.locked = true
        self.write(value)
        self.locked = false
    end
    self:Trigger(value)
end
function Setting:SetValue(value)
    if not self.locked then self:ApplyValue(value) end
end
function Setting:NotifyUpdate() self:Trigger(self.get()) end
function Setting:SetValueToDefault()
    if self.default == nil then return false end
    self:ApplyValue(self.default)
    return true
end

local Initializer = {}
Initializer.__index = Initializer

function Initializer:GetData() return self.data end
function Initializer:GetSetting() return self.data.setting end
function Initializer:GetName()
    if self.data.setting then return self.data.setting.name end
    return self.data.name
end
function Initializer:SetParentInitializer(parent, predicate)
    assert(parent and parent ~= self)
    self.parent = parent
    if predicate then self:AddModifyPredicate(predicate) end
end
function Initializer:AddModifyPredicate(predicate) self.predicates[#self.predicates + 1] = predicate end
function Initializer:EvaluateModifyPredicates()
    for _, predicate in ipairs(self.predicates) do
        if not predicate() then return false end
    end
    return true
end

local function Element(template, data)
    return setmetatable({ template = template, data = data, predicates = {} }, Initializer)
end

local function Category(name, parent)
    local category = { name = name, parent = parent, subcategories = {}, initializers = {}, settings = {} }
    M.categories[#M.categories + 1] = category
    category.id = #M.categories
    function category:GetID() return self.id end
    function category:SetExpanded(expanded) self.expanded = expanded end
    if parent then parent.subcategories[#parent.subcategories + 1] = category end
    return category
end

local function Add(category, template, data)
    local initializer = Element(template, data)
    category.initializers[#category.initializers + 1] = initializer
    return initializer
end

local Settings = {}
M.Settings = Settings

function Settings.RegisterVerticalLayoutCategory(name)
    Secure(name)
    return Category(name)
end
function Settings.RegisterVerticalLayoutSubcategory(parent, name)
    Secure(parent, name)
    return Category(name, parent)
end
-- The category list is rebuilt here, and only here.
function Settings.RegisterAddOnCategory(category)
    Secure(category)
    if not category.parent then M.addon = category end
    M.listed = {}
    for _, sub in ipairs(M.addon and M.addon.subcategories or {}) do M.listed[#M.listed + 1] = sub.name end
end
function Settings.RegisterProxySetting(category, variable, kind, name, default, get, set)
    assert(type(variable) == "string" and type(name) == "string" and type(get) == "function")
    assert(default == nil or type(default) == kind, "default type mismatch: " .. variable)
    assert(not M.variables[variable], "Setting variable '" .. variable .. "' was previously registered.")
    local setting = setmetatable({ variable = variable, type = kind, name = name, default = default,
        get = get, write = set, callbacks = {} }, Setting)
    M.variables[variable] = setting
    category.settings[#category.settings + 1] = setting
    return setting
end
function Settings.RegisterInitializer(category, initializer)
    Secure(category, initializer)
    category.initializers[#category.initializers + 1] = initializer
end
function Settings.CreateElementInitializer(template, data)
    Secure(template, data)
    return Element(template, data)
end
function Settings.CreateCheckbox(category, setting, tooltip)
    assert(setting.type == "boolean")
    return Add(category, "checkbox", { setting = setting, tooltip = tooltip })
end
function Settings.CreateDropdown(category, setting, options, tooltip)
    assert(type(options) == "function")
    return Add(category, "dropdown", { setting = setting, options = options, tooltip = tooltip })
end
function Settings.CreateSliderOptions(minimum, maximum, rate)
    local options = { minValue = minimum, maxValue = maximum, steps = (maximum - minimum) / rate, formatters = {} }
    function options:SetLabelFormatter(label, formatter)
        assert(label == MinimalSliderWithSteppersMixin.Label.Right)
        self.formatters[label] = formatter
    end
    return options
end
function Settings.CreateSlider(category, setting, options, tooltip)
    assert(setting.type == "number" and options)
    return Add(category, "slider", { setting = setting, options = options, tooltip = tooltip })
end
function Settings.CreateControlTextContainer()
    local data = {}
    return {
        Add = function(_, value, label) data[#data + 1] = { value = value, label = label } end,
        GetData = function() return data end,
    }
end
-- Restricted: the game refuses an addon that shows a panel in combat.
function Settings.OpenToCategory(id)
    assert(not M.combat, "ADDON_ACTION_BLOCKED")
    M.opened[#M.opened + 1] = id
end

function M.ButtonInitializer(name, text, click, tooltip, addSearchTags)
    assert(addSearchTags ~= nil)
    return Element("button", { name = name, buttonText = text, buttonClick = click, tooltip = tooltip })
end

-- A displayed element of a page: what the player sees and can do.
local View = {}
View.__index = View

function View:Evaluate()
    -- A checkbox reads its setting here: its data always has an options table.
    if self.initializer.template == "checkbox" then self.initializer.data.setting:GetValue() end
    self.enabled = self.initializer:EvaluateModifyPredicates()
end
function View:Format(value)
    local formatter = self.initializer.data.options.formatters[MinimalSliderWithSteppersMixin.Label.Right]
    self.label = formatter(value)
end
-- Slider:SetValue clamps and reports only a change, which MinimalSlider sends
-- to the setting.
function View:Slide(value)
    local options = self.initializer.data.options
    value = Single(math.max(options.minValue, math.min(options.maxValue, value)))
    if value == self.position then return end
    self.position = value
    self:Format(value)
    self.initializer.data.setting:SetValue(value)
end
function View:Show(value)
    if self.initializer.template == "slider" then
        self:Slide(value)
        if self.initializer.reinitializeOnValueChanged then
            self:Format(self.initializer.data.setting:GetValue())
        end
    elseif self.initializer.template == "dropdown" then
        local current = self.initializer.data.setting:GetValue()
        self.value, self.label = current, "Custom"
        for _, option in ipairs(self.initializer.data.options()) do
            if option.value == current then self.label = option.label end
        end
    else
        self.value = value
        M.sounds = M.sounds + 1
    end
end
function View:Click()
    assert(self.initializer.template == "checkbox")
    if not self.enabled then return end
    self.value = not self.value
    self.initializer.data.setting:SetValue(self.value)
end
-- The mouse's arrow buttons, disabled within half a step of their end. The
-- D-pad (Step) calls OnStepperClicked whatever their state.
function View:Arrow(direction)
    assert(self.initializer.template == "slider")
    local options = self.initializer.data.options
    local step = (options.maxValue - options.minValue) / options.steps
    if direction < 0 and self.position <= options.minValue + step / 2 then return false end
    if direction > 0 and self.position >= options.maxValue - step / 2 then return false end
    self:Step(direction)
    return true
end
function View:Step(direction)
    assert(self.initializer.template == "slider")
    if self.enabled then self:Slide(self.position + direction) end
end
function View:Drag(position)
    assert(self.initializer.template == "slider")
    if self.enabled then self:Slide(Single(math.floor(position + 0.5))) end
end
function View:Choose(value)
    assert(self.initializer.template == "dropdown")
    if self.enabled then self.initializer.data.setting:SetValue(value) end
end
function View:Press()
    assert(self.initializer.template == "button")
    if self.enabled then self.initializer.data.buttonClick() end
end
function View:Tooltip()
    local tooltip = self.initializer.data.tooltip
    if type(tooltip) == "function" then return tooltip() end
    return tooltip
end

function M.Hide()
    for _, view in ipairs(M.views) do
        for _, handle in ipairs(view.handles) do handle[1].callbacks[handle] = nil end
    end
    M.views = {}
end

local function Listen(view, setting, callback)
    local handle = { setting }
    view.handles[#view.handles + 1] = handle
    setting.callbacks[handle] = callback
end

-- Displays a category and returns its elements by name, in order.
function M.Display(category)
    M.Hide()
    local page = {}
    for i, initializer in ipairs(category.initializers) do
        local view = setmetatable({ initializer = initializer, handles = {}, name = initializer:GetName() }, View)
        M.views[i], page[i] = view, view
        if view.name then page[view.name] = view end
        local parent = initializer.parent
        if parent and parent:GetSetting() then
            Listen(view, parent:GetSetting(), function() view:Evaluate() end)
        end
        local setting = initializer.data.setting
        if setting then
            Listen(view, setting, function(value) view:Show(value) end)
            if initializer.template == "slider" then
                -- Init sets the value before it listens for changes.
                local options = initializer.data.options
                view.position = Single(math.max(options.minValue, math.min(options.maxValue, setting:GetValue())))
                view:Format(setting:GetValue())
            elseif initializer.template == "checkbox" then
                view.value = setting:GetValue()
            else
                view:Show(setting:GetValue())
            end
        end
        view:Evaluate()
    end
    return page
end

function M.Page(name)
    for _, category in ipairs(M.categories) do
        if category.name == name then return category end
    end
end

-- The list header's Defaults button: settings of the category only, in no
-- particular order.
function M.Defaults(category, order)
    M.restoring = true
    local settings = {}
    for _, setting in ipairs(category.settings) do
        table.insert(settings, M.reverse and 1 or #settings + 1, setting)
    end
    if order then
        settings = {}
        for i, index in ipairs(order) do settings[i] = category.settings[index] end
    end
    for _, setting in ipairs(settings) do setting:SetValueToDefault() end
    M.restoring = false
end

function M.Timers()
    while #M.timers > 0 do
        local timers = M.timers
        M.timers = {}
        for _, callback in ipairs(timers) do callback() end
    end
end

function M.Install()
    _G.Settings = Settings
    _G.SettingsPanel = { CheckIsSettingDefaults = function() return M.restoring == true end }
    _G.MinimalSliderWithSteppersMixin = { Label = { Right = 2 } }
    _G.CreateSettingsButtonInitializer = M.ButtonInitializer
    _G.C_Timer = { After = function(_, callback) M.timers[#M.timers + 1] = callback end }
    _G.InCombatLockdown = function() return M.combat end
    _G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) M.messages[#M.messages + 1] = message end }
end

return M
