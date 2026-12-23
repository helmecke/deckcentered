local _, ns = ...

local AIM_SQ, CENTER_SQ = 0.25, 0.04
local SLOTS_PER_PAGE = 8
local bindingName = "DECKCENTERED_CUSTOM_WHEEL"
local ring, binder, session
local keys = {}
local stickObserver = DeckCenteredWheelStickObserver
local cameraCapture = DeckCenteredWheelCameraCapture
local movementPending, cameraPending

local function Text(value)
    return type(value) == "string" and value:find("%S")
end

local function Icon(value)
    return Text(value) or (type(value) == "number" and value > 0
        and value < math.huge and value % 1 == 0)
end
ns.WheelText = Text
ns.WheelIcon = Icon

local function ListLength(list)
    if type(list) ~= "table" then return end
    local length = #list
    local count = 0
    for key in pairs(list) do
        if type(key) ~= "number" or key < 1 or key > length or key % 1 ~= 0 then return end
        count = count + 1
    end
    if count == length then return count end
end

local function BuildPages(spec)
    if type(spec) ~= "table" or spec.version ~= 1 then return nil, "Unsupported version" end
    if not Text(spec.title) or (spec.emptyText ~= nil and not Text(spec.emptyText)) then
        return nil, "Invalid wheel text"
    end
    local count = ListLength(spec.groups)
    if not count or count == 0 then return nil, "Expected named groups" end
    local pages = {}
    for _, group in ipairs(spec.groups) do
        local length = type(group) == "table" and ListLength(group.entries)
        if not length or not Text(group.title) then return nil, "Invalid group" end
        local entries = {}
        for _, entry in ipairs(group.entries) do
            if type(entry) ~= "table" or not Text(entry.title) or not Icon(entry.icon)
                or type(entry.activate) ~= "function" then return nil, "Invalid wheel entry" end
            entries[#entries + 1] = { title = entry.title, icon = entry.icon, activate = entry.activate }
        end
        -- ImprovedForever_Wheel Ring.lua: each group starts a page of its own.
        local total = math.max(1, math.ceil(length / SLOTS_PER_PAGE))
        for number = 1, total do
            local first = (number - 1) * SLOTS_PER_PAGE + 1
            pages[#pages + 1] = {
                title = group.title, number = number, of = total,
                entries = { unpack(entries, first, math.min(length, first + SLOTS_PER_PAGE - 1)) },
            }
        end
    end
    return { title = spec.title, pages = pages, emptyText = spec.emptyText or ns.labels.wheelEmpty }
end

local function Blocked()
    return not UIParent:IsVisible() or ns.NativeInputBlocked() or (GamepadRadial and GamepadRadial:IsShown())
        or ns.SettingsWindowVisible()
end

function ns.WheelIsOpen()
    return session ~= nil
end

local function ResetStickCapture()
    movementPending, cameraPending = false, false
    cameraCapture:Hide()
end

function ns.CancelWheel()
    if not session then return end
    session = nil
    ResetStickCapture()
    stickObserver:Hide()
    ring.frame:Hide()
    binder.Release()
end

local function ReadStick(state, index)
    return state and state.sticks and state.sticks[index]
end

local function CanReadController()
    return not Blocked() and C_GamePad.IsEnabled()
end

local function CurrentStick()
    local current = session
    if not current then return end
    if not CanReadController() then return end
    -- Mouse activity can change the active input without disconnecting this pad.
    return ReadStick(C_GamePad.GetDeviceMappedState(current.device), current.stick)
end

local function ObserveStick(_, stick, x, y)
    if not session then return true end
    if not CanReadController() then
        ns.CancelWheel()
        return true
    end
    if stick == "Left" then
        movementPending = true
    elseif stick == "Movement" then
        movementPending = false
    elseif stick == "Right" then
        cameraPending = x ~= 0 or y ~= 0
    elseif stick == "Camera" then
        cameraPending = false
    end
    -- Let the native Movement event through before arming for Camera.
    -- A missing event cannot arm capture on the next frame.
    if cameraPending and not movementPending then cameraCapture:Show() end
    return true
end

local function CaptureCamera(_, stick)
    local armed = cameraPending and not movementPending
    cameraPending = false
    cameraCapture:Hide()
    if not session or not armed then return true end
    if stick ~= "Camera" or not CanReadController() then
        ns.CancelWheel()
        return true
    end
    return false
end

local function IsCentered(stick)
    return stick.x * stick.x + stick.y * stick.y <= CENTER_SQ
end

local function OpeningDeviceConnected()
    local current = session
    if not current then return false end
    for _, device in ipairs(C_GamePad.GetAllDeviceIDs()) do
        if device == current.device then return true end
    end
    return false
end

local function Glyph(key, fallback)
    local utility = InputIconTextureSetUtility
    local atlas = utility and utility.GetNormalActiveInputIconButtonTexture(key)
    if type(atlas) == "string" and atlas ~= "" then
        return "|A:" .. atlas .. ":22:22|a"
    end
    return fallback
end

local function Render()
    local current = session
    if not current then return end
    local labels = ns.labels
    local closing = ""
    if binder.IsBound(3) then
        closing = Glyph(keys[3], "B") .. labels.close
    elseif current.firstKey or current.secondKey then
        closing = labels.wheelLauncherClose
    end
    ring.render(current.data, current.page,
        binder.IsBound(1) and Glyph(keys[1], "LB"),
        binder.IsBound(2) and Glyph(keys[2], "RB"),
        closing)
end

local function Press(step)
    if not session then return end
    local stick = CurrentStick()
    if step == 0 or not stick then return ns.CancelWheel() end
    local total = #session.data.pages
    session.page = (session.page - 1 + step) % total + 1
    session.pick = nil
    session.centerPending = nil
    session.ready = IsCentered(stick)
    Render()
end

local function Update()
    local current = session
    if not current then return end
    local stick = CurrentStick()
    if not stick then return ns.CancelWheel() end
    local firstKey, secondKey = GetBindingKey(bindingName)
    if firstKey ~= current.firstKey or secondKey ~= current.secondKey then
        return ns.CancelWheel()
    end
    -- If gameplay got a press, let it get the release first.
    local available, changed = binder.Bind(current.wanted, true)
    if not available then return ns.CancelWheel() end
    local lengthSq = stick.x * stick.x + stick.y * stick.y
    local entries = current.data.pages[current.page].entries
    if changed then
        Render()
        ring.highlight(entries, current.pick, current.data.emptyText)
    end
    if lengthSq <= CENTER_SQ then
        local entry = current.pick and entries[current.pick]
        current.ready = true
        if not entry then return end
        -- A disconnect can look like neutral before the event or device list changes.
        -- Let the next stick poll confirm while the session is still cancelable.
        if not current.centerPending then
            current.centerPending = true
            return
        end
        if not OpeningDeviceConnected()
            or C_GamePad.StickIndexToConfigName(current.stick - 1) ~= "Camera" then
            return ns.CancelWheel()
        end
        ns.CancelWheel()
        if not Blocked() then xpcall(entry.activate, geterrorhandler()) end
        return
    end

    current.centerPending = nil
    if current.ready and lengthSq >= AIM_SQ then
        local index = ring.pick(stick.x, stick.y)
        local pick = entries[index] and index or nil
        if pick ~= current.pick then
            current.pick = pick
            ring.highlight(entries, pick, current.data.emptyText)
        end
    end
end

local function CreateControls()
    ring = ns.CreateWheelRing()
    local controls = {}
    for index, control in ipairs({
        { key = GAMEPAD_SHOULDER_LEFT, step = -1 },
        { key = GAMEPAD_SHOULDER_RIGHT, step = 1 },
        { key = GAMEPAD_FACE_RIGHT, step = 0 },
    }) do
        keys[index] = control.key
        controls[index] = { key = control.key, click = function() Press(control.step) end }
    end
    binder = ns.NewBindingOwner("DeckCenteredWheelControl", controls)
    ring.frame:SetScript("OnHide", ns.CancelWheel)
    stickObserver:SetScript("OnGamePadStick", ObserveStick)
    stickObserver:SetScript("OnHide", ns.CancelWheel)
    cameraCapture:SetScript("OnGamePadStick", CaptureCamera)
    local elapsed = 0
    stickObserver:SetScript("OnUpdate", function(_, delta)
        ResetStickCapture()
        elapsed = elapsed + delta
        if elapsed < 0.016 then return end
        elapsed = 0
        Update()
    end)

    local events = CreateFrame("Frame")
    for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT",
        "GAME_PAD_DISCONNECTED", "GAME_PAD_CONFIGS_CHANGED", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED" }) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function(_, event)
        if not session then return end
        if event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED" then
            ring.fit()
        else
            ns.CancelWheel()
        end
    end)

    EventRegistry:RegisterCallback("Gamepad.ShowMainMenu", ns.CancelWheel, ring)
    EventRegistry:RegisterCallback("MenuProxy.OnShow", ns.CancelWheel, ring)
    EventRegistry:RegisterCallback("Gamepad.RefreshFrameFocus", function()
        if session and Blocked() then ns.CancelWheel() end
    end, ring)
