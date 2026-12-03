local ADDON_NAME, ns = ...
local WINDOW_NAME = "DeckCenteredWindow"
local TAB_NAME = WINDOW_NAME .. "GeneralTab"
local FALLBACK_TAB_NAME = WINDOW_NAME .. "Tab1"
local SIDE_TAB_CLAMP_RIGHT = 54
local FALLBACK_TAB_CLAMP_RIGHT = 98
local window

local function UpdateHelp(window)
    if not window then
        return
    end
    if window.deckCenteredFooter then
        window.deckCenteredFooter:SetText("No settings available yet.")
    end
end

local function SelectTab(window, index)
    local tabs = window.deckCenteredTabs or {}
    local count = #tabs
    if count == 0 then
        return
    end

    index = (index - 1) % count + 1
    window.deckCenteredSelectedTab = index
    local panelTemplate = tabs[1].panelTemplate
    if panelTemplate and type(PanelTemplates_SetTab) == "function" then
        PanelTemplates_SetTab(window, index)
    end
    for i, entry in ipairs(tabs) do
        local selected = i == index
        local button = entry.button
        if not entry.panelTemplate and button.SelectedTexture then
            button.SelectedTexture:SetShown(selected)
        elseif not entry.panelTemplate and selected and button.LockHighlight then
            button:LockHighlight()
        elseif not entry.panelTemplate and not selected and button.UnlockHighlight then
            button:UnlockHighlight()
        end
        if entry.page then
            if selected then
                entry.page:Show()
            else
                entry.page:Hide()
            end
        end
    end

    UpdateHelp(window)
end

local function StepTab(window, direction)
    if direction == -1 or direction == 1 then
        SelectTab(window, (window.deckCenteredSelectedTab or 1) + direction)
    end
end

