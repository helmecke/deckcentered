-- A list of rows that looks like the game's drawer menu and is used with the
-- D-pad, A and B. It never opens a game menu or joins the game's focus
-- handling: its keys are temporary override bindings, as a wheel's are.
-- Sizes, atlases and sounds follow Blizzard_Menu, Blizzard_GamepadSharedUtility
-- and Blizzard_GamepadSmartNavigation of Forever 71619.
local _, ns = ...

-- A menu button: 20 high with a 16 icon; its text reaches 15 less far left
-- than the icon, which the game's measuring adds to the row.
local ROW, ICON, ICON_OVERHANG, MIN_ROW = 20, 16, 15, 50
-- The menu footer (InputPromptLegendMixin): prompts of a 24 icon and a label.
local HINT_HEIGHT, HINT_PADDING, HINT_GAP, HINT_ICON, HINT_SPACE = 44, 10, 15, 24, 4
-- The SmartNavigation frame, whose right edge is at the row's left.
local POINTER = 32
local ATLASES = { "gamepad-largecursor-white", "gamepad-footer-slot-bg", "gamepad-footer-slot-frameneutral" }
local ALL = { true, true, true, true }

---@type any
local list
---@type any
local binder, watcher
---@type any
local session
local keys, rows = {}, {}

-- What the list needs of the client, or the name of the first part missing.
local function Missing()
    local menu = MenuVariants
    if not (menu and menu.GetDefaultMenuMixin and menu.GetButtonSoundKit and menu.GetDropdownOpenSoundKit
        and menu.GetDropdownCloseSoundKit and PlaySound) then return "menu style" end
    if not (GameFontHighlight and GameFontNormal) then return "fonts" end
    if not (ACTION_LABEL_SELECT and FRAME_ACTION_CLOSE) then return "button labels" end
    if not GAMEPAD_SMARTNAV_CURSOR_COLOR then return "pointer color" end
    for _, atlas in ipairs(ATLASES) do
        if not (C_Texture and C_Texture.GetAtlasInfo(atlas)) then return atlas end
    end
    if not (GAMEPAD_DPAD_TOP and GAMEPAD_DPAD_BOTTOM and GAMEPAD_FACE_BOTTOM and GAMEPAD_FACE_RIGHT) then
        return "controller keys"
    end
    if not (ns.WheelGlyph(GAMEPAD_FACE_BOTTOM) and ns.WheelGlyph(GAMEPAD_FACE_RIGHT)) then
        return "button icons"
    end
end

local function Blocked()
    return ns.WheelBlocked() or not InputUtil.IsGamepadUIEnabled() or not C_GamePad.IsEnabled()
        or #C_GamePad.GetAllDeviceIDs() == 0
end

-- Calls what an addon gave, which may raise an error.
local function Call(fn, argument)
    if fn then xpcall(function() fn(argument) end, geterrorhandler()) end
end

local function Leave()
    local row = session.hover
    session.hover = nil
    if row then Call(session.rows[row.index].leave, row) end
end

local function Enter()
    session.hover = rows[session.selected - session.first + 1]
    Call(session.rows[session.selected].enter, session.hover)
end

local function Render()
    for slot = 1, session.visible do
        local row = rows[slot]
        local index = session.first + slot - 1
        local entry = session.rows[index]
        row.index = index
        row.label:SetWidth(entry.textWidth)
        row.label:SetText(entry.text)
        if entry.icon then
            if type(entry.icon) == "string" and C_Texture.GetAtlasInfo(entry.icon) then
                row.icon:SetAtlas(entry.icon)
            else
                -- An atlas drawn here before leaves its coordinates behind.
                row.icon:SetTexCoord(0, 1, 0, 1)
                row.icon:SetTexture(entry.icon)
            end
        end
        row.icon:SetShown(entry.icon ~= nil)
        row.highlight:SetShown(index == session.selected)
        if index == session.selected then
            list.pointer:ClearAllPoints()
            list.pointer:SetPoint("RIGHT", row, "LEFT", 0, 0)
        end
    end
