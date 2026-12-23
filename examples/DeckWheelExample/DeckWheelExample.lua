local addonName = ...
local pages = {
    { title = "Numbered choices", entries = {} },
    { title = "Greeting", entries = {} },
}
local actions = {}

local function AddChoice(group, title, icon)
    local function Activate() print("Deck Wheel Example: " .. title) end
    actions[#actions + 1] = Activate
    local entries = pages[group].entries
    entries[#entries + 1] = { title = title, icon = icon, activate = Activate }
end

for i = 1, 10 do AddChoice(1, "Choice " .. i, 134400) end
AddChoice(2, "Hello!", 134400)

local function OpenOrPrintHelp()
    if DeckCentered and type(DeckCentered.OpenWheel) == "function" then
        local ok, reason = DeckCentered:OpenWheel({ version = 1, title = "Deck Wheel Example", groups = pages })
        if ok then return end
        print("Deck Wheel Example: " .. reason)
    end
    print("Use /deckwheel 1 through /deckwheel 11 to run an example action directly.")
end

SLASH_DECKWHEELEXAMPLE1 = "/deckwheel"
SlashCmdList.DECKWHEELEXAMPLE = function(message, editBox)
    local index = tonumber(message)
    if index and actions[index] then return actions[index]() end
    if editBox and DeckCentered and type(DeckCentered.OpenWheel) == "function" then
        -- Blizzard dispatches the command before finishing chat focus cleanup.
        C_Timer.After(0, OpenOrPrintHelp)
    else
        OpenOrPrintHelp()
    end
end

-- A combat-safe wheel is registered ahead of time. It opens from its own key
-- binding (Bindings.xml) or a crossbar macro, also in combat.
_G["BINDING_NAME_CLICK DeckCenteredWheel_DeckWheelExample:LeftButton"] = "Deck Wheel Example: combat wheel"

local function Say() print("Deck Wheel Example: callback") end
local combatWheel = {
    version = 1, id = "DeckWheelExample", title = "Deck Wheel Example",
    groups = {
        { title = "Actions", entries = {
            { title = "Callback", icon = 134400, activate = Say },
            { title = "Attack", icon = 132147, spell = 6603 },
            { title = "Hearthstone", icon = 134414, item = 6948 },
            { title = "Dance", icon = 134400, macro = "/dance" },
            { title = "Disabled", icon = 134400, activate = Say, disabled = true },
        } },
        -- Untitled unit entries show the member's name.
        { title = "Party", entries = {
            { icon = 134400, unit = "player" },
            { icon = 134400, unit = "party1" },
            { icon = 134400, unit = "party2" },
            { icon = 134400, unit = "party3" },
            { icon = 134400, unit = "party4" },
        } },
    },
}

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= addonName and name ~= "DeckCentered" then return end
    if DeckCentered and type(DeckCentered.RegisterWheel) == "function" then
        local ok, reason = DeckCentered:RegisterWheel(combatWheel)
        if not ok then print("Deck Wheel Example: " .. reason) end
        self:UnregisterEvent("ADDON_LOADED")
    end
end)
