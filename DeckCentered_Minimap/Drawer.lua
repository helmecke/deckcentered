-- The game's addon drawer: AddonCompartmentFrame and its menu.
local _, ns = ...

-- The drawer, or nothing when the client lacks a part of it.
function ns.DrawerButton()
    local drawer = AddonCompartmentFrame
    if drawer and drawer.registeredAddons and drawer.RegisterAddon and drawer.UpdateDisplay and drawer.OpenMenu then
        return drawer
    end
end

function ns.OpenDrawer()
    local drawer = ns.DrawerButton()
    if drawer then drawer:OpenMenu() end
end

-- A controller's select reaches a drawer entry as a left click. It is passed on
-- as a right click, which opens an addon's menu where it has one.
function ns.StartDrawer()
    if not (Menu and Menu.ModifyMenu and InputUtil and InputUtil.IsGamepadUIEnabled and C_Timer) then return end

    -- Whether a mouse button is at work. The release and the click that follows
    -- from it may come in either order, so the note lasts one more frame.
    local mouse, presses = false, 0
    local watch = CreateFrame("Frame")
    watch:RegisterEvent("GLOBAL_MOUSE_DOWN")
    watch:RegisterEvent("GLOBAL_MOUSE_UP")
    watch:SetScript("OnEvent", function(_, event)
        if event == "GLOBAL_MOUSE_DOWN" then
            presses, mouse = presses + 1, true
            return
        end
        local press = presses
        C_Timer.After(0, function()
            if press == presses then mouse = false end
        end)
    end)

    local function AsRightClick(respond)
        return function(data, input, menu)
            if DeckMinimapDB.drawerAccess and input.buttonName == "LeftButton" and not mouse
                and InputUtil.IsGamepadUIEnabled() then
                local copy = {}
                for key, value in pairs(input) do copy[key] = value end
                copy.buttonName = "RightButton"
                input = copy
            end
            return respond(data, input, menu)
        end
    end

    -- Runs after each generation of the drawer's menu, on new entries.
    Menu.ModifyMenu("MENU_ADDON_COMPARTMENT", function(_, root)
        if not DeckMinimapDB.drawerAccess then return end
        for _, element in root:EnumerateElementDescriptions() do
            if element.responder then element:SetResponder(AsRightClick(element.responder)) end
        end
    end)
end
