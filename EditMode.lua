local _, ns = ...
local owner, helper, manager
local active = false
local bindings = {}
local targets = {}
local callbackOwner = {}
local openMenus = {}
local resizing = {}
local failed = false

local movement = {
    PADDUP = "UP", PADDDOWN = "DOWN",
    PADDLEFT = "LEFT", PADDRIGHT = "RIGHT",
}
local keys = {
    "PADLSHOULDER", "PADRSHOULDER",
    "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT",
    "PADLTRIGGER", "PADRTRIGGER",
}
-- Only use native slider settings, never raw frame scaling.
local sizeNames = {
    ActionBar = { "IconSize" }, AuraFrame = { "IconSize" },
    Bags = { "Size" }, CastBar = { "BarSize" },
    ChatFrame = { "Width", "Height" }, CooldownViewer = { "IconSize", "BarWidthScale" },
    DamageMeter = { "FrameWidth" }, DurabilityFrame = { "Size" },
    EncounterEvents = { "OverallSize", "BarWidth" }, GroupFinder = { "Size" },
    LossOfControl = { "Size" }, MicroMenu = { "Size" }, Minimap = { "Size" },
    PersonalResourceDisplay = { "Size", "BarWidth" }, StatusTrackingBar = { "Size" },
    SwingTimer = { "Scale", "Width" }, TimerBars = { "Size" },
    UnitFrame = { "FrameSize", "FrameWidth" }, VehicleSeatIndicator = { "Size" },
}

local function ClearBindings()
    if owner and not InCombatLockdown() then
        ClearOverrideBindings(owner)
        bindings = {}
    end
end

local function Selectable(system)
    return system and system.Selection and system.Selection:IsVisible()
        and type(system.HasValidSelectionRect) == "function" and system:HasValidSelectionRect()
        and type(system.IsInitialized) == "function" and system:IsInitialized()
end

local function Selected()
    local dialog = _G.EditModeSystemSettingsDialog
    local system = dialog and dialog:IsVisible() and dialog.attachedToSystem
    if Selectable(system) then return system end
end

local function ModalOpen()
    if next(openMenus) then return true end
    local menu = Menu and Menu.GetManager and Menu.GetManager()
    if menu and menu:IsAnyMenuOpen() then return true end
    for _, name in ipairs({ "EditModeLayoutDialog", "EditModeImportLayoutDialog",
        "EditModeImportLayoutLinkDialog", "EditModeUnsavedChangesDialog" }) do
        local frame = _G[name]
        if frame and frame:IsVisible() then return true end
    end
    for i = 1, 4 do
        local frame = _G["StaticPopup" .. i]
        if frame and frame:IsVisible() then return true end
    end
    return false
end

local function Ready()
    if failed or not active or not manager or not manager:IsVisible() or InCombatLockdown()
        or DeckCenteredDB.enableEditModeControls == false
        or not Enum.InputDeviceInterfaceType
        or C_CVar.GetCVar("InputDeviceInterfaceStyle") ~= tostring(Enum.InputDeviceInterfaceType.Gamepad)
        or manager:IsEditModeLocked() or ModalOpen() or next(resizing) then
        return false
    end
    -- SelectSystem calls HighlightSystem on other frames, which stops their drag.
    for _, system in ipairs(manager.registeredSystemFrames) do
        if system.isDragging then return false end
    end
    return true
end

local function Slider(system)
    if not system or not Enum.EditModeSystem or not Enum.EditModeSettingDisplayType
        or not system.settingDisplayInfoMap or type(system.ShouldShowSetting) ~= "function"
        or type(system.UpdateDisplayInfoOptions) ~= "function" then return end
    for name, names in pairs(sizeNames) do
        if Enum.EditModeSystem[name] == system.system then
            local enumName = name == "ChatFrame" and "EditModeChatFrameDisplayOnlySetting"
                or "EditMode" .. name .. "Setting"
            local settingEnum = Enum[enumName]
            if not settingEnum then return end
            for _, settingName in ipairs(names) do
                local setting = settingEnum[settingName]
                local info = setting and system.settingDisplayInfoMap[setting]
                if info and info.type == Enum.EditModeSettingDisplayType.Slider
                    and system:ShouldShowSetting(setting) then
                    info = system:UpdateDisplayInfoOptions(info)
                    if info and type(info.minValue) == "number" and type(info.maxValue) == "number"
                        and type(info.stepSize) == "number" and info.stepSize > 0 then return info end
                end
            end
            return
        end
    end
