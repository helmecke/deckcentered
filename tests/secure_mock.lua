-- The secure mock rejects insecure protected calls in combat and runs snippets.
local mock = assert(loadfile("tests/lib/secure_mock.lua"))()

UIParent = CreateFrame("Frame")
local secure = CreateFrame("Frame", "Protected", UIParent, "SecureHandlerBaseTemplate")
local plain = CreateFrame("Frame", "Plain", UIParent)
local click = CreateFrame("Button", "Clicker", UIParent, "SecureHandlerClickTemplate")
click:RegisterForClicks("AnyDown")
click:SetAttribute("_onclick", [[
    local target = self:GetFrameRef("target")
    target:SetAttribute("button", button)
    target:SetBindingClick(true, "PAD2", "Clicker", "B")
    target:Show()
]])
SecureHandlerSetFrameRef(click, "target", secure)
secure:Hide()
SecureHandlerWrapScript(secure, "OnHide", secure, [[ self:ClearBindings() ]])
local insecure
secure:HookScript("OnShow", function()
    insecure = select(2, pcall(secure.SetAttribute, secure, "hooked", true))
end)

mock.SetCombat(true)
local function Rejected(...)
    local ok, err = pcall(...)
    assert(not ok and tostring(err):find("ADDON_ACTION_BLOCKED"), tostring(err))
end
Rejected(secure.Show, secure)
Rejected(secure.SetAttribute, secure, "page", 1)
Rejected(secure.SetPoint, secure, "CENTER")
Rejected(SetOverrideBindingClick, plain, true, "PAD2", "Clicker", "B")
Rejected(ClearOverrideBindings, plain)
Rejected(SecureHandlerExecute, secure, "self:Show()")
Rejected(SecureHandlerSetFrameRef, click, "other", plain)
Rejected(SecureHandlerWrapScript, secure, "OnShow", secure, "return")
assert(not secure:IsShown() and secure:GetAttribute("page") == nil and not mock.Override("PAD2"))
plain:Hide()
plain:SetAttribute("free", true)

-- The snippet itself runs securely; the addon hook it triggers does not.
mock.saved.F1 = "CLICK Clicker:K"
mock.Tap("F1")
assert(secure:IsShown() and secure:GetAttribute("button") == "K" and mock.Override("PAD2") == "CLICK Clicker:B")
assert(tostring(insecure):find("ADDON_ACTION_BLOCKED"), "hooked addon code stays insecure")

-- A snippet cannot reach an unprotected frame, or use forbidden syntax.
mock.SetCombat(false)
SecureHandlerSetFrameRef(click, "plain", plain)
click:SetAttribute("_onclick", [[ self:GetFrameRef("plain"):Show() ]])
mock.SetCombat(true)
local ok, err = pcall(mock.Click, "Clicker", "K", true)
assert(not ok and err:find("Invalid frame handle"), tostring(err))
for _, body in ipairs({ "local t = {}", "local f = function() end" }) do
    mock.Engine(click.SetAttribute, click, "_onclick", body)
    assert(not pcall(mock.Click, "Clicker", "K", true))
end
assert(mock.secure == 0, "errors restore the security level")

-- A cast on a drawn unit out of range is refused: nothing is cast on anyone.
mock.SetCombat(false)
local action = CreateFrame("Button", "Caster", UIParent, "SecureActionButtonTemplate")
action:SetAttribute("useOnKeyDown", false)
action:SetAttribute("type", "spell")
action:SetAttribute("unit", "party1")
mock.units.party1 = true
local function Casts(spell)
    mock.actions, mock.refusals = {}, {}
    mock.Engine(action.SetAttribute, action, "spell", spell)
    mock.Click("Caster", "LeftButton", false)
    return #mock.actions, #mock.refusals
end
for _, combat in ipairs({ false, true }) do
    mock.combat = combat
    for _, range in ipairs({ false, mock.Secret(false) }) do
        mock.range.party1 = range
        local cast, refused = Casts(2061)
        assert(cast == 0 and refused == 1 and mock.refusals[1].unit == "party1", "refusal recorded a cast")
        assert(Casts(698) == 1, "Ritual of Summoning needs no range")
    end
    for _, range in ipairs({ true, "none" }) do
        mock.range.party1 = range
        assert(Casts(2061) == 1 and mock.actions[1].unit == "party1")
    end
    -- An undrawn unit is not refused: the game is handed the cast.
    mock.range.party1, mock.visible.party1 = false, false
    assert(Casts(2061) == 1)
    mock.range.party1, mock.visible.party1 = nil, nil
end
mock.combat = false

-- Parents hiding run the wrapped snippet in combat.
mock.Engine(UIParent.Hide, UIParent)
assert(not mock.Override("PAD2"))
print("secure mock: ok")
