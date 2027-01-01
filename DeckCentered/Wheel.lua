local _, ns = ...

local AIM_SQ, CENTER_SQ = 0.25, 0.04
local SLOTS_PER_PAGE = 8
local bindingName = "DECKCENTERED_CUSTOM_WHEEL"
local ring, binder, session
local keys = {}
local stickObserver = DeckCenteredWheelStickObserver
local cameraCapture = DeckCenteredWheelCameraCapture
local movementPending, cameraPending
local captureOwner, captureScripted

local function Text(value)
    return type(value) == "string" and value:find("%S")
end

local function Icon(value)
    return Text(value) or (type(value) == "number" and value > 0
        and value < math.huge and value % 1 == 0)
end
ns.WheelText = Text
ns.WheelIcon = Icon

-- Each entry has exactly one action; a unit may also name the spell to cast.
local ACTIONS = { "activate", "spell", "item", "macro", "unit" }
local UNITS = { player = true, party1 = true, party2 = true, party3 = true, party4 = true }
---@type table<string, fun(value: any): any>
local VALID = {
    activate = function(value) return type(value) == "function" end,
    spell = Icon, item = Icon, macro = Text,
    unit = function(value) return UNITS[value] end,
}

local function Entry(entry, kinds)
    if type(entry) ~= "table" or not Icon(entry.icon) then return end
    if entry.disabled ~= nil and type(entry.disabled) ~= "boolean" then return end
    local copy, count = { title = entry.title, icon = entry.icon, disabled = entry.disabled }, 0
    for _, kind in ipairs(ACTIONS) do
        local value = entry[kind]
        if value ~= nil then
            if not kinds[kind] or not VALID[kind](value) then return end
            copy[kind] = value
            count = count + 1
        end
    end
    if count ~= 1 and not (count == 2 and copy.unit and copy.spell) then return end
    -- Only a unit entry may leave its title to the renderer.
    if entry.title == nil and copy.unit or Text(entry.title) then return copy end
end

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

-- A group's entries by position, checked and copied; "fixed" allows holes.
local function Entries(group, kinds, internal)
    local fixed = internal and group.fixed
    if type(group.entries) ~= "table" or not (fixed or ListLength(group.entries)) then return end
    local entries = {}
    for index, entry in pairs(group.entries) do
        if fixed and not (type(index) == "number" and index >= 1 and index <= SLOTS_PER_PAGE
            and index % 1 == 0) then return nil, "Invalid group" end
        local copy = Entry(entry, kinds)
        if not copy then return nil, "Invalid wheel entry" end
        -- The bag item whose count and cooldown the ring shows, or the
        -- inventory slot whose item it follows.
        if internal then copy.itemID, copy.worn = entry.itemID, entry.worn end
        entries[index] = copy
    end
    return entries
end

