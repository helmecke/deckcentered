local _, ns = ...

-- Temporary override bindings that click DeckCentered's own buttons. Controls
-- are { key = gamepad key, click = handler }. The state driver clears the
-- bindings when combat starts, where insecure code no longer can.
function ns.NewBindingOwner(prefix, controls)
    local owner = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
    owner:SetAttribute("_onstate-combat", [[
        if newstate == "combat" then self:ClearBindings() end
    ]])
    RegisterAttributeDriver(owner, "state-combat", "[combat] combat; normal")

    local targets, bound, busy = {}, {}, false
    for index, control in ipairs(controls) do
        local name = prefix .. index
        local button = CreateFrame("Button", name, UIParent)
        button:RegisterForClicks("AnyDown")
        button:SetScript("OnClick", control.click)
        targets[index] = { key = control.key, name = name, action = "CLICK " .. name .. ":LeftButton" }
    end

    local binder = {}

    -- True while our own binding calls run, which can raise UPDATE_BINDINGS.
    function binder.Busy() return busy end
    function binder.Active() return next(bound) ~= nil end
    function binder.IsBound(index) return bound[index] == true end

    function binder.Release()
        if not next(bound) then return end
        bound = {}
        busy = true
        if not InCombatLockdown() then ClearOverrideBindings(owner) end
        busy = false
    end

    -- wanted[i] asks for control i. With waitForRelease a held key stays with
    -- gameplay until it is let go, so gameplay gets the release too. If another
    -- override owns one of the keys, releases everything and returns false.
    -- Otherwise returns true and whether anything was newly bound.
    function binder.Bind(wanted, waitForRelease)
        for index in pairs(bound) do
            if not wanted[index] then
                binder.Release()
                break
            end
        end
        local added
        busy = true
        for index, target in ipairs(targets) do
            if wanted[index] and not bound[index]
                and not (waitForRelease and IsKeyDown(target.key, true)) then
                SetOverrideBindingClick(owner, true, target.key, target.name, "LeftButton")
                bound[index] = true
                added = true
            end
        end
        busy = false
        for index, target in ipairs(targets) do
            if bound[index] and GetBindingAction(target.key, true) ~= target.action then
                binder.Release()
                return false
            end
        end
        return true, added
    end

    return binder
end
