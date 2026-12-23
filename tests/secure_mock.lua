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

-- Parents hiding run the wrapped snippet in combat.
mock.Engine(UIParent.Hide, UIParent)
assert(not mock.Override("PAD2"))
print("secure mock: ok")