end

function DeckCentered:OpenWheel(spec)
    local data, reason = BuildPages(spec)
    if not data then return false, reason end
    if Blocked() then return false, "Wheel unavailable while another UI has input or in combat" end
    if not C_GamePad.IsEnabled() or #C_GamePad.GetAllDeviceIDs() == 0 then
        ns.missingController = true
        return false, "No controller available"
    end
    local device = C_GamePad.GetActiveDeviceID()
    local state = C_GamePad.GetDeviceMappedState(device)
    local index
    if state then
        for i = 1, state.stickCount do
            if C_GamePad.StickIndexToConfigName(i - 1) == "Camera" then
                index = i
                break
            end
        end
    end
    local stick = index and ReadStick(state, index)
    if not stick then
        ns.missingController = true
        return false, "No right stick available"
    end

    if not stickObserver or not cameraCapture then return false, "Wheel stick frames unavailable" end
    if not ring then CreateControls() end
    if not stickObserver:IsGamePadStickEnabled() or not stickObserver:GetPropagateKeyboardInput()
        or not cameraCapture:IsGamePadStickEnabled() or cameraCapture:GetPropagateKeyboardInput() then
        return false, "Wheel stick controls unavailable"
    end
    ns.CancelWheel()
    if ns.CancelMenuGesture then ns.CancelMenuGesture() end
    local firstKey, secondKey = GetBindingKey(bindingName)
    -- The launcher's own keys keep their binding.
    local wanted = {}
    for i, key in ipairs(keys) do
        wanted[i] = (i == 3 or #data.pages > 1) and key ~= firstKey and key ~= secondKey
    end
    session = {
        data = data, device = device, stick = index, ready = IsCentered(stick),
        page = 1, wanted = wanted, firstKey = firstKey, secondKey = secondKey,
    }
    if not binder.Bind(wanted, true) then
        ns.CancelWheel()
        return false, "Wheel controls unavailable"
    end
    ring.fit()
    Render()
    ring.frame:Show()
    stickObserver:Show()
    return true
end