end

-- Moves the selection; the rows scroll by one so that it stays in view.
local function Select(index)
    if not (session and session.open) or index == session.selected then return end
    Leave()
    session.selected = index
    session.first = math.max(index - session.visible + 1, math.min(session.first, index))
    Render()
    Enter()
end

-- Takes the list off the screen. The keys stay bound.
local function Shut()
    if not session.open then return end
    session.open = false
    Leave()
    list:Hide()
    PlaySound(MenuVariants.GetDropdownCloseSoundKit())
end

-- Closes at once, opens nothing and gives the keys back.
function ns.CancelList()
    if not session then return end
    Shut()
    session = nil
    watcher:Hide()
    binder.Release()
end

ns.AddSurface("list", ns.CancelList)

-- Closes by the player's choice. The watcher releases the keys once they are
-- let go, so no release falls through to the game, and only then runs "after".
local function Close(after)
    Shut()
    session.after = after
end

local function Pick(index)
    if not (session and session.open) then return end
    if Blocked() then return ns.CancelList() end
    PlaySound(MenuVariants.GetButtonSoundKit())
    Close(session.rows[index].activate)
end

local function Press(action)
    if not (session and session.open) then return end
    if Blocked() then return ns.CancelList() end
    local count = #session.rows
    if action == "up" then Select((session.selected - 2) % count + 1)
    elseif action == "down" then Select(session.selected % count + 1)
    elseif action == "activate" then Pick(session.selected)
    else Close() end
end

local function Update()
    if Blocked() then return ns.CancelList() end
    if session.open then
        -- A key held while opening is bound once it is let go.
        if not binder.Bind(ALL, true) then ns.CancelList() end
        return
    end
    for index, key in ipairs(keys) do
        if binder.IsBound(index) and IsKeyDown(key, true) then return end
    end
    local after = session.after
    ns.CancelList()
    Call(after, list)
end

local function CreateRow(slot, inset)
    ---@type any
    local row = CreateFrame("Button", nil, list)
    row:SetPoint("TOPLEFT", list, "TOPLEFT", inset.left, -inset.top - (slot - 1) * ROW)
    row.highlight = row:CreateTexture(nil, "BACKGROUND")
    row.highlight:SetAllPoints()
    row.highlight:SetBlendMode("ADD")
    row.highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.label:SetPoint("LEFT")
    row.label:SetHeight(ROW)
    row.label:SetJustifyH("LEFT")
    row.label:SetMaxLines(1)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("RIGHT")
    row.icon:SetSize(ICON, ICON)
    row:RegisterForClicks("AnyUp")
    row:SetScript("OnClick", function() Pick(row.index) end)
    row:SetScript("OnEnter", function() Select(row.index) end)
    return row
end

-- The controller pointer of SmartNavigationPointerTemplate.
local function CreatePointer(parent)
    local pointer = CreateFrame("Frame", nil, parent)
    pointer:SetFrameStrata("TOOLTIP")
    pointer:SetSize(POINTER, POINTER)
    local info = C_Texture.GetAtlasInfo(ATLASES[1])
    local cursor = pointer:CreateTexture(nil, "ARTWORK")
    cursor:SetAtlas(ATLASES[1])
    cursor:SetSize(info.width * 0.8, info.height * 0.8)
    cursor:SetPoint("LEFT")
    cursor:SetVertexColor(GAMEPAD_SMARTNAV_CURSOR_COLOR:GetRGBA())
    local bob = cursor:CreateAnimationGroup()
    for order, offset in ipairs({ 4, -4 }) do
        local move = bob:CreateAnimation("Translation")
        move:SetOrder(order)
        move:SetDuration(1)
        move:SetSmoothing("IN_OUT")
        move:SetOffset(offset, 0)
    end
    bob:SetLooping("REPEAT")
    bob:Play()
    return pointer
