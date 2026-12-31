-- Experience as a thin ring around the minimap.
local ADDON_NAME, ns = ...

local ring
local initialized, entered
-- What the fill last showed, to tell a gain from a new level.
local last = {}

-- The level's maximum, the earned share and where rested experience ends, or
-- nothing while the game would show no experience bar or it cannot be read.
local function Read()
    if not GameRulesUtil.CanShowExperienceBar() then return end
    local xp, max, rested = UnitXP("player"), UnitXPMax("player"), GetXPExhaustion()
    if issecretvalue(xp) or issecretvalue(max) or issecretvalue(rested) or max <= 0 then return end
    -- Experience banked at a trial limit: the game's bar explains that state.
    if GameLimitedMode_IsBankedXPActive and GameLimitedMode_IsBankedXPActive() then
        local level = UnitLevel("player")
        if issecretvalue(level) or level >= GameLimitedMode_GetLevelLimit() then return end
    end
    local share = math.max(0, math.min(1, xp / max))
    local reach = 0
    if rested and rested > 0 then reach = math.min(1, share + rested / max) end
    return max, share, reach
end

-- "gain" may slide the fill, "snap" sets it at once, and "keep" leaves it to
-- the experience event that follows.
local function Update(how)
    if not ring then return end
    local max, share, reach
    if entered and DeckMinimapDB.enabled then max, share, reach = Read() end
    if not max then
        ring.frame:Hide()
        return
    end
    ring.Rested(reach)
    if not ring.frame:IsShown() then
        ring.Fill(share)
        ring.frame:Show()
    elseif how == "keep" then
        return
    elseif max == last.max and share == last.share then
        return
    elseif how == "snap" or not ring.frame:IsVisible() then
        ring.Fill(share)
    elseif max ~= last.max or share < last.share then
        ring.Slide(share, 0)
    else
        ring.Slide(share)
    end
    last.max, last.share = max, share
end

local EVENTS = {
    PLAYER_ENTERING_WORLD = "snap",
    PLAYER_XP_UPDATE = "gain",
    PLAYER_LEVEL_UP = "gain",
    UPDATE_EXHAUSTION = "keep",
    UNIT_LEVEL = "keep",
    ENABLE_XP_GAIN = "snap",
    DISABLE_XP_GAIN = "snap",
    PLAYER_MAX_LEVEL_UPDATE = "snap",
}

local function Start()
    if not (GameRulesUtil and GameRulesUtil.CanShowExperienceBar and GameRulesUtil.GetEffectiveMaxLevelForPlayer
        and UnitXP and UnitXPMax and GetXPExhaustion) then
        return
    end
    ring = ns.CreateRing()
    if not ring then return end
    ns.StartGameBar(ring.frame)
    local events = CreateFrame("Frame")
    for event in pairs(EVENTS) do
        if event == "UNIT_LEVEL" then
            events:RegisterUnitEvent(event, "player")
        else
            events:RegisterEvent(event)
        end
    end
    events:SetScript("OnEvent", function(_, event, level)
        if event == "PLAYER_ENTERING_WORLD" then entered = true end
        Update(EVENTS[event])
        -- UnitLevel may still be the old level here, so the payload decides.
        if event == "PLAYER_LEVEL_UP" and ring.frame:IsVisible()
            and level < GameRulesUtil.GetEffectiveMaxLevelForPlayer() then
            ring.Sweep()
        end
    end)
end

local function RegisterSettings()
    local de = GetLocale() == "deDE"
    DeckCentered:RegisterSettings({
        version = 1,
        id = "DeckMinimap",
        name = "DeckCentered: Minimap",
        settings = {
            {
                id = "enabled",
                type = "toggle",
                category = "display",
                label = de and "Erfahrungsring um die Minikarte anzeigen" or "Show experience ring around the minimap",
                tooltip = de and "Zeigt deine Erfahrung als schmalen Ring um die Minikarte und blendet dafür die "
                    .. "Erfahrungsleiste des Spiels aus. Ausgeschaltet erscheint die Leiste wieder."
                    or "Shows your experience as a thin ring around the minimap, in place of the game's "
                    .. "experience bar. Switched off, the bar is back.",
                default = true,
                get = function() return DeckMinimapDB.enabled end,
                set = function(enabled)
                    DeckMinimapDB.enabled = enabled
                    Update("snap")
                end,
            },
            {
                id = "drawerAccess",
                type = "toggle",
                category = "display",
                label = de and "Addon-Liste für den Controller" or "Addon list for the controller",
                tooltip = de and "Fügt dem Gamepad-Rad unter der Uhr den Eintrag Addons hinzu, der die Addons aus "
                    .. "dem Addon-Fach der Minikarte als Liste öffnet. Das Steuerkreuz wählt, A öffnet das Addon "
                    .. "wie ein Linksklick, B schließt die Liste."
                    or "Adds an Addons entry below Clock on the gamepad radial that opens the addons of the "
                    .. "minimap's addon drawer as a list. The D-pad moves, A opens the addon as a left click does, "
                    .. "B closes the list.",
                default = true,
                get = function() return DeckMinimapDB.drawerAccess end,
                set = function(enabled) DeckMinimapDB.drawerAccess = enabled end,
            },
            {
                id = "hideIcons",
                type = "toggle",
                category = "display",
                label = de and "Addon-Symbole von der Minikarte ins Addon-Fach verlegen"
                    or "Move addon icons from the minimap to the drawer",
                tooltip = de and "Blendet die Symbole an der Minikarte aus, die das Addon-Fach öffnen kann, und "
                    .. "trägt fehlende dort ein. Andere Knöpfe bleiben."
                    or "Hides the minimap icons that the addon drawer can open and adds missing ones to it. "
                    .. "Other buttons stay.",
                default = true,
                get = function() return DeckMinimapDB.hideIcons end,
                set = function(enabled)
                    DeckMinimapDB.hideIcons = enabled
                    if ns.RefreshIcons then ns.RefreshIcons() end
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
    DeckMinimapDB = type(DeckMinimapDB) == "table" and DeckMinimapDB or {}
    DeckMinimapDB.enabled = DeckMinimapDB.enabled ~= false
    DeckMinimapDB.drawerAccess = DeckMinimapDB.drawerAccess ~= false
    DeckMinimapDB.hideIcons = DeckMinimapDB.hideIcons ~= false
    Start()
    ns.StartRadialEntry()
    ns.StartIcons()
    RegisterSettings()
end)
