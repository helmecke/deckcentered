-- DeckCentered/WindowInput.lua: the controller input of a module's window.
-- Simulation only: see tests/lib/list_mock.lua.
local World = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()

local UP, DOWN, LEFT, RIGHT = "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT"
local A, B, SELECT = "PAD1", "PAD2", "PADBACK"

local M, ns, window, input, log, changes, errors
local function Fresh(extra, setup)
    M = World({ setup = setup })
    ns, errors = M.core, M.errors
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
assert(footer.prompts[1].icon.atlas == "xbox-PAD1" and footer.prompts[1].label.text == "Select")
assert(footer.prompts[2].icon.atlas == "xbox-PAD2" and footer.prompts[2].label.text == "Close")

-- Prompts change with the place; a key without an icon is left out.
input:SetPrompts({ { key = B, text = "Back" } })
assert(footer.prompts[1].label.text == "Back" and footer.prompts[1].icon.atlas == "xbox-PAD2")
assert(not footer.prompts[2].icon.shown and not footer.prompts[2].label.shown)
assert(footer.width == 10 + 24 + 4 + 28 + 10)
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
local OTHERS = "^CLICK OtherAddonKey"
Fresh({ yieldTo = OTHERS })
local read, theirs = nil, "CLICK OtherAddonKey2:LeftButton"
local function Beaten()
    read = GetBindingAction
    function GetBindingAction(key, checkOverride)
        local action = read(key, checkOverride)
        if key == A and theirs and not action:find("^CLICK DeckCentered") then return theirs end
        return action
    end
end
Beaten()
Open()
M.Frame()
Free("another addon's")
theirs = nil
M.Frame()
Has("it let go")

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

io.write("window input: ok\n")
