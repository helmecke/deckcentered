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
