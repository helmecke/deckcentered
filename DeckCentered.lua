local ADDON_NAME, ns = ...
local WINDOW_NAME = "DeckCenteredWindow"
-- The right tab starts flush with the rim. Reserve its width plus 10px
-- for stock texture/selected-art overhang in the screen clamp.
local TAB_OUTSET = 54
local ICONS = {
    general = "Interface\\Icons\\INV_Misc_Gear_01",
    display = "Interface\\Icons\\INV_Misc_PocketWatch_01",
    extensions = "Interface\\Icons\\INV_Misc_Gear_02",
}
local window, content

local L = ns.labels
local MAX_VISIBLE_ROWS = 5
local ROW_HEIGHT, ROW_SPACING = 32, 4
local PAGE_LEFT, PAGE_RIGHT, PAGE_TOP, PAGE_BOTTOM = 24, 24, 62, 42
local ROWS_TOP = 30

local function FitRows(entry)
    local width = window.deckCenteredRowWidth
    local top = window.deckCenteredPageTop
    entry.page:ClearAllPoints()
    entry.page:SetPoint("TOPLEFT", window, "TOPLEFT", PAGE_LEFT, -top)
    entry.page:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAGE_RIGHT, PAGE_BOTTOM)
    for _, button in ipairs(entry.buttons) do
        button:SetSize(width, ROW_HEIGHT)
        if button.Text then button.Text:SetWidth(math.max(1, width - 18)) end
    end
end