local function CreateWindow()
    window = _G[WINDOW_NAME]
    if not window then
        window = CreateFrame("Frame", WINDOW_NAME, nil, "PortraitFrameTemplate")
    end
    if not window.deckCenteredParented then
        window:SetParent(UIParent)
        window.deckCenteredParented = true
    end
    window:Hide()
    window:SetSize(520, 320)
    window:SetPoint("CENTER")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    window:SetFrameStrata("DIALOG")

    if window.SetTitle then
        window:SetTitle("DeckCentered")
    elseif window.TitleText then
        window.TitleText:SetText("DeckCentered")
    end
    if window.CloseButton then
        window.CloseButton:SetScript("OnClick", function()
            window:Hide()
        end)
    end

    local page = window.deckCenteredPage
    if not page then
        page = CreateFrame("Frame")
        window.deckCenteredPage = page
    end
    page:SetParent(window)
    page:SetPoint("TOPLEFT", window, "TOPLEFT", 16, -54)
    page:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -104, 42)

    local tab = window.deckCenteredGeneralTab
    if tab and not (tab.Icon or tab.deckCenteredPanelTemplate) then
        tab = nil
    end
    tab = tab or _G[TAB_NAME]
    if tab and not (tab.Icon or tab.deckCenteredPanelTemplate) then
        tab = nil
    end
    if not tab then
        local ok, nativeTab = pcall(CreateFrame, "Frame", TAB_NAME, nil, "LargeSideTabButtonTemplate")
        if ok and nativeTab and nativeTab.Icon then
            tab = nativeTab
            window.deckCenteredSideTabFallback = false
        else
            tab = _G[FALLBACK_TAB_NAME]
            if not tab then
                tab = CreateFrame("Button", FALLBACK_TAB_NAME, nil, "PanelTabButtonTemplate")
            end
            tab.deckCenteredPanelTemplate = true
            window.deckCenteredSideTabFallback = true
        end
        window.deckCenteredGeneralTab = tab
    end
    window.deckCenteredSideTabFallback = tab.deckCenteredPanelTemplate and true or false
    tab:SetParent(window)
    tab:SetID(1)
    tab:ClearAllPoints()
    -- Render above this window's border, without raising the window among
    -- other panels. The installed stock close button uses window level +10.
    tab:SetFrameLevel(window:GetFrameLevel() + 5)
    -- The right tab starts flush with the rim. Reserve its width plus 10px
    -- for stock texture/selected-art overhang in the screen clamp.
    local tabOutset = window.deckCenteredSideTabFallback
        and FALLBACK_TAB_CLAMP_RIGHT or SIDE_TAB_CLAMP_RIGHT
    window:SetClampRectInsets(0, -tabOutset, 0, 0)
    if window.deckCenteredSideTabFallback then
        tab:SetText("General")
        tab:SetSize(88, 26)
        tab:SetPoint("TOPLEFT", window, "TOPRIGHT", 0, -52)
        window.Tabs = { tab }
        if type(PanelTemplates_SetNumTabs) == "function" then
            PanelTemplates_SetNumTabs(window, 1)
        end
        tab.deckCenteredPanelTemplate = true
        tab:SetScript("OnClick", function(self)
            SelectTab(window, self:GetID())
        end)
    else
        tab:SetSize(44, 54)
        tab:SetPoint("TOPLEFT", window, "TOPRIGHT", 0, -52)
        tab:EnableMouse(true)
        tab.Icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
        tab:SetScript("OnMouseDown", function(self)
            SelectTab(window, self:GetID())
        end)
        tab:SetScript("OnEnter", function(self)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText("General")
                GameTooltip:Show()
            end
        end)
        tab:SetScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)
    end

    local title = window.deckCenteredPageTitle
    if not title then
        title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
        window.deckCenteredPageTitle = title
    end
    title:SetPoint("TOPLEFT", page, "TOPLEFT", 8, -8)
    title:SetText("General")

    window.deckCenteredTabs = {
        { button = tab, page = page, panelTemplate = window.deckCenteredSideTabFallback },
    }
    if not window.deckCenteredSelectedTab then
        window.deckCenteredSelectedTab = 1
    end

    local footer = window.deckCenteredFooter
    if not footer then
        footer = window:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        window.deckCenteredFooter = footer
    end
    footer:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 18, 14)

    SelectTab(window, window.deckCenteredSelectedTab)
    window.deckCenteredStepTab = function(direction)
        StepTab(window, direction)
    end

    if not window.deckCenteredEscapeRegistered and type(UISpecialFrames) == "table" then
        UISpecialFrames[#UISpecialFrames + 1] = WINDOW_NAME
        window.deckCenteredEscapeRegistered = true
    end

    return window
end

local windowReady

local function ReportOpenFailure(err)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(
            "DeckCentered: could not open its window. Retry with /dc; if it repeats, report: " .. tostring(err))
    end
end

local function OpenWindow()
    if not windowReady then
        local ok, created = pcall(CreateWindow)
        if not ok then
            window = _G[WINDOW_NAME] or window
            if window then
                pcall(window.Hide, window)
            end
            ReportOpenFailure(created)
            return false
        end
        window = created
        windowReady = true
    end
    local ok, err = pcall(window.Show, window)
    if not ok then
        ReportOpenFailure(err)
        return false
    end
    return true
end

SLASH_DECKCENTERED1 = "/dc"
SlashCmdList.DECKCENTERED = function(message)
    if message and message:match("%S") then
        DEFAULT_CHAT_FRAME:AddMessage("DeckCentered: use /dc to open the window.")
        return
    end
    OpenWindow()
end

local function RegisterSettingsLauncher()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
        return
    end

    local panel = CreateFrame("Frame")
    panel.name = "DeckCentered"

    local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    button:SetSize(180, 26)
    button:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    button:SetText("Open DeckCentered")
    button:SetScript("OnClick", function()
        if not OpenWindow() then
            return
        end
        if SettingsPanel and SettingsPanel:IsShown() then
            SettingsPanel:Hide()
        end
    end)

    local checkbox = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    checkbox:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -16)
    local label = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("LEFT", checkbox, "RIGHT", 4, 0)
    label:SetText("Controller controls in Edit Mode")
    checkbox:SetChecked(DeckCenteredDB.enableEditModeControls ~= false)
    checkbox:SetScript("OnClick", function(self)
        DeckCenteredDB.enableEditModeControls = not not self:GetChecked()
        ns.UpdateEditModeControls()
    end)

    local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, addonName)
    if addonName ~= ADDON_NAME then
        return
    end
    self:UnregisterEvent("ADDON_LOADED")
    DeckCenteredDB = type(DeckCenteredDB) == "table" and DeckCenteredDB or {}
    RegisterSettingsLauncher()
    ns.InitializeEditModeControls()
end)
