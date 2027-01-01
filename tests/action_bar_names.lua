-- DeckCentered_ActionBar: macro names on the gamepad bars. Simulation only.
-- Run from the repository root with Lua 5.1.
local ANCHORS = { "TopCenteredAnchor", "LeftCenteredAnchor", "RightCenteredAnchor", "BottomCenteredAnchor" }
local provider, loader, regular, reserved

local function Region(alpha)
    return {
        alpha = alpha,
        GetAlpha = function(self) return self.alpha end,
        SetAlpha = function(self, value) self.alpha = value end,
        SetText = function(self, text) self.text = text end,
    }
end

local function Bars()
    regular, reserved = {}, {}
    local unit = {}
    for barIndex, anchor in ipairs(ANCHORS) do
        local bar = {}
        for _, side in ipairs({ "Left", "Right" }) do
            bar[side] = {}
            local list = barIndex == 1 and side == "Right" and reserved or regular
            for index = 1, 4 do
                local button = { Name = Region(0.8), Count = Region(1), icon = Region(1) }
                bar[side]["ActionButton" .. index] = button
                list[#list + 1] = button
            end
        end
        unit[anchor] = { Bar = bar }
    end
    return { PageUnit = unit }
end

local function Load(frame, saved, locale)
    GamepadMainActionBarFrame, DeckActionBarDB, provider = frame, saved, nil
    function GetLocale() return locale or "enUS" end
    function CreateFrame()
        loader = { RegisterEvent = function() end, SetScript = function(self, _, handler) self.handler = handler end }
        return loader
    end
    DeckCentered = { RegisterSettings = function(_, spec)
        assert(not provider, "registers once")
        provider = spec
    end }
    assert(loadfile("DeckCentered_ActionBar/DeckCentered_ActionBar.lua"))("DeckCentered_ActionBar", {})
    loader.handler(loader, "ADDON_LOADED", "SomeOtherAddon")
    assert(not provider, "waits for its own saved variables")
    loader.handler(loader, "ADDON_LOADED", "DeckCentered_ActionBar")
    return provider.settings[1]
end

local function Names(alpha)
    assert(#regular == 28 and #reserved == 4)
    for _, button in ipairs(regular) do
        assert(button.Name.alpha == alpha, "name alpha " .. button.Name.alpha .. ", expected " .. alpha)
        assert(button.Count.alpha == 1 and button.icon.alpha == 1, "only names change")
    end
    for _, button in ipairs(reserved) do assert(button.Name.alpha == 0.8, "reserved slots stay") end
end

-- First use: on, and a name the game writes later stays hidden.
local setting = Load(Bars())
assert(DeckActionBarDB.hideMacroNames == true and setting.default == true and setting.get() == true)
Names(0)
regular[1].Name:SetText("Heal")
Names(0)

-- Off restores the game's own alpha; repeating either choice changes nothing.
for _ = 1, 2 do
    setting.set(false)
    setting.set(false)
    assert(setting.get() == false)
    Names(0.8)
    setting.set(true)
    setting.set(true)
    Names(0)
end

-- A second load event does not register again.
loader.handler(loader, "ADDON_LOADED", "DeckCentered_ActionBar")

-- Saved off leaves the bars alone; unusable saved data falls back to on.
Load(Bars(), { hideMacroNames = false })
Names(0.8)
Load(Bars(), "broken")
Names(0)

-- Saved off, it is off at the next login, also another character's.
setting = Load(Bars(), { hideMacroNames = false })
assert(setting.get() == false)
Names(0.8)

-- Missing parts raise nothing, and what is there still works.
for _, frame in ipairs({ false, {}, { PageUnit = {} }, { PageUnit = { TopCenteredAnchor = {} } } }) do
    setting = Load(frame or nil)
    setting.set(false)
    setting.set(true)
end
local frame = Bars()
frame.PageUnit.LeftCenteredAnchor.Bar.Left.ActionButton2 = nil
frame.PageUnit.LeftCenteredAnchor.Bar.Left.ActionButton3.Name = nil
Load(frame)
assert(frame.PageUnit.LeftCenteredAnchor.Bar.Left.ActionButton4.Name.alpha == 0)

assert(Load(Bars(), nil, "deDE").label == "Makronamen ausblenden")

io.write("action bar names: ok\n")
