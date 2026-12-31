-- The choices of History's filter, for the controller list. Opening the game's
-- menu from addon code takes no input, so the dropdown is only asked for them.
local _, ns = ...

-- By dropdown, whether its choices could be read the first time.
local readable = setmetatable({}, { __mode = "k" })

-- A menu description that only collects the buttons, also those of submenus.
local function Recorder(choices)
    local recorder = {}
    function recorder.SetScrollMode() end
    function recorder.CreateDivider() end
    function recorder.CreateButton(_, text, pick)
        if pick then choices[#choices + 1] = { text = text, pick = pick } end
        return recorder
    end
    return recorder
end

-- The choices, or nothing. Questie lists them only while the menu is open, so
-- this one dropdown says so for the length of the call.
function ns.Choices(picker)
    local choices = {}
    local own = rawget(picker, "IsMenuOpen")
    picker.IsMenuOpen = function() return true end
    local ok = xpcall(function() picker.menuGenerator(picker, Recorder(choices)) end, geterrorhandler())
    picker.IsMenuOpen = own
    if ok and #choices > 0 then return choices end
end

-- A dropdown that cannot be read is left out of the highlight.
function ns.CanChoose(picker)
    if readable[picker] == nil then
        readable[picker] = DeckCentered:CanUseList() and ns.Choices(picker) ~= nil or false
    end
    return readable[picker]
end