-- Validates a version 1 wheel and snapshots it into pages. kinds names the
-- entry actions the caller accepts. internal is the core's own wheel: a group
-- may be one page of fixed slots, have an empty text of its own and name its
-- content with a key or be the one to open on, and an entry may carry a bag
-- item's ID or a worn slot.
function ns.BuildWheelPages(spec, kinds, internal)
    if type(spec) ~= "table" or spec.version ~= 1 then return nil, "Unsupported version" end
    if not Text(spec.title) or (spec.emptyText ~= nil and not Text(spec.emptyText)) then
        return nil, "Invalid wheel text"
    end
    local count = ListLength(spec.groups)
    if not count or count == 0 then return nil, "Expected named groups" end
    local pages, start = {}, nil
    for _, group in ipairs(spec.groups) do
        if type(group) ~= "table" or not Text(group.title) then return nil, "Invalid group" end
        local entries, reason = Entries(group, kinds, internal)
        if not entries then return nil, reason or "Invalid group" end
        local fixed = internal and group.fixed
        local length = fixed and SLOTS_PER_PAGE or #entries
        local empty = internal and group.emptyText or spec.emptyText or ns.labels.wheelEmpty
        -- ImprovedForever_Wheel Ring.lua: each group starts a page of its own.
        local total = math.max(1, math.ceil(length / SLOTS_PER_PAGE))
        if internal and group.start then start = #pages + 1 end
        for number = 1, total do
            local first = (number - 1) * SLOTS_PER_PAGE
            local page = { title = group.title, number = number, of = total, entries = {},
                emptyText = empty, key = internal and group.key or nil }
            for slot = 1, SLOTS_PER_PAGE do page.entries[slot] = entries[first + slot] end
            pages[#pages + 1] = page
        end
    end
    return { title = spec.title, pages = pages, start = start }
end

function ns.WheelIsOpen()
    return session ~= nil
end

local function ResetStickCapture()
    movementPending, cameraPending = false, false
    cameraCapture:Hide()
end

local function ObserveStick(_, stick, x, y)
    if not captureOwner then return true end
    if not captureOwner.readable() then
        captureOwner.cancel()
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
    if not captureOwner or not armed then return true end
    if stick ~= "Camera" or not captureOwner.readable() then
        captureOwner.cancel()
        return true
    end
    return false
end

-- Whether WheelInput.xml's frames can capture selectively.
function ns.StickCaptureAvailable()
    if not stickObserver or not cameraCapture then return false end
    if not captureScripted then
        captureScripted = true
        stickObserver:SetScript("OnGamePadStick", ObserveStick)
        stickObserver:SetScript("OnHide", function()
            if captureOwner then captureOwner.cancel() end
        end)
        stickObserver:SetScript("OnUpdate", function(_, delta)
            ResetStickCapture()
            if captureOwner and captureOwner.update then captureOwner.update(delta) end
        end)
        cameraCapture:SetScript("OnGamePadStick", CaptureCamera)
    end
    return stickObserver:IsGamePadStickEnabled() and stickObserver:GetPropagateKeyboardInput()
        and cameraCapture:IsGamePadStickEnabled() and not cameraCapture:GetPropagateKeyboardInput()
end

-- Keeps the camera still for the one open wheel, ordinary or combat-safe.
-- owner: readable() and cancel(), optionally update(elapsed) each frame.
function ns.StartStickCapture(owner)
    if not ns.StickCaptureAvailable() then return end
    captureOwner = owner
    stickObserver:Show()
end

function ns.StopStickCapture(owner)
    if captureOwner ~= owner then return end
    captureOwner = nil
    ResetStickCapture()
    stickObserver:Hide()
end

local ordinary

function ns.CancelWheel()
    if not session then return end
    session = nil
    ns.StopStickCapture(ordinary)
    ring.frame:Hide()
    binder.Release()
end

ns.AddSurface("wheel", ns.CancelWheel)

local function ReadStick(state, index)
    return state and state.sticks and state.sticks[index]
end

local function CanReadController()
    return not ns.WheelBlocked() and C_GamePad.IsEnabled()
end

local function CurrentStick()
    local current = session
    if not current then return end
    if not CanReadController() then return end
    -- Mouse activity can change the active input without disconnecting this pad.
    return ReadStick(C_GamePad.GetDeviceMappedState(current.device), current.stick)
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

-- A shoulder prompt as GamepadRadial draws it: the input's atlas and its size,
-- else the fallback text. InputIconTextureMixin:ApplyTextureLayout: an atlas on
-- the padded 76x75 canvas reaches 5 past each side of the 26 prompt.
function ns.WheelGlyph(key, fallback)
    local utility = InputIconTextureSetUtility
    local atlas = utility and utility.GetNormalActiveInputIconButtonTexture(key)
    if type(atlas) == "string" and atlas ~= "" then
        local info = C_Texture.GetAtlasInfo(atlas)
        local padded = info and info.width == 76 and info.height == 75
        return { atlas = atlas, size = padded and 36 or 26 }
    end
    return fallback
end

local function Render()
    local current = session
    if not current then return end
    ring.render(current.data, current.page,
        binder.IsBound(1) and ns.WheelGlyph(keys[1], "LB"),
        binder.IsBound(2) and ns.WheelGlyph(keys[2], "RB"))
end

local function Press(step)
    if not session then return end
    local stick = CurrentStick()
    if step == 0 or not stick then return ns.CancelWheel() end
    local total = #session.data.pages
    session.page = (session.page - 1 + step) % total + 1
    session.pick, session.mark = nil, nil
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
    local page = current.data.pages[current.page]
    local entries = page.entries
    if changed then
        Render()
        ring.highlight(entries, current.mark, page.emptyText)
    end
    if lengthSq <= CENTER_SQ then
        local entry = current.pick and entries[current.pick]
        current.ready = true
        if not entry then
            -- A disabled slot's mark goes with the aim.
            if current.mark then
                current.mark = nil
                ring.highlight(entries, nil, page.emptyText)
            end
            return
        end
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
        if not ns.WheelBlocked() then xpcall(entry.activate, geterrorhandler()) end
        return
    end

    current.centerPending = nil
    if current.ready and lengthSq >= AIM_SQ then
        local index = ring.pick(stick.x, stick.y)
        -- A disabled slot is marked, but not picked.
        local mark = entries[index] and index or nil
        current.pick = mark and not entries[mark].disabled and mark or nil
        if mark ~= current.mark then
            current.mark = mark
            ring.highlight(entries, mark, page.emptyText)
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
    -- Hooked: the ring's own handler plays its sound.
    ring.frame:HookScript("OnHide", ns.CancelWheel)
    local elapsed = 0
    ordinary = { readable = CanReadController, cancel = ns.CancelWheel, update = function(delta)
        elapsed = elapsed + delta
        if elapsed < 0.016 then return end
        elapsed = 0
        Update()
    end }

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
        if session and ns.WheelBlocked() then ns.CancelWheel() end
    end, ring)
end

function DeckCentered:OpenWheel(spec)
    local data, reason = ns.BuildWheelPages(spec, { activate = true })
    if not data then return false, reason end
    if ns.WheelBlocked() then return false, "Wheel unavailable while another UI has input or in combat" end
    if not C_GamePad.IsEnabled() or #C_GamePad.GetAllDeviceIDs() == 0 then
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
        return false, "No right stick available"
    end

    if not stickObserver or not cameraCapture then return false, "Wheel stick frames unavailable" end
    if not ring then CreateControls() end
    if not ns.StickCaptureAvailable() then return false, "Wheel stick controls unavailable" end
    ns.CancelWheel()
    ns.ClaimInput("wheel")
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
    ns.StartStickCapture(ordinary)
    return true
end