end

local function CreateFooter(parent)
    local footer = CreateFrame("Frame", nil, parent)
    footer:SetHeight(HINT_HEIGHT)
    footer:SetPoint("TOPLEFT", parent, "BOTTOMLEFT", 0, 0)
    footer:SetClampedToScreen(true)
    for layer, atlas in pairs({ BACKGROUND = ATLASES[2], BORDER = ATLASES[3] }) do
        local art = footer:CreateTexture(nil, layer)
        art:SetAllPoints()
        art:SetAtlas(atlas)
    end
    footer.prompts = {}
    for index, prompt in ipairs({
        { key = GAMEPAD_FACE_BOTTOM, text = ACTION_LABEL_SELECT },
        { key = GAMEPAD_FACE_RIGHT, text = FRAME_ACTION_CLOSE },
    }) do
        prompt.icon = footer:CreateTexture(nil, "ARTWORK")
        prompt.label = footer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        prompt.label:SetText(prompt.text)
        footer.prompts[index] = prompt
    end
    return footer
end

-- The hints show the buttons of the controller in use.
local function LayoutFooter()
    local footer, x = list.footer, HINT_PADDING
    for _, prompt in ipairs(footer.prompts) do
        -- WheelGlyph sizes for a 26 prompt; the footer's is 24.
        local glyph = ns.WheelGlyph(prompt.key)
        prompt.icon:SetAtlas(glyph.atlas)
        prompt.icon:SetSize(glyph.size - 2, glyph.size - 2)
        prompt.icon:ClearAllPoints()
        prompt.icon:SetPoint("CENTER", footer, "LEFT", x + HINT_ICON / 2, 0)
        prompt.label:ClearAllPoints()
        prompt.label:SetPoint("LEFT", footer, "LEFT", x + HINT_ICON + HINT_SPACE, 0)
        x = x + HINT_ICON + HINT_SPACE + math.ceil(prompt.label:GetStringWidth()) + HINT_GAP
    end
    footer:SetWidth(x - HINT_GAP + HINT_PADDING)
end

local function Create()
    local style = MenuVariants.GetDefaultMenuMixin()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:Hide()
    -- The menu style draws its background on the menu's own frame, through the
    -- menu compositor's AttachTexture.
    frame.AttachTexture = function(self) return self:CreateTexture(nil, "BACKGROUND") end
    style.Generate(frame)
    frame.inset, frame.padding = style.GetInset(frame), style.GetChildExtentPadding(frame)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:EnableMouse(true)
    frame:EnableMouseWheel(true)
    frame:SetClampedToScreen(true)
    frame:SetClampRectInsets(-POINTER, 0, 0, -HINT_HEIGHT)
    frame.measure = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    frame.measure:Hide()
    frame.pointer = CreatePointer(frame)
    frame.footer = CreateFooter(frame)
    frame:SetScript("OnMouseWheel", function(_, delta)
        if session then Select(math.max(1, math.min(#session.rows, session.selected - delta))) end
    end)
    frame:SetScript("OnHide", function()
        if session and session.open then ns.CancelList() end
    end)
    -- Set last: a failed attempt is tried again from the start.
    list = frame
end

local function CreateControls()
    local controls = {}
    for index, control in ipairs({
        { key = GAMEPAD_DPAD_TOP, action = "up" },
        { key = GAMEPAD_DPAD_BOTTOM, action = "down" },
        { key = GAMEPAD_FACE_BOTTOM, action = "activate" },
        { key = GAMEPAD_FACE_RIGHT, action = "close" },
    }) do
        keys[index] = control.key
        controls[index] = { key = control.key, click = function() Press(control.action) end }
    end
    binder = ns.NewBindingOwner("DeckCenteredListControl", controls)

    watcher = CreateFrame("Frame")
    watcher:Hide()
    local elapsed = 0
    watcher:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed < 0.016 then return end
        elapsed = 0
        if session then Update() end
    end)
    for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT",
        "GAME_PAD_DISCONNECTED", "GAME_PAD_CONFIGS_CHANGED" }) do
        watcher:RegisterEvent(event)
    end
    watcher:SetScript("OnEvent", ns.CancelList)
    EventRegistry:RegisterCallback("Gamepad.ShowMainMenu", ns.CancelList, watcher)
    EventRegistry:RegisterCallback("MenuProxy.OnShow", ns.CancelList, watcher)
    EventRegistry:RegisterCallback("Gamepad.RefreshFrameFocus", function()
        if session and Blocked() then ns.CancelList() end
    end, watcher)
    ns.HookBlockers("OnShow", ns.CancelList)
