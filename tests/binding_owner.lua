-- Run from the repository root with Lua 5.1. A model of override bindings, not client proof.
local bindings, held, foreign, named = {}, {}, {}, {}
local combat, driver, owner, during = false, nil, nil, nil
local cleared = 0

function CreateFrame(_, name, _, template)
    local frame = { template = template, scripts = {} }
    function frame:SetAttribute(key, value) self[key] = value end
    function frame:RegisterForClicks(clicks) self.clicks = clicks end
    function frame:SetScript(key, fn) self.scripts[key] = fn end
    if name then named[name] = frame end
    return frame
end
function RegisterAttributeDriver(frame, state, rule)
    owner, driver = frame, state .. " " .. rule
end
function InCombatLockdown() return combat end
function IsKeyDown(key) return held[key] end
function GetBindingAction(key) return foreign[key] or bindings[key] end
function SetOverrideBindingClick(frame, priority, key, name, mouse)
    assert(not combat and frame == owner and priority and named[name])
    bindings[key] = "CLICK " .. name .. ":" .. mouse
    if during then during() end
end
function ClearOverrideBindings(frame)
    assert(not combat and frame == owner, "insecure override cleanup during combat")
    bindings, cleared = {}, cleared + 1
    if during then during() end
end

local ns = {}
assert(loadfile("DeckCentered/BindingOwner.lua"))("DeckCentered", ns)
local pressed = {}
local binder = ns.NewBindingOwner("Test", {
    { key = "LB", click = function() pressed[#pressed + 1] = "LB" end },
    { key = "RB", click = function() pressed[#pressed + 1] = "RB" end },
})
assert(owner.template == "SecureHandlerStateTemplate" and driver == "state-combat [combat] combat; normal")
assert(owner["_onstate-combat"]:find("self:ClearBindings()", 1, true))
assert(named.Test1.clicks == "AnyDown" and not next(bindings) and not binder.Active())
named.Test2.scripts.OnClick()
assert(pressed[1] == "RB")
binder.Release()
assert(cleared == 0, "nothing to release")

local ok, added = binder.Bind({ true, true })
assert(ok and added and bindings.LB == "CLICK Test1:LeftButton" and bindings.RB == "CLICK Test2:LeftButton")
ok, added = binder.Bind({ true, true })
assert(ok and not added and cleared == 0)
assert(binder.Bind({ false, true }) and cleared == 1 and not bindings.LB and bindings.RB
    and not binder.IsBound(1) and binder.IsBound(2), "a smaller set releases and rebinds")

local busy = {}
during = function() busy[#busy + 1] = binder.Busy() end
binder.Bind({ true, true })
binder.Release()
during = nil
assert(#busy == 2 and busy[1] and busy[2] and not binder.Busy())

-- Held keys wait for their release; the others bind at once.
held.LB = true
ok, added = binder.Bind({ true, true }, true)
assert(ok and added and not bindings.LB and bindings.RB and not binder.IsBound(1))
ok, added = binder.Bind({ true, true }, true)
assert(ok and not added and not bindings.LB)
held.LB = false
ok, added = binder.Bind({ true, true }, true)
assert(ok and added and bindings.LB and binder.IsBound(1))
binder.Release()
held.LB = true
assert(binder.Bind({ true }) and bindings.LB, "without waiting a held key binds")
held.LB = false
binder.Release()

-- A competing override releases everything instead of fighting for the key.
foreign.RB = "OTHER"
assert(binder.Bind({ true, true }) == false and not next(bindings) and not binder.Active())
foreign.RB = nil
assert(binder.Bind({ true, true }))
foreign.LB = "OTHER"
assert(binder.Bind({ true, true }) == false and not next(bindings), "conflict after binding")
foreign.LB = nil

-- In combat the state driver has cleared the bindings; insecure code must not.
assert(binder.Bind({ true, true }))
local before = cleared
combat, bindings = true, {}
binder.Release()
assert(cleared == before and not binder.Active())
combat = false
ok, added = binder.Bind({ true, true })
assert(ok and added and bindings.LB and bindings.RB, "binds again after combat")
print("binding owner: ok")
