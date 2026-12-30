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