end

local function CanMove(system)
    -- ProcessMovementKey unlocks PlayerCastingBarFrame as a side effect.
    return system and system ~= _G.PlayerCastingBarFrame
        and type(system.CanBeMoved) == "function" and system:CanBeMoved()
        and type(system.ProcessMovementKey) == "function"
end

local function HasAdjacent(selected)
    for _, system in ipairs(manager.registeredSystemFrames) do
        if system ~= selected and Selectable(system) then return true end
    end
    return false
end

local function Fail(err)
    failed = true
    ClearBindings()
    if helper then helper:Hide() end
    geterrorhandler()(err)
end

local function Handle(key)
    if not Ready() then ClearBindings(); return end
    local selected = Selected()
    if key == "PADLSHOULDER" or key == "PADRSHOULDER" then
        local frames = manager.registeredSystemFrames
        local direction = key == "PADRSHOULDER" and 1 or -1
        local start = direction > 0 and 0 or #frames + 1
        for i, frame in ipairs(frames) do
            if frame == selected then start = i; break end
        end
        for offset = 1, #frames do
            local frame = frames[(start - 1 + direction * offset) % #frames + 1]
            if Selectable(frame) then manager:SelectSystem(frame); break end
        end
    elseif movement[key] and CanMove(selected) then
        selected:ProcessMovementKey(movement[key])
    elseif (key == "PADLTRIGGER" or key == "PADRTRIGGER") and selected then
        local slider = Slider(selected)
        if slider then
            local value = selected:GetSettingValue(slider.setting)
            if not issecretvalue(value) and type(value) == "number" then
                local direction = key == "PADRTRIGGER" and 1 or -1
                value = math.max(slider.minValue, math.min(slider.maxValue, value + direction * slider.stepSize))
                manager:OnSystemSettingChange(selected, slider.setting, value)
            end
        end
    end
    ns.UpdateEditModeControls()
end

local function UpdateControls()
    if not owner or InCombatLockdown() then return end
    local desired = {}
    local selected
    if Ready() then
        selected = Selected()
        if HasAdjacent(selected) then
            desired.PADLSHOULDER, desired.PADRSHOULDER = true, true
        end
        if CanMove(selected) then
            for key in pairs(movement) do desired[key] = true end
        end
        if Slider(selected) then desired.PADLTRIGGER, desired.PADRTRIGGER = true, true end
    end
    for _, key in ipairs(keys) do
        if not not desired[key] ~= not not bindings[key] then
            ClearBindings()
            for _, bindKey in ipairs(keys) do
                if desired[bindKey] then
                    SetOverrideBindingClick(owner, true, bindKey, targets[bindKey], "LeftButton")
                    bindings[bindKey] = true
                end
            end
            break
        end
    end
    if helper then
        if Ready() then
            local text = HasAdjacent(selected) and "LB / RB: Select frame" or "No other frame to select"
            if CanMove(selected) then text = text .. "\nD-pad: Move" end
            local slider = Slider(selected)
            if slider then text = text .. "\nLT / RT: " .. slider.name end
            helper.text:SetText(text)
            helper:Show()
        else
            helper:Hide()
        end
    end
end

function ns.UpdateEditModeControls()
    local ok, err = pcall(UpdateControls)
    if not ok then Fail(err) end
end

function ns.InitializeEditModeControls()
    manager = _G.EditModeManagerFrame
    if not manager or type(manager.registeredSystemFrames) ~= "table"
        or not EventRegistry or not EventRegistry.RegisterCallback then return end
    owner = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
    owner:SetAttribute("_onstate-combat", [[
        if newstate == "combat" then self:ClearBindings() end
    ]])
    RegisterAttributeDriver(owner, "state-combat", "[combat] combat; normal")
    helper = CreateFrame("Frame", nil, UIParent)
    helper:SetSize(250, 70)
    helper:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 12, -155)
    helper:SetFrameStrata("DIALOG")
    local bg = helper:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.04, 0.07, 0.12, 0.94)
    helper.text = helper:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    helper.text:SetPoint("TOPLEFT", 10, -8)
    helper.text:SetJustifyH("LEFT")
    helper:Hide()
    for _, key in ipairs(keys) do
        local name = "DeckCenteredEditMode" .. key
        local button = CreateFrame("Button", name, UIParent)
        button:SetSize(1, 1)
        button:SetPoint("BOTTOMRIGHT", UIParent, "TOPLEFT", -1, 1)
        button:RegisterForClicks("AnyDown")
        button:SetScript("OnClick", function()
            local ok, err = pcall(Handle, key)
            if not ok then Fail(err) end
        end)
        targets[key] = name
    end
    EventRegistry:RegisterCallback("EditMode.Enter", function()
        active = true
        failed = false
        ns.UpdateEditModeControls()
    end, callbackOwner)
    EventRegistry:RegisterCallback("EditMode.Exit", function()
        active = false
        resizing = {}
        ns.UpdateEditModeControls()
    end, callbackOwner)
    -- Blizzard_Menu/Menu.lua broadcasts these for every menu proxy, including
    -- submenus. OnShow can precede manager registration, so track frames too.
    EventRegistry:RegisterCallback("MenuProxy.OnShow", function(_, frame)
        openMenus[frame] = true
        ns.UpdateEditModeControls()
    end, callbackOwner)
    EventRegistry:RegisterCallback("MenuProxy.OnHide", function(_, frame)
        openMenus[frame] = nil
        ns.UpdateEditModeControls()
    end, callbackOwner)
    -- Native lock and hide transitions must release overrides synchronously.
    hooksecurefunc(manager, "SetEditModeLockState", ns.UpdateEditModeControls)
    hooksecurefunc(manager, "ClearEditModeLockState", ns.UpdateEditModeControls)
    hooksecurefunc(manager, "SelectSystem", ns.UpdateEditModeControls)
    hooksecurefunc(manager, "ClearSelectedSystem", ns.UpdateEditModeControls)
    manager:HookScript("OnHide", ns.UpdateEditModeControls)
    manager:HookScript("OnShow", ns.UpdateEditModeControls)
    for _, system in ipairs(manager.registeredSystemFrames) do
        if system.Selection then
            system.Selection:HookScript("OnDragStart", ns.UpdateEditModeControls)
            system.Selection:HookScript("OnDragStop", ns.UpdateEditModeControls)
            system.Selection:HookScript("OnShow", ns.UpdateEditModeControls)
            system.Selection:HookScript("OnHide", ns.UpdateEditModeControls)
        end
        local resizeButton = system.EditModeResizeButton
        if resizeButton then
            resizeButton:HookScript("OnMouseDown", function()
                resizing[resizeButton] = true
                ns.UpdateEditModeControls()
            end)
            local function StopResize()
                resizing[resizeButton] = nil
                ns.UpdateEditModeControls()
            end
            resizeButton:HookScript("OnMouseUp", StopResize)
            resizeButton:HookScript("OnHide", StopResize)
        end
    end
    for _, name in ipairs({ "EditModeLayoutDialog", "EditModeImportLayoutDialog",
        "EditModeImportLayoutLinkDialog", "EditModeUnsavedChangesDialog",
        "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4" }) do
        local frame = _G[name]
        if frame then
            frame:HookScript("OnShow", ns.UpdateEditModeControls)
            frame:HookScript("OnHide", ns.UpdateEditModeControls)
        end
    end
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_REGEN_DISABLED")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("CVAR_UPDATE")
    events:RegisterEvent("GAME_PAD_ACTIVE_CHANGED")
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            bindings = {}
            helper:Hide()
        end
        ns.UpdateEditModeControls()
    end)
    -- Covers native selection, menu and drag transitions without assuming their
    -- internal callbacks. Every click also rechecks the full state.
    local elapsedSinceUpdate = 0
    events:SetScript("OnUpdate", function(_, elapsed)
        elapsedSinceUpdate = elapsedSinceUpdate + elapsed
        if active and elapsedSinceUpdate >= 0.1 then
            elapsedSinceUpdate = 0
            ns.UpdateEditModeControls()
        end
    end)
end
