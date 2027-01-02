-- DeckCentered/WindowInput.lua: the controller input of a module's window.
-- Simulation only: see tests/lib/list_mock.lua.
local World = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()

local UP, DOWN, LEFT, RIGHT = "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT"
local A, B, SELECT = "PAD1", "PAD2", "PADBACK"

local M, ns, window, input, log, changes, errors
local function Fresh(extra, setup)
    M = World({ setup = setup })
    ns, errors = M.core, M.errors
    assert(loadfile("DeckCentered/Glow.lua"))("DeckCentered", ns)
    assert(loadfile("DeckCentered/WindowInput.lua"))("DeckCentered", ns)
    window = CreateFrame("Frame", nil, UIParent)
    window:Hide()
    log, changes = {}, {}
    local press = {}
    for _, key in ipairs({ UP, DOWN, LEFT, RIGHT, A, B, SELECT }) do
        press[key] = function() log[#log + 1] = key end
    end
    press[B] = function() log[#log + 1] = B window:Hide() end
    local spec = { frame = window, press = press,
        changed = function(active) changes[#changes + 1] = active end }
    for key, value in pairs(extra or {}) do spec[key] = value end
    input = DeckCentered:NewWindowInput(spec)
    input:SetPrompts({ { key = A, text = "Select" }, { key = B, text = "Close" } })
end

local function Open()
    window:Show()
    M.Frame()
end
local function Footer()
    for _, frame in ipairs(M.frames) do
        if frame.prompts and frame.point[2] == window then return frame end
    end
end
local function Has(step)
    local footer = Footer()
    assert(M.Bound() == 7 and footer and footer:IsVisible() and changes[#changes] == true,
        step .. ": not taken")
end
local function Free(step)
    local footer = Footer()
    assert(M.Bound() == 0 and not (footer and footer:IsVisible()) and changes[#changes] ~= true,
        step .. ": not given back")
end

-- Nothing happens before the window is shown, and it takes the keys as it opens.
Fresh()
M.Frame()
assert(M.Bound() == 0 and not Footer())
Open()
Has("open")
local footer = Footer()
assert(footer.parent == UIParent and footer.point[1] == "TOPLEFT" and footer.point[3] == "BOTTOMLEFT")
assert(footer.strata == "FULLSCREEN_DIALOG" and footer.clamped, "stays on the screen")
-- My Journey's frames reach level 510 in the same strata.
assert(footer.level > 510, "above the window's own frames")
assert(footer.prompts[1].icon.atlas == "xbox-PAD1" and footer.prompts[1].label.text == "Select")
assert(footer.prompts[2].icon.atlas == "xbox-PAD2" and footer.prompts[2].label.text == "Close")

-- Prompts change with the place; a key without an icon is left out.
input:SetPrompts({ { key = B, text = "Back" } })
assert(footer.prompts[1].label.text == "Back" and footer.prompts[1].icon.atlas == "xbox-PAD2")
assert(not footer.prompts[2].icon.shown and not footer.prompts[2].label.shown)
assert(footer.width == 10 + 24 + 4 + 28 + 10)
-- The game's footer icon is 24, and art with a margin reaches 5 beyond it.
assert(footer.prompts[1].icon.width == 24 and footer.prompts[1].icon.height == 24)
local atlasInfo = C_Texture.GetAtlasInfo
C_Texture.GetAtlasInfo = function(atlas)
    if atlas:find("%-PAD") then return { width = 76, height = 75 } end
    return atlasInfo(atlas)
end
input:SetPrompts({ { key = B, text = "Back" } })
assert(footer.prompts[1].icon.width == 34 and footer.prompts[1].icon.height == 34)
C_Texture.GetAtlasInfo = atlasInfo
input:SetPrompts({ { key = B, text = "Back" } })
local icon = InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture
InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture = function(key)
    if key ~= "NOICON" then return icon(key) end
end
input:SetPrompts({ { key = "NOICON", text = "None" }, { key = A, text = "Select" } })
assert(footer.prompts[1].label.text == "Select" and not footer.prompts[2].label.shown)

-- A press reaches its handler on the way down and never the game.
for _, key in ipairs({ UP, DOWN, LEFT, RIGHT, A, SELECT }) do
    log = {}
    M.Tap(key)
    assert(#log == 1 and log[1] == key, key)
end
assert(#M.game == 0 and #M.fell == 0)

-- A press that closes the window: the keys stay bound until let go.
M.Press(B)
assert(log[#log] == B and not window.shown)
assert(not footer:IsVisible() and changes[#changes] == false, "hints go at once")
M.Frame()
M.Frame()
assert(M.Bound() == 7)
log = {}
M.Press(A)
M.Release(A)
assert(#log == 0, "a closed window acts no more")
M.Release(B)
M.Frame()
Free("closed")
assert(#M.game == 0 and #M.fell == 0)
for _, key in ipairs({ A, B }) do M.Tap(key) end
assert(#M.game == 2, "the game has its buttons back")

-- A key held while opening stays with the game until it is let go, and neither
-- its press nor its release acts in the window.
Fresh()
M.Press(A)
M.game = {}
Open()
assert(M.Bound() == 6 and changes[#changes] == true)
M.Frame()
assert(M.Bound() == 6)
M.Release(A)
assert(#log == 0)
M.Frame()
Has("after the release")
assert(#log == 0 and #M.fell == 0)
M.Tap(A)
assert(#log == 1)

-- A key that another override owns: no key is taken, and all are once it is free.
Fresh()
M.foreign[B] = "OTHER"
Open()
M.Frame()
Free("owned")
assert(#changes == 0)
M.foreign[B] = nil
M.Frame()
Has("free again")
M.foreign[UP] = "OTHER"
M.Frame()
Free("taken over")
M.foreign[UP] = nil
M.Frame()
Has("given up by the other")

-- The same for an addon whose binding ours would win over: its actions are
-- named, and no key is bound while one of them has one.
local THEIRS = "CLICK OtherAddonKey2:LeftButton"
local function Frames(count)
    for _ = 1, count do M.Frame() end
end
Fresh({ yieldTo = "^CLICK OtherAddonKey" })
M.Override(A, THEIRS)
Open()
M.Frame()
Free("another addon's")
assert(M.binds == 0)
M.Override(A, nil)
M.Frame()
Has("it let go")

-- A binding set over ours later, named or not, is left alone while it lasts.
Fresh()
Open()
M.Override(A, THEIRS)
local binds = M.binds
Frames(60)
Free("set over ours")
assert(M.binds == binds, "not set again")
assert(GetBindingAction(A, true) == THEIRS)
M.Combat(true)
M.Combat(false)
Frames(2)
Free("still after a fight")
M.Override(A, nil)
M.Frame()
Has("taken away again")
-- The game setting its own binding again, as after a binding group, is not
-- another's: the key is taken back.
M.Override(A, "GAME_" .. A)
Frames(2)
Has("the game's own again")
-- Another of the game's bindings is left alone until it goes.
M.Override(A, "CLICK InputFunctionBindingButton_PAD1:LeftButton")
Frames(3)
Free("a binding group of the game")
M.Override(A, "GAME_" .. A)
M.Frame()
Has("the group gone")
-- Showing the window again is a fresh attempt.
M.Override(A, THEIRS)
Frames(2)
Free("set over ours again")
window:Hide()
Open()
Has("shown again")

-- After: inert at once, the keys back once let go, then the call, then the keys
-- again.
Fresh()
Open()
local ran
M.Press(A)
input:After(function()
    assert(M.Bound() == 0, "given back first")
    ran = (ran or 0) + 1
end)
assert(not Footer():IsVisible())
log = {}
M.Press(UP)
M.Release(UP)
M.Frame()
assert(#log == 0 and M.Bound() == 7 and not ran)
M.Release(A)
M.Frame()
assert(ran == 1 and #M.fell == 0)
M.Frame()
Has("after After")

-- A window that is already visible is taken without being shown again.
M = World()
ns = M.core
assert(loadfile("DeckCentered/Glow.lua"))("DeckCentered", ns)
assert(loadfile("DeckCentered/WindowInput.lua"))("DeckCentered", ns)
window = CreateFrame("Frame", nil, UIParent)
local taken
DeckCentered:NewWindowInput({ frame = window, press = { [A] = function() end },
    changed = function(active) taken = active end })
M.Frame()
assert(taken and M.Bound() == 1)

-- A handler's error goes to the game's handler and frees the keys until the
-- window is shown again.
Fresh({ press = { [A] = function() error("broken press") end, [B] = function() end } })
Open()
assert(M.Bound() == 2)
M.Tap(A)
M.Frame()
assert(M.Bound() == 0 and #errors == 1 and errors[1]:find("broken press") and #M.fell == 0)
M.Frame()
assert(M.Bound() == 0)
window:Hide()
Open()
assert(M.Bound() == 2)

-- The window gives way: it gives every key back, takes none while the reason
-- lasts and takes them again afterwards.
local function ListRow() return { { text = "Row", activate = function() end } } end
local cases = {
    { "combat", function() M.Combat(true) end, function() M.Combat(false) end, true },
    { "radial", function() M.radial:Show() M.Trigger("Gamepad.ShowMainMenu") end, function() M.radial:Hide() end, true },
    { "native focus", function() M.focused = true M.Trigger("Gamepad.RefreshFrameFocus") end,
        function() M.focused = false end, true },
    { "native focus without an event", function() M.focused = true end, function() M.focused = false end },
    { "game menu", function() M.menuOpen = true M.Trigger("MenuProxy.OnShow") end,
        function() M.menuOpen = false end, true },
    { "blocking window", function() StaticPopup1:Show() end, function() StaticPopup1:Hide() end },
    { "controller interface off", function() M.gamepad = false end, function() M.gamepad = true end },
    { "controller disabled", function() M.pad = false end, function() M.pad = true end },
    { "disconnect", function() M.devices = {} M.Fire("GAME_PAD_DISCONNECTED") end,
        function() M.devices = { 1 } end, true },
    { "interface hidden", function() UIParent:Hide() end, function() UIParent:Show() end },
    { "wheel", function() ns.WheelIsOpen = function() return true end ns.ClaimInput("wheel") end,
        function() ns.WheelIsOpen = function() return false end end, true },
    { "combat-safe wheel",
        function() ns.SecureWheelShown = function() return true end ns.ClaimInput("securewheel") end,
        function() ns.SecureWheelShown = nil end, true },
}
Fresh()
Open()
for _, case in ipairs(cases) do
    local name, block, unblock, atOnce = case[1], case[2], case[3], case[4]
    M.Press(A)
    block()
    if atOnce then Free(name .. " at once") end
    M.Frame()
    Free(name)
    M.Release(A)
    M.Frame()
    Free(name .. " still")
    log = {}
    M.Tap(UP)
    assert(#log == 0, name)
    unblock()
    M.Frame()
    Has(name .. " over")
    -- Given back while A was held: its release is the other UI's.
    M.fell = {}
end

-- A press that arrives after another UI took over, before the next frame.
log = {}
M.focused = true
M.Press(A)
M.Release(A)
assert(#log == 0)
Free("late press")
M.fell = {}
M.focused = false
M.Frame()

-- The list: the window gives it the keys and takes them back after it, also
-- when the list is opened through After.
local anchor = CreateFrame("Button", nil, UIParent)
assert(DeckCentered:OpenList({ anchor = anchor, rows = ListRow() }))
M.Frame()
assert(M.List() and M.Bound() == 4 and not Footer():IsVisible())
-- The list too, with its rows and footer above it so that the mouse reaches
-- them. Its pointer, in the tooltip strata, stays low there.
local list, listRows = M.List()
assert(list.strata == "FULLSCREEN_DIALOG" and list.level > 510, "the list above the window")
assert(listRows[1].level > list.level and list.footer.level > list.level, "rows and footer above the list")
assert(list.pointer.strata == "TOOLTIP" and list.pointer.level < 10, "the pointer under a tooltip")
-- The list glows as a game menu does, and the window behind it does not.
assert(#M.Glows() == 1 and M.Glows()[1].parent.point[2] == list, "only the list glows")
M.Press(B)
M.Frame()
assert(M.Bound() == 4 and window.shown, "the list's B")
M.Release(B)
M.Frame()
M.Frame()
Has("after the list")
M.Press(A)
input:After(function() assert(DeckCentered:OpenList({ anchor = anchor, rows = ListRow() })) end)
M.Release(A)
M.Frame()
assert(M.List() and M.Bound() == 4)
M.Tap(B)
M.Frame()
Has("after the list of its own")
assert(#M.fell == 0, table.concat(M.fell, ","))

-- Blocked while waiting to hand on: the call is dropped.
local dropped = true
M.Press(A)
input:After(function() dropped = false end)
M.Combat(true)
M.Release(A)
M.Frame()
M.Combat(false)
M.Frame()
assert(dropped)
Has("after the fight")

-- Closed in combat, the window leaves the keys free; reopened after it, taken.
M.Combat(true)
window:Hide()
M.Frame()
M.Combat(false)
M.Frame()
Free("closed in combat")
Open()
Has("opened again")

-- Opening it closes a list and leaves no second holder.
window:Hide()
M.Frame()
assert(DeckCentered:OpenList({ anchor = anchor, rows = ListRow() }))
M.Frame()
Open()
assert(not M.List())
Has("over the list")
local other = CreateFrame("Frame", nil, UIParent)
other:Hide()
local second
DeckCentered:NewWindowInput({ frame = other, press = { [A] = function() end },
    changed = function(active) second = active end })
other:Show()
M.Frame()
M.Frame()
assert(second and M.Bound() == 1 and not Footer():IsVisible(), "the window opened last")
other:Hide()
M.Frame()
M.Frame()
Has("the first again")

-- A second window opened by a press: the first is inert at once and hands its
-- keys over only once they are let go, so no release reaches the game. The one
-- shown last keeps the controller, also after both lost it.
local second, secondActive, hits
local function Second(extra)
    hits, secondActive = 0, nil
    second = CreateFrame("Frame", nil, UIParent)
    second:Hide()
    local spec = { frame = second, press = { [A] = function() hits = hits + 1 end,
        [B] = function() second:Hide() end },
        changed = function(active) secondActive = active end }
    for key, value in pairs(extra or {}) do spec[key] = value end
    DeckCentered:NewWindowInput(spec)
end
local function SecondHas(step)
    assert(secondActive and M.Bound() == 2 and not Footer():IsVisible(), step)
end
Fresh({ press = { [A] = function() second:Show() end, [B] = function() end,
    [UP] = function() log[#log + 1] = UP end } })
Second()
window:Show()
M.Frame()
M.Press(A)
assert(second.shown)
Frames(3)
assert(M.Bound() == 3 and not secondActive and not Footer():IsVisible(), "waiting for the release")
M.Press(UP)
M.Release(UP)
assert(#log == 0)
M.Release(A)
Frames(2)
SecondHas("handed over")
assert(hits == 0 and #M.fell == 0 and #M.game == 0)
M.Combat(true)
M.Combat(false)
Frames(2)
SecondHas("after a fight")
M.Press(B)
Frames(3)
assert(not second.shown and M.Bound() == 2)
M.Release(B)
Frames(2)
assert(M.Bound() == 3 and changes[#changes] == true and #M.fell == 0, "back to the first")

-- A window switched off or failed does not take the controller from another.
Fresh()
Second({ enabled = function() return false end })
Open()
second:Show()
Frames(3)
Has("the second is off")
assert(not secondActive)
Fresh()
Second({ press = { [A] = function() error("broken second") end } })
Open()
second:Show()
Frames(3)
assert(secondActive and M.Bound() == 1)
M.Tap(A)
Frames(3)
Has("the second failed")

-- World entry, logout, a changed controller and the start of combat take the
-- keys at once; they come back with the next frame.
Fresh()
Open()
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "GAME_PAD_CONFIGS_CHANGED",
    "GAME_PAD_DISCONNECTED", "PLAYER_REGEN_DISABLED" }) do
    M.Fire(event)
    Free(event)
    M.Frame()
    Has(event .. " over")
end

-- Without a controller interface it waits, shows nothing and takes nothing.
Fresh()
M.gamepad = false
Open()
M.Frame()
assert(M.Bound() == 0 and not Footer() and #changes == 0)
assert(#errors == 0)

-- A held direction repeats after a delay and stops when it is let go; other
-- keys do not.
Fresh()
Open()
local function Held(seconds)
    for _ = 1, math.floor(seconds / 0.05 + 0.5) do M.Frame(0.05) end
    return #log
end
for _, key in ipairs({ UP, DOWN, LEFT, RIGHT }) do
    log = {}
    M.Press(key)
    assert(#log == 1 and Held(0.3) == 1, key .. ": before the delay")
    assert(Held(0.15) == 2, key .. ": first repeat")
    assert(Held(1) == 12, key .. ": every tenth of a second: " .. #log)
    M.Release(key)
    assert(Held(1) == 12, key .. ": let go")
end
log = {}
M.Press(A)
assert(Held(1) == 1, "A does not repeat")
M.Release(A)
-- Another press or losing the controller ends it.
log = {}
M.Press(DOWN)
M.Press(A)
assert(Held(1) == 2, "another press")
M.Release(A)
M.Release(DOWN)
log = {}
M.Press(DOWN)
M.Combat(true)
M.Combat(false)
assert(Held(1) == 1, "not after a fight")
M.Release(DOWN)
M.fell = {}

-- The right stick scrolls, and the camera stays still while the window has the
-- controller. The stick frames are those of WheelInput.xml.
local stickState, observer, camera
local function Sticks(W)
    local function Listener(name, propagates)
        local frame = W.CreateFrame("Frame", UIParent)
        frame:Hide()
        function frame:IsGamePadStickEnabled() return true end
        function frame:GetPropagateKeyboardInput() return propagates end
        _G[name] = frame
        return frame
    end
    observer = Listener("DeckCenteredWheelStickObserver", true)
    camera = Listener("DeckCenteredWheelCameraCapture", false)
end
local scrolled
Fresh({ scroll = function(y, seconds) scrolled[#scrolled + 1] = { y, seconds } end }, Sticks)
stickState = { stickCount = 2, sticks = { { x = 0, y = 0 }, { x = 0, y = 0 } } }
function C_GamePad.GetActiveDeviceID() return 1 end
function C_GamePad.GetDeviceMappedState() return stickState end
function C_GamePad.StickIndexToConfigName(index) return index == 0 and "Movement" or "Camera" end
-- One frame of the game: the stick events, then the capture's update.
local function Stick(x, y)
    scrolled = {}
    stickState.sticks[2] = { x = x, y = y }
    local taken = false
    if observer.shown then
        observer.scripts.OnGamePadStick(observer, "Right", x, y)
        if camera.shown then taken = camera.scripts.OnGamePadStick(camera, "Camera", x, y) == false end
    end
    if observer.shown and observer.scripts.OnUpdate then observer.scripts.OnUpdate(observer, 0.02) end
    return taken
end
assert(not observer.shown)
Open()
assert(observer.shown)
assert(Stick(0, -1) and #scrolled == 1 and scrolled[1][1] == -1 and scrolled[1][2] == 0.02, "scroll down")
assert(Stick(0, 0.5) and scrolled[1][1] == 0.5, "scroll up")
assert(Stick(0, 0.5) and #scrolled == 1, "while it is held")
assert(Stick(1, 0.1) and #scrolled == 0, "sideways only holds the camera")
assert(not Stick(0, 0) and #scrolled == 0, "stopped")
-- Closing and giving way end the capture.
window:Hide()
assert(not observer.shown and not Stick(0, 1) and #scrolled == 0, "closed")
Open()
assert(observer.shown)
M.Combat(true)
assert(not observer.shown and not Stick(0, 1), "combat")
M.Combat(false)
M.Frame()
assert(observer.shown)
StaticPopup1:Show()
assert(not observer.shown, "a blocking window")
StaticPopup1:Hide()
M.Frame()
M.focused = true
assert(not Stick(0, 1) and #scrolled == 0 and not observer.shown, "focus taken without an event")
M.focused = false
M.Frame()
-- A scroll handler's error ends it too.
Fresh({ scroll = function() error("broken scroll") end }, Sticks)
function C_GamePad.GetActiveDeviceID() return 1 end
function C_GamePad.GetDeviceMappedState() return stickState end
function C_GamePad.StickIndexToConfigName(index) return index == 0 and "Movement" or "Camera" end
Open()
Stick(0, 1)
M.Frame()
assert(#errors == 1 and M.Bound() == 0 and not observer.shown)

-- Switched off while open, it gives the keys back once let go and shows no
-- hints; switched on again, it takes them.
local on = true
Fresh({ enabled = function() return on end })
Open()
Has("on")
M.Press(A)
on = false
log = {}
M.Frame()
assert(M.Bound() == 7 and not Footer():IsVisible() and changes[#changes] == false)
M.Press(UP)
M.Release(UP)
assert(#log == 0)
M.Release(A)
M.Frame()
Free("switched off")
assert(#M.fell == 0)
on = true
M.Frame()
Has("switched on")
on = false
window:Hide()
M.Frame()
local closed = 0
ns.AddSurface("wheel", function() closed = closed + 1 end)
Open()
assert(closed == 0 and M.Bound() == 0, "off: an open wheel stays")
on = true
window:Hide()
Open()
assert(closed == 1, "opening closes a wheel")
Has("opened switched on")

---------------------------------------------------------------------------
-- The game's glow marks the window that has the controller.

local function Glow()
    local shown = M.Glows()
    assert(#shown <= 1, "one glow at a time")
    return shown[1]
end
local function Marked(frame, step)
    local glow = Glow()
    assert(glow and glow.parent.point[1] == "ALL" and glow.parent.point[2] == frame, step .. ": no glow")
    return glow
end
local function Unmarked(step) assert(not Glow(), step .. ": glow left") end

local function Portrait(extra, setup)
    Fresh(extra, setup)
    window.layoutType = "PortraitFrameTemplate"
end

Portrait()
M.Frame()
Unmarked("closed")
Open()
local glow = Marked(window, "open")
assert(glow.GlowTexture.atlas == "gamepad-uiframemetal-largeportrait-focus")
-- The settings as they are, though none has changed.
assert(glow.GlowTexture.color[1] == 1 and glow.GlowTexture.color[3] == 0.4, "gold")
assert(glow.alpha == 0.8, "opacity")
M.SetCVar("GamepadFocusStateColor", "3")
assert(glow.GlowTexture.color[1] == 0.3 and glow.GlowTexture.color[3] == 1, "blue while shown")
M.SetCVar("GamepadFocusStateOpacity", "0.3")
assert(glow.alpha == 0.3, "opacity while shown")
-- No mouse, and below the window's own frames and the footer.
assert(not glow.motion and not glow.click and not glow.parent.motion and not glow.parent.click)
assert(glow.level == window.level and glow:GetFrameStrata() == window:GetFrameStrata())
assert(Footer().level > glow.level)
-- A window raised meanwhile takes the glow along, never up to the footer.
window:SetFrameStrata("FULLSCREEN_DIALOG")
window:SetFrameLevel(600)
M.Frame()
assert(glow.level == 599 and glow.strata == "FULLSCREEN_DIALOG", "below the footer")

-- Another frame can take the mark, such as a dialog of the window's.
local dialog = CreateFrame("Frame", nil, UIParent)
input:Mark(dialog)
M.Frame()
assert(Marked(dialog, "dialog").GlowTexture.atlas == "gamepad-uiframediamondmetal-focus-large")
input:Mark(window)
M.Frame()
Marked(window, "back")

window:Hide()
Unmarked("closed at once")
M.Frame()
Open()
Marked(window, "reopened")

-- Gone with the keys.
for step, lose in pairs({
    combat = function() M.combat = true M.Fire("PLAYER_REGEN_DISABLED") end,
    radial = function() M.Trigger("Gamepad.ShowMainMenu") end,
    menu = function() M.Trigger("MenuProxy.OnShow") end,
    controller = function() M.gamepad = false M.Fire("GAME_PAD_DISCONNECTED") end,
    wheel = function() ns.ClaimInput("wheel") end,
}) do
    Portrait()
    Open()
    Marked(window, step)
    lose()
    Unmarked(step)
end
-- Another window of a module takes it over, with its own glow.
Portrait()
Open()
local other = CreateFrame("Frame", nil, UIParent)
other.layoutType = "PortraitFrameTemplate"
other:Hide()
DeckCentered:NewWindowInput({ frame = other, press = { [A] = function() end } })
other:Show()
M.Frame()
M.Frame()
Marked(other, "another window")
local enabled = true
Portrait({ enabled = function() return enabled end })
Open()
enabled = false
M.Frame()
Unmarked("switched off")
Portrait()
Open()
-- A handler's error releases the keys and the glow.
Portrait({ press = { [A] = function() error("broken") end } })
Open()
Marked(window, "before the error")
M.Tap(A)
M.Frame()
assert(#errors == 1)
Unmarked("error")

-- A window that names no layout counts as a dialog.
Fresh()
assert(window.layoutType == nil)
Open()
assert(Marked(window, "no layout").GlowTexture.atlas == "gamepad-uiframediamondmetal-focus-large")

-- A window framed neither as a portrait window nor as a dialog has no glow.
Portrait()
window.layoutType = "InsetFrameTemplate"
Open()
Has("another frame")
Unmarked("another frame")

-- Without the template or its atlas the window works and shows no glow.
for step, setup in pairs({
    template = function() M.noGlowTemplate = true end,
    atlas = function() M.missing["gamepad-uiframemetal-largeportrait-focus"] = true end,
}) do
    Portrait()
    setup()
    Open()
    Has("without " .. step)
    Unmarked("without " .. step)
    assert(#errors == 0, errors[1])
end

---------------------------------------------------------------------------
-- The right stick's icon on the scrollbar it would move.

-- A MinimalScrollBar as far as the session reads it.
local function Bar()
    local bar = CreateFrame("Frame", nil, window)
    bar.Track = CreateFrame("Frame", nil, bar)
    bar.Track.Thumb = CreateFrame("Frame", nil, bar.Track)
    return bar
end
local function Icon()
    local shown = M.ScrollHints()
    assert(#shown <= 1, "one icon at a time")
    return shown[1]
end
local function On(bar, step)
    local icon = Icon()
    assert(icon and icon.point[1] == "CENTER" and icon.point[2] == bar.Track.Thumb and icon.point[3] == "CENTER",
        step .. ": not on the handle")
    return icon
end
local function NoIcon(step) assert(not Icon(), step .. ": icon shown") end

local bar, otherBar, target
local function Scrolling(setup, extra)
    local spec = { scroll = function(y) scrolled[#scrolled + 1] = y end, scrollBar = function() return target end }
    for key, value in pairs(extra or {}) do spec[key] = value end
    scrolled = {}
    Fresh(spec, function(W)
        Sticks(W)
        if setup then setup(W) end
    end)
    function C_GamePad.GetActiveDeviceID() return 1 end
    function C_GamePad.GetDeviceMappedState() return stickState end
    function C_GamePad.StickIndexToConfigName(index) return index == 0 and "Movement" or "Camera" end
    bar, otherBar = Bar(), Bar()
    target = bar
end

Scrolling()
M.Frame()
NoIcon("closed")
Open()
local icon = On(bar, "open")
assert(icon.parent == UIParent and icon.width == 32 and icon.height == 32, "the game's size")
assert(not icon.click and not icon.motion, "takes no mouse")
assert(icon.strata == "FULLSCREEN_DIALOG" and icon.level == 600, "with the footer")
target = otherBar
M.Frame()
assert(On(otherBar, "another bar") == icon)
for step, change in pairs({
    ["no bar"] = { function() target = nil end, function() target = bar end },
    ["bar hidden"] = { function() bar:Hide() end, function() bar:Show() end },
    ["handle hidden"] = { function() bar.Track.Thumb:Hide() end, function() bar.Track.Thumb:Show() end },
}) do
    target = bar
    M.Frame()
    On(bar, step)
    change[1]()
    M.Frame()
    NoIcon(step)
    change[2]()
    M.Frame()
    On(bar, step .. " over")
end

-- Gone with the controller, and back with it. "frame": seen at the next frame.
local list = CreateFrame("Button", nil, UIParent)
local gone = {
    close = { function() window:Hide() end, function() window:Show() end },
    combat = { function() M.Combat(true) end, function() M.Combat(false) end },
    ["game menu"] = { function() M.menuOpen = true M.Trigger("MenuProxy.OnShow") end,
        function() M.menuOpen = false end },
    radial = { function() M.radial:Show() M.Trigger("Gamepad.ShowMainMenu") end, function() M.radial:Hide() end },
    wheel = { function() ns.WheelIsOpen = function() return true end ns.ClaimInput("wheel") end,
        function() ns.WheelIsOpen = function() return false end end },
    list = { function() assert(DeckCentered:OpenList({ anchor = list, rows = ListRow() })) end,
        function() M.Tap(B) end },
    ["controller interface off"] = { function() M.gamepad = false end, function() M.gamepad = true end,
        frame = true },
    ["controller disabled"] = { function() M.pad = false end, function() M.pad = true end, frame = true },
    disconnect = { function() M.devices = {} M.Fire("GAME_PAD_DISCONNECTED") end,
        function() M.devices = { 1 } end },
}
for step, case in pairs(gone) do
    Scrolling()
    list = CreateFrame("Button", nil, UIParent)
    Open()
    On(bar, step .. " before")
    case[1]()
    if case.frame then M.Frame() end
    NoIcon(step)
    M.Frame()
    NoIcon(step .. " a frame later")
    case[2]()
    Frames(3)
    On(bar, step .. " over")
end
-- Also while a window waits to hand its keys on.
Scrolling()
Open()
M.Press(A)
input:After(function() end)
NoIcon("handing on")
M.Release(A)
Frames(2)
On(bar, "handed back")

-- What is missing costs the icon and nothing else.
local missing = {
    template = function(W) W.noScrollTemplate = true end,
    art = function(W) W.missing["gamepad-xbox1-stick-updown-flat-normal"] = true end,
    bar = function() end,
    track = function() end,
    thumb = function() end,
}
for step, setup in pairs(missing) do
    Scrolling(setup)
    if step == "bar" then target = nil end
    if step == "track" then bar.Track = nil end
    if step == "thumb" then bar.Track.Thumb = nil end
    Open()
    M.Frame()
    Has("without " .. step)
    NoIcon("without " .. step)
    assert(#errors == 0, errors[1])
    assert(Stick(0, -1) and #scrolled == 1 and scrolled[1] == -1, "without " .. step .. ": scrolls")
end
-- scroll is never called while the stick cannot be captured: no icon either.
Scrolling()
DeckCenteredWheelStickObserver.IsGamePadStickEnabled = function() return false end
Open()
M.Frame()
Has("no capture")
NoIcon("no capture")

-- An error in scrollBar is handled as one in press or scroll.
local broken = true
Scrolling(nil, { scrollBar = function()
    if broken then error("broken bar") end
    return bar
end })
Open()
assert(#errors == 1 and errors[1]:find("broken bar"))
Frames(2)
Free("after the error")
NoIcon("after the error")
assert(#errors == 1 and not observer.shown)
broken = false
window:Hide()
Open()
Has("shown again")
On(bar, "shown again")

io.write("window input: ok\n")