end

-- Checks and copies the rows.
local function Rows(spec)
    if type(spec) ~= "table" or not spec.anchor or type(spec.rows) ~= "table" or #spec.rows == 0 then return end
    local copy = {}
    for index, entry in ipairs(spec.rows) do
        if type(entry) ~= "table" or type(entry.text) ~= "string" or type(entry.activate) ~= "function" then
            return
        end
        copy[index] = { text = entry.text, icon = ns.WheelIcon(entry.icon) and entry.icon or nil,
            activate = entry.activate,
            enter = type(entry.enter) == "function" and entry.enter or nil,
            leave = type(entry.leave) == "function" and entry.leave or nil }
    end
    return copy
end

-- Whether the client has all that the list is drawn from: true, or false and
-- what is missing.
function DeckCentered:CanUseList()
    local missing = Missing()
    if missing then return false, "List unavailable without " .. missing end
    return true
end

-- Opens a list with its first row selected, its top right corner at the bottom
-- left of "anchor". spec: { anchor = frame, rows = { { text, icon, activate,
-- enter, leave } } }. activate(list) runs after the list has closed, enter(row)
-- and leave(row) with the selection. Returns true, or false and a reason.
function DeckCentered:OpenList(spec)
    local data = Rows(spec)
    if not data then return false, "Invalid list" end
    local usable, reason = self:CanUseList()
    if not usable then return false, reason end
    if Blocked() or ns.WheelIsOpen() or (ns.SecureWheelShown and ns.SecureWheelShown()) then
        return false, "List unavailable while another UI has input, without a controller or in combat"
    end
    if not list and not pcall(Create) then
        return false, "List unavailable without its look"
    end
    if not binder then CreateControls() end
    ns.CancelList()
    ns.ClaimInput("list")

    local width = MIN_ROW
    for _, entry in ipairs(data) do
        list.measure:SetText(entry.text)
        local text = math.ceil(list.measure:GetStringWidth())
        entry.textWidth = text + (entry.icon and ICON or 0)
        width = math.max(width, entry.textWidth + (entry.icon and ICON_OVERHANG or 0))
    end
    width = width + list.padding.width
    local inset = list.inset
    local fit = math.floor((UIParent:GetHeight() - inset.top - inset.bottom - HINT_HEIGHT) / ROW)
    local visible = math.max(1, math.min(#data, fit))

    session = { rows = data, selected = 1, first = 1, visible = visible, open = true }
    watcher:Show()
    if not binder.Bind(ALL, true) then
        session.open = false
        ns.CancelList()
        return false, "List controls unavailable"
    end
    for slot = 1, math.max(visible, #rows) do
        rows[slot] = rows[slot] or CreateRow(slot, inset)
        rows[slot]:SetSize(width, ROW)
        rows[slot]:SetShown(slot <= visible)
    end
    list:SetSize(width + inset.left + inset.right, visible * ROW + inset.top + inset.bottom)
    list:ClearAllPoints()
    list:SetPoint("TOPRIGHT", spec.anchor, "BOTTOMLEFT", 0, 0)
    LayoutFooter()
    Render()
    list:Show()
    PlaySound(MenuVariants.GetDropdownOpenSoundKit())
    Enter()
    return true
end
