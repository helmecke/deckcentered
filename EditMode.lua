local _, ns = ...
local owner, helper, manager
local active = false
local bindings = {}
local targets = {}
local callbackOwner = {}
local openMenus = {}
local resizing = {}
local failed = false
-- The footer and manager atlases have transparent margins; this is a
-- screenshot-informed approximation, not an atlas-metadata measurement.
local legendArtOverlap = 7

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

-- This legend describes our physical-key overrides, not native frame focus.
-- Forever's InputIconTextureSetUtility selects the player's active icon set.
local function Icon(key, fallback)
    if InputIconTextureSetUtility and InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture then
        local ok, atlas = pcall(InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture, key)
        if ok and type(atlas) == "string" then
            return "|A:" .. atlas .. ":24:24|a"
        end
    end
    return fallback
end

local function Bounds(frame)
    if not frame or not frame:IsVisible() then return end
    local left, bottom, right, top = frame:GetLeft(), frame:GetBottom(), frame:GetRight(), frame:GetTop()
    if not left or not bottom or not right or not top then return end
    local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return { left * scale, bottom * scale, right * scale, top * scale }
end

local function Overlap(x, y, width, height, rect)
    if not rect then return 0 end
    return math.max(0, math.min(x + width, rect[3]) - math.max(x, rect[1]))
        * math.max(0, math.min(y + height, rect[4]) - math.max(y, rect[2]))
end

local function ChatBounds()
    local rects, seen = {}, {}
    local function Add(frame)
        if frame and not seen[frame] then
            seen[frame] = true
            local rect = Bounds(frame)
            if rect then rects[#rects + 1] = rect end
        end
    end
    -- Edit Mode's selection may cover more than the chat frame itself.
    for _, system in ipairs(manager.registeredSystemFrames) do
        if Enum.EditModeSystem and Enum.EditModeSystem.ChatFrame
            and system.system == Enum.EditModeSystem.ChatFrame then
            Add(system)
            Add(system.Selection)
        end
    end
    -- FloatingChatFrame.lua uses this limit and lookup for active chat windows.
    local maxWindows = Constants and Constants.ChatFrameConstants
        and Constants.ChatFrameConstants.MaxChatWindows
    if type(maxWindows) == "number" and type(FCF_GetChatFrameByID) == "function" then
        for i = 1, maxWindows do Add(FCF_GetChatFrameByID(i)) end
    else
        Add(_G.ChatFrame1)
    end
    return rects
end

local function UpdateLegend()
    local lines = {}
    if bindings.PADLSHOULDER and bindings.PADRSHOULDER then
        lines[#lines + 1] = Icon("PADLSHOULDER", "Left shoulder") .. " / "
            .. Icon("PADRSHOULDER", "Right shoulder") .. "  Select frame"
    end
    if bindings.PADDUP and bindings.PADDDOWN and bindings.PADDLEFT and bindings.PADDRIGHT then
        lines[#lines + 1] = Icon("DIRPAD", "D-pad") .. "  Move"
    end
    if bindings.PADLTRIGGER and bindings.PADRTRIGGER then
        local slider = Slider(Selected())
        if slider then
            lines[#lines + 1] = Icon("PADLTRIGGER", "Left trigger") .. " / "
                .. Icon("PADRTRIGGER", "Right trigger") .. "  " .. slider.name
        end
    end
    if #lines == 0 then helper:Hide(); return end

    local screenWidth, screenHeight = UIParent:GetWidth(), UIParent:GetHeight()
    local scale = manager:GetEffectiveScale() / UIParent:GetEffectiveScale()
    helper:SetScale(scale)
    helper.text:SetText(table.concat(lines, "    "))
    local width = math.min(math.max(1, (screenWidth - 16) / scale), helper.text:GetUnboundedStringWidth() + 20)
    helper.text:SetWidth(math.max(1, width - 20))
    local height = math.min((screenHeight - 16) / scale, math.max(44, helper.text:GetStringHeight() + 20))
    helper:SetSize(width, height)

    local rect = Bounds(manager)
    local dialog = Bounds(_G.EditModeSystemSettingsDialog)
    if rect then
        local chat = ChatBounds()
        local actualWidth, actualHeight = width * scale, height * scale
        local bestX, bestScore, bestAbove
        for _, above in ipairs({ false, true }) do
            local y = above and rect[4] - legendArtOverlap * scale
                or rect[2] - actualHeight + legendArtOverlap * scale
            if y >= 0 and y + actualHeight <= screenHeight then
                for _, candidate in ipairs({ rect[1], rect[3] - actualWidth }) do
                    local x = math.max(8, math.min(candidate, screenWidth - actualWidth - 8))
                    local score = Overlap(x, y, actualWidth, actualHeight, dialog)
                    for _, chatRect in ipairs(chat) do
                        score = score + Overlap(x, y, actualWidth, actualHeight, chatRect)
                    end
                    if not bestScore or score < bestScore then
                        bestX, bestScore, bestAbove = x, score, above
                    end
                end
            end
        end
        helper:ClearAllPoints()
        if bestScore then
            local point = bestAbove and "BOTTOMLEFT" or "TOPLEFT"
            local relative = bestAbove and "TOPLEFT" or "BOTTOMLEFT"
            helper:SetPoint(point, manager, relative, (bestX - rect[1]) / scale,
                bestAbove and -legendArtOverlap or legendArtOverlap)
        else
            -- Neither attached edge fits: clamp to the screen as a last resort.
            local x = math.max(8, math.min(rect[1], screenWidth - actualWidth - 8))
            local y = math.max(0, math.min(rect[2] - actualHeight + legendArtOverlap * scale,
                screenHeight - actualHeight))
            helper:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
        end
    end
    helper:Show()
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
            -- A visual failure must not disable or change the controller bindings.
            local ok = pcall(UpdateLegend)
            if not ok then helper:Hide() end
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
    helper:SetSize(270, 44)
    helper:SetPoint("TOPLEFT", manager, "BOTTOMLEFT", 0, legendArtOverlap)
    helper:SetFrameStrata("DIALOG")
    helper:SetClampedToScreen(true)
    -- Same default slot and neutral border as Blizzard's prompted footer.
    local bg = helper:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetAtlas("gamepad-footer-slot-bg", false)
    local border = helper:CreateTexture(nil, "BORDER")
    border:SetAllPoints()
    border:SetAtlas("gamepad-footer-slot-frameneutral", false)
    helper.text = helper:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    helper.text:SetPoint("TOPLEFT", 10, -10)
    helper.text:SetJustifyH("LEFT")
    helper.text:SetWordWrap(true)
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
