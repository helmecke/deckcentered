local _, ns = ...
local WINDOW_NAME = "DeckCenteredWindow"
local L = ns.labels
local MAX_VISIBLE_ROWS = 5
local ROW_HEIGHT, ROW_SPACING = 32, 4
local PAGE_LEFT, PAGE_RIGHT, PAGE_TOP, PAGE_BOTTOM = 24, 24, 62, 42
local ROWS_TOP = 30
local WINDOW_WIDTH, WINDOW_HEIGHT = 520, 320
-- The right tab starts flush with the rim. Reserve its width plus 10px
-- for stock texture/selected-art overhang in the screen clamp.
local TAB_OUTSET = 54
local ICONS = {
    general = "Interface\\Icons\\INV_Misc_Gear_01",
    display = "Interface\\Icons\\INV_Misc_PocketWatch_01",
    extensions = "Interface\\Icons\\INV_Misc_Gear_02",
}

local window, ready, content, footer, input
local tabs, selected
local height, pageTop, rowWidth, visibleRows

local function FitRows(entry)
    entry.page:ClearAllPoints()
    entry.page:SetPoint("TOPLEFT", window, "TOPLEFT", PAGE_LEFT, -pageTop)
    entry.page:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -PAGE_RIGHT, PAGE_BOTTOM)
    for _, button in ipairs(entry.buttons) do
        button:SetSize(rowWidth, ROW_HEIGHT)
        if button.Text then button.Text:SetWidth(math.max(1, rowWidth - 18)) end
    end
end

local function Refresh()
    local entry = tabs[selected]
    local focused = input and input.Focused()
    local first = math.max(1, entry.cursor - visibleRows + 1)
    for i, button in ipairs(entry.buttons) do
        local index = first + i - 1
        local row = i <= visibleRows and entry.rows[index]
        button.index = row and index or nil
        if row then
            local state = entry.failed == row and L.error or ns.ReadSetting(row)
            local current = focused and index == entry.cursor
            if current then button:LockHighlight() else button:UnlockHighlight() end
            button:SetText((current and "> " or "") .. row.label .. (state and ": " .. state or ""))
            button:Show()
        else
            button:Hide()
        end
    end
    footer:SetText(visibleRows > 0 and (L.source .. entry.rows[entry.cursor].source
        .. "  (" .. entry.cursor .. "/" .. #entry.rows .. ")") or "")
end

local function Move(direction)
    local entry = tabs[selected]
    entry.cursor = math.max(1, math.min(#entry.rows, entry.cursor + direction))
    Refresh()
end

local function Activate()
    if visibleRows == 0 then return end
    local entry = tabs[selected]
    local row = entry.rows[entry.cursor]
    entry.failed = nil
    if not ns.ActivateSetting(row) then entry.failed = row end
    Refresh()
end

local function SelectTab(index)
    selected = (index - 1) % #tabs + 1
    for i, entry in ipairs(tabs) do
        -- LargeSideTabButtonTemplate declares SelectedTexture.
        if entry.button.SelectedTexture then entry.button.SelectedTexture:SetShown(i == selected) end
        if i == selected then entry.page:Show() else entry.page:Hide() end
    end
    Refresh()
    if input then input.Update() end
end

local function FitTabs()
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
            if not (input and input.Focused()) and self.index then
                footer:SetText(L.source .. entry.rows[self.index].source)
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
    tab:SetScript("OnMouseDown", function() SelectTab(index) end)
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
        for _, entry in ipairs(tabs) do
            if entry.key == key then found = true end
        end
        if not found and #ns.categories[key] > 0 then AddCategory(key) end
    end
    FitTabs()
    SelectTab(selected)
end

local function Create()
    window = _G[WINDOW_NAME] or CreateFrame("Frame", WINDOW_NAME, nil, "PortraitFrameTemplate")
    window:SetParent(UIParent)
    window:Hide()
    window:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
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

    height, pageTop, visibleRows = WINDOW_HEIGHT, PAGE_TOP, MAX_VISIBLE_ROWS
    rowWidth = WINDOW_WIDTH - PAGE_LEFT - PAGE_RIGHT
    tabs, selected, input = {}, 1, nil
    AddCategory("general")

    footer = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    footer:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 18, 14)

    input = ns.AttachSettingsInput(window, {
        rows = function() return #tabs[selected].rows end,
        tabs = function() return #tabs end,
        refresh = Refresh,
        move = Move,
        activate = Activate,
        step = function(direction) SelectTab(selected + direction) end,
    })

    if type(UISpecialFrames) == "table" then
        UISpecialFrames[#UISpecialFrames + 1] = WINDOW_NAME
    end
end

-- Center and fit a closed window to the current screen.
local function Fit()
    window:SetUserPlaced(false)
    local width, fitted = ns.ScreenPlacement.apply(window, { anchor = "CENTER", x = 0, y = 0 },
        { width = WINDOW_WIDTH, height = WINDOW_HEIGHT, right = TAB_OUTSET })
    if not width then return end
    height = fitted
    rowWidth = math.max(1, width - PAGE_LEFT - PAGE_RIGHT)
    pageTop = math.max(28, math.min(PAGE_TOP, height - PAGE_BOTTOM - ROWS_TOP - ROW_HEIGHT))
    local room = height - pageTop - PAGE_BOTTOM - ROWS_TOP
    visibleRows = math.max(0, math.min(MAX_VISIBLE_ROWS,
        math.floor((room + ROW_SPACING) / (ROW_HEIGHT + ROW_SPACING))))
    for _, entry in ipairs(tabs) do FitRows(entry) end
end

ns.AddSurface("window", function() return window and window:IsShown() end)

function ns.SettingsChanged()
    if ready and window:IsShown() then SyncCategories() end
end

local function ReportOpenFailure(err)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(L.openFailed .. tostring(err))
    end
end

-- Returns whether the window is open; a failure is reported and can be retried.
function ns.OpenSettings()
    ns.ClaimInput("window")
    if not ready then
        local ok, err = pcall(Create)
        if not ok then
            if window then pcall(window.Hide, window) end
            ReportOpenFailure(err)
            return false
        end
        ready = true
    end
    local ok, err = pcall(function()
        if not window:IsShown() then Fit() end
        SyncCategories()
        window:Show()
    end)
    if not ok then
        ReportOpenFailure(err)
        return false
    end
    return true
end