local function Refresh()
    local entry = window.deckCenteredTabs[window.deckCenteredSelectedTab]
    local focused = window.deckCenteredFocused
    local count = window.deckCenteredVisibleRows
    local first = math.max(1, entry.cursor - count + 1)
    for i, button in ipairs(entry.buttons) do
        local index = first + i - 1
        local row = i <= count and entry.rows[index]
        button.index = row and index or nil
        if row then
            local state = entry.failed == row and L.error or ns.ReadSetting(row)
            local selected = focused and index == entry.cursor
            if selected then button:LockHighlight() else button:UnlockHighlight() end
            button:SetText((selected and "> " or "") .. row.label .. (state and ": " .. state or ""))
            button:Show()
        else
            button:Hide()
        end
    end
    window.deckCenteredFooter:SetText(count > 0 and (L.source .. entry.rows[entry.cursor].source
        .. "  (" .. entry.cursor .. "/" .. #entry.rows .. ")") or "")
end

local function Move(direction)
    local entry = window.deckCenteredTabs[window.deckCenteredSelectedTab]
    entry.cursor = math.max(1, math.min(#entry.rows, entry.cursor + direction))
    Refresh()
end

local function Activate()
    if window.deckCenteredVisibleRows == 0 then return end
    local entry = window.deckCenteredTabs[window.deckCenteredSelectedTab]
    local row = entry.rows[entry.cursor]
    entry.failed = nil
    if not ns.ActivateSetting(row) then entry.failed = row end
    Refresh()
end

local function SelectTab(window, index)
    local tabs = window.deckCenteredTabs
    index = (index - 1) % #tabs + 1
    window.deckCenteredSelectedTab = index
    for i, entry in ipairs(tabs) do
        local selected = i == index
        -- LargeSideTabButtonTemplate declares SelectedTexture.
        if entry.button.SelectedTexture then entry.button.SelectedTexture:SetShown(selected) end
        if selected then entry.page:Show() else entry.page:Hide() end
    end

    Refresh()
    if window.deckCenteredUpdateInput then window.deckCenteredUpdateInput() end
end

local function StepTab(window, direction)
    if direction == -1 or direction == 1 then
        SelectTab(window, (window.deckCenteredSelectedTab or 1) + direction)
    end
end

local function FitTabs()
    local tabs = window.deckCenteredTabs
    local height = window.deckCenteredHeight
    local gap, fullHeight = 4, 54
    local top = math.min(52, height / 4)
    local available = height - top - gap * #tabs
    for i, entry in ipairs(tabs) do
        local tabHeight = math.max(1, math.min(fullHeight, available / #tabs))
        -- Native tab artwork uses atlas dimensions. Fit the art and hit target together.
        local scale = tabHeight / fullHeight
        local tab = entry.button
        tab:ClearAllPoints()
        tab:SetSize(44, tabHeight / scale)
        tab:SetScale(scale)
        if i == 1 then
            tab:SetPoint("TOPLEFT", window, "TOPRIGHT", 0, -top / scale)
        else
            tab:SetPoint("TOPLEFT", tabs[i - 1].button, "BOTTOMLEFT", 0, -gap / scale)
        end
    end
end

local function AddRows(entry)
    local page = entry.page
    local function Scroll(_, delta) Move(delta > 0 and -1 or 1) end
    for i = 1, MAX_VISIBLE_ROWS do
        local button = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
        button:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -ROWS_TOP - (i - 1) * (ROW_HEIGHT + ROW_SPACING))
        button:SetScript("OnClick", function(self)
            if not self.index then return end
            entry.cursor = self.index
            Activate()
        end)
        button:SetScript("OnEnter", function(self)
            if not window.deckCenteredFocused and self.index then
                window.deckCenteredFooter:SetText(L.source .. entry.rows[self.index].source)
            end
        end)
        button:EnableMouseWheel(true)
        button:SetScript("OnMouseWheel", Scroll)
        entry.buttons[i] = button
    end
    page:EnableMouseWheel(true)
    page:SetScript("OnMouseWheel", Scroll)
    FitRows(entry)
end

local function AddCategory(key)
    local tabs = window.deckCenteredTabs
    local index = #tabs + 1
    local page = CreateFrame("Frame", nil, content)
    page:Hide()
    local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT")
    local name = L[key] --[[@as string]]
    title:SetText(name)
    local tab = CreateFrame("Frame", nil, content, "LargeSideTabButtonTemplate")
    -- LargeSideTabButtonTemplate declares Icon.
    ---@diagnostic disable-next-line: undefined-field
    tab.Icon:SetTexture(ICONS[key])
    tab:EnableMouse(true)
    tab:SetScript("OnMouseDown", function() SelectTab(window, index) end)
    tab:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(name)
        GameTooltip:Show()
    end)
    tab:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- Render above this window's border, without raising the window among
    -- other panels. The installed stock close button uses window level +10.
    tab:SetFrameLevel(window:GetFrameLevel() + 5)
    local entry = { key = key, page = page, button = tab, rows = ns.categories[key], buttons = {}, cursor = 1 }
    tabs[index] = entry
    AddRows(entry)
end

local function SyncCategories()
    for _, key in ipairs({ "display", "extensions" }) do
        local found = false
        for _, entry in ipairs(window.deckCenteredTabs) do
            if entry.key == key then found = true end
        end
        if not found and #ns.categories[key] > 0 then AddCategory(key) end
    end
    FitTabs()
    SelectTab(window, window.deckCenteredSelectedTab)
end

local function CreateWindow()
    window = _G[WINDOW_NAME] or CreateFrame("Frame", WINDOW_NAME, nil, "PortraitFrameTemplate")
    window:SetParent(UIParent)
    window:Hide()
    window:SetSize(520, 320)
    window:SetClampedToScreen(true)
    window:SetClampRectInsets(0, -TAB_OUTSET, 0, 0)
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

    -- Everything added here hangs off one frame, so a retry after a failed
    -- attempt only has to hide what that attempt left behind.
    if content then content:Hide() end
    content = CreateFrame("Frame", nil, window)
    content:SetAllPoints()
    content:SetFrameLevel(window:GetFrameLevel())

    window.deckCenteredPlacementSize = { width = 520, height = 320, right = TAB_OUTSET }
    window.deckCenteredVisibleRows = MAX_VISIBLE_ROWS
    window.deckCenteredHeight = 320
    window.deckCenteredPageTop = PAGE_TOP
    window.deckCenteredRowWidth = 520 - PAGE_LEFT - PAGE_RIGHT
    window.deckCenteredTabs = {}
    window.deckCenteredSelectedTab = 1
    AddCategory("general")

    local footer = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    footer:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 18, 14)
    window.deckCenteredFooter = footer

    window.deckCenteredStepTab = function(direction)
        StepTab(window, direction)
    end
    ns.AttachSettingsInput(window, Refresh, Move, Activate)

    if type(UISpecialFrames) == "table" then
        UISpecialFrames[#UISpecialFrames + 1] = WINDOW_NAME
    end

    return window
end

local windowReady

ns.AddSurface("window", function() return window and window:IsShown() end)

function ns.SettingsChanged()
    if windowReady and window:IsShown() then SyncCategories() end
end

local function ReportOpenFailure(err)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(L.openFailed .. tostring(err))
    end
end

local function OpenWindow()
    ns.ClaimInput("window")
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
    local ok, err = pcall(function()
        if not window:IsShown() then
            window:SetUserPlaced(false)
            local width, height = ns.ScreenPlacement.apply(window, { anchor = "CENTER", x = 0, y = 0 },
                window.deckCenteredPlacementSize)
            if width then
                window.deckCenteredHeight = height
                window.deckCenteredRowWidth = math.max(1, width - PAGE_LEFT - PAGE_RIGHT)
                window.deckCenteredPageTop = math.max(28, math.min(PAGE_TOP,
                    height - PAGE_BOTTOM - ROWS_TOP - ROW_HEIGHT))
                local room = height - window.deckCenteredPageTop - PAGE_BOTTOM - ROWS_TOP
                window.deckCenteredVisibleRows = math.max(0, math.min(MAX_VISIBLE_ROWS,
                    math.floor((room + ROW_SPACING) / (ROW_HEIGHT + ROW_SPACING))))
                for _, entry in ipairs(window.deckCenteredTabs) do FitRows(entry) end
            end
        end
        SyncCategories()
        window:Show()
    end)
    if not ok then
        ReportOpenFailure(err)
        return false
    end
    return true
end

SLASH_DECKCENTERED1 = "/dc"
SlashCmdList.DECKCENTERED = function(message)
    if message and message:match("%S") then
        DEFAULT_CHAT_FRAME:AddMessage("DeckCentered: /dc")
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
    button:SetText(L.openWindow)
    button:SetScript("OnClick", function()
        if not OpenWindow() then
            return
        end
        if SettingsPanel and SettingsPanel:IsShown() then
            SettingsPanel:Hide()
        end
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
    for _, feature in ipairs(ns.features) do
        if type(DeckCenteredDB[feature.key]) ~= "boolean" then DeckCenteredDB[feature.key] = feature.default end
        feature.start(OpenWindow)
    end
    RegisterSettingsLauncher()
end)
