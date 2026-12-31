-- Hides the macro names on Blizzard's gamepad action bars.
local ADDON_NAME = ...

local initialized
local alphas = {}  -- each hidden label's own alpha

-- MainActionBarFrame.xml: the four pageable bars. The top bar's right cluster
-- is reserved for jump, interact and the like.
local function Labels()
    local unit = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
    local found = {}
    if not unit then return found end
    for barIndex, anchor in ipairs({ "TopCenteredAnchor", "LeftCenteredAnchor",
        "RightCenteredAnchor", "BottomCenteredAnchor" }) do
        local bar = unit[anchor] and unit[anchor].Bar
        for _, side in ipairs({ "Left", "Right" }) do
            local cluster = bar and bar[side]
            if cluster and not (barIndex == 1 and side == "Right") then
                for index = 1, 4 do
                    local button = cluster["ActionButton" .. index]
                    if button and button.Name then found[#found + 1] = button.Name end
                end
            end
        end
    end
    return found
end

-- The game rewrites a label's text with every button update but never its
-- alpha, so setting that once lasts. Labels are not protected: this works in
-- combat too.
local function Update()
    for _, label in ipairs(Labels()) do
        if DeckActionBarDB.hideMacroNames then
            if not alphas[label] then
                alphas[label] = label:GetAlpha()
                label:SetAlpha(0)
            end
        elseif alphas[label] then
            label:SetAlpha(alphas[label])
            alphas[label] = nil
        end
    end
end

local function RegisterSettings()
    local de = GetLocale() == "deDE"
    DeckCentered:RegisterSettings({
        version = 1,
        id = "DeckActionBar",
        name = "DeckCentered: Action Bar",
        settings = {
            {
                id = "hideMacroNames",
                type = "toggle",
                category = "display",
                label = de and "Makronamen ausblenden" or "Hide macro names",
                tooltip = de and "Blendet die Namen der Makros auf Blizzards Controller-Leisten aus. "
                    .. "Symbole und Anzahlen bleiben sichtbar."
                    or "Hides the names of macros on Blizzard's gamepad action bars. "
                    .. "Icons and counts stay visible.",
                default = true,
                get = function() return DeckActionBarDB.hideMacroNames end,
                set = function(hide)
                    DeckActionBarDB.hideMacroNames = hide
                    Update()
                end,
            },
        },
    })
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, addonName)
    if initialized or addonName ~= ADDON_NAME then return end
    initialized = true
    DeckActionBarDB = type(DeckActionBarDB) == "table" and DeckActionBarDB or {}
    DeckActionBarDB.hideMacroNames = DeckActionBarDB.hideMacroNames ~= false
    Update()
    RegisterSettings()
end)
