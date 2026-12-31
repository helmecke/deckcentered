-- DeckCentered's pages in Blizzard's Settings panel: the only file that calls
-- Settings. Verified against Forever build 71619.
local _, ns = ...
local L = ns.labels
local main -- the DeckCentered category, once its page exists

local METHODS = { "RegisterVerticalLayoutCategory", "RegisterVerticalLayoutSubcategory",
    "RegisterAddOnCategory", "RegisterProxySetting", "RegisterInitializer", "CreateElementInitializer",
    "CreateCheckbox", "CreateDropdown", "CreateControlTextContainer", "CreateSlider", "CreateSliderOptions",
    "OpenToCategory" }

local function Available()
    if not (Settings and MinimalSliderWithSteppersMixin and CreateSettingsButtonInitializer) then return false end
    for _, name in ipairs(METHODS) do
        if type(Settings[name]) ~= "function" then return false end
    end
    return true
end

-- True while the panel's Defaults run.
local function Restoring()
    return SettingsPanel and SettingsPanel.CheckIsSettingDefaults and SettingsPanel:CheckIsSettingDefaults()
end

-- The text on the DeckCentered page; see SettingsPages.xml.
---@diagnostic disable-next-line: create-global
DeckCenteredSettingsIntroMixin = {}

function DeckCenteredSettingsIntroMixin:Init(initializer)
    self.Text:SetText(initializer:GetData().text)
end

local function Options(control)
    return function()
        local container = Settings.CreateControlTextContainer()
        for _, option in ipairs(control.options) do container:Add(option.value, option.label) end
        return container:GetData()
    end
end

local function AddPage(provider)
    local category = Settings.RegisterVerticalLayoutSubcategory(main, provider.name)
    -- For a subpage this rebuilds the category list, also after it was shown.
    Settings.RegisterAddOnCategory(category)

    local rows, initializers, checkboxes = {}, {}, {}
    local scheduled, refreshing = false, false
    -- What the checkbox rows showed before this frame's first write. A getter
    -- cannot tell: a row also reads its setting without showing it.
    local before
    local function Snapshot()
        if not before then
            before = {}
            for control, box in pairs(checkboxes) do
                before[control] = { value = box.value(), enabled = control.enabled() }
            end
        end
        -- Defaults write in no set order, so a dependent may have seen a state
        -- in between: every parent reports again.
        if Restoring() then
            for control, box in pairs(checkboxes) do
                if box.dependents then before[control].enabled = nil end
            end
        end
        return before
    end
    local function Refresh()
        scheduled, refreshing = false, true
        local seen = assert(before)
        for _, row in ipairs(rows) do
            -- A checkbox plays its sound whenever it is told its value, so it
            -- hears of a change only. Its dependents re-evaluate on the same
            -- signal, so it also reports that it was greyed out or restored.
            local box = checkboxes[row.control]
            local shown = box and seen[row.control]
            if not box or shown.value ~= box.value()
                or (box.dependents and shown.enabled ~= row.control.enabled()) then
                row.setting:NotifyUpdate()
            end
        end
        before, refreshing = nil, false
    end
    -- A setting shows the requested value after its setter returns, so the page
    -- reads the providers' values one frame later.
    local function Schedule()
        if scheduled then return end
        scheduled = true
        C_Timer.After(0, Refresh)
    end

    for _, control in ipairs(provider.controls) do
        local function Tooltip()
            if control.get and control.get() == nil then return L.readFailed end
            return control.tooltip or ""
        end
        local initializer
        if control.kind == "button" then
            initializer = CreateSettingsButtonInitializer(control.label, L.resetPlacement, function()
                Snapshot()
                control.click()
                Schedule()
            end, Tooltip, true)
            Settings.RegisterInitializer(category, initializer)
        else
            local function Value()
                local value = control.get()
                if value == nil then return control.neutral end
                return value
            end
            local setting = Settings.RegisterProxySetting(category,
                "DeckCentered." .. provider.id .. "." .. control.key, control.type, control.label, control.default,
                function()
                    -- The panel writes a default only over a different value.
                    if control.restore and Restoring() and not control.atDefault() then return -1 end
                    return Value()
                end,
                function(value)
                    -- A control repeating what a refresh showed is not a choice.
                    if refreshing then return end
                    local seen = Snapshot()
                    if control.restore and Restoring() then control.restore() else control.set(value) end
                    -- The row shows the choice, also one the provider refuses.
                    if checkboxes[control] then seen[control].value = value end
                    Schedule()
                end)
            rows[#rows + 1] = { control = control, setting = setting }
            if control.kind == "toggle" then
                checkboxes[control] = { value = Value }
                initializer = Settings.CreateCheckbox(category, setting, Tooltip)
            elseif control.kind == "dropdown" then
                initializer = Settings.CreateDropdown(category, setting, Options(control), Tooltip)
            else
                local options = Settings.CreateSliderOptions(0, control.max, 1)
                options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, control.text)
                initializer = Settings.CreateSlider(category, setting, options, Tooltip)
                -- The label can change while the position stays, such as to "Centered".
                initializer.reinitializeOnValueChanged = true
            end
        end
        if control.parent then
            initializer:SetParentInitializer(initializers[control.parent])
            if checkboxes[control.parent] then checkboxes[control.parent].dependents = true end
        end
        initializer:AddModifyPredicate(control.enabled)
        initializers[control] = initializer
    end
end

local function Add(provider)
    xpcall(function() AddPage(provider) end, geterrorhandler())
end

-- Creates the pages for the providers registered so far and for later ones.
function ns.CreateSettingsPages()
    if not Available() then return end
    local category = Settings.RegisterVerticalLayoutCategory("DeckCentered")
    Settings.RegisterInitializer(category,
        Settings.CreateElementInitializer("DeckCenteredSettingsIntroTemplate", { text = L.introduction }))
    -- Its subpages show without a click.
    category:SetExpanded(true)
    Settings.RegisterAddOnCategory(category)
    main = category
    for _, provider in ipairs(ns.providers) do Add(provider) end
    ns.ProviderAdded = Add
end

-- The game refuses addons that show a panel in combat, so this never defers.
function ns.OpenSettings()
    local message
    if InCombatLockdown() then
        message = L.settingsInCombat
    elseif not main then
        message = L.settingsUnavailable
    else
        Settings.OpenToCategory(main:GetID())
        return
    end
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(message) end
end
