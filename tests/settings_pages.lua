-- SettingsPages.lua with the registry and the loader, against tests/lib/settings_mock.lua.
local errors = {}
function geterrorhandler()
    return function(err) errors[#errors + 1] = err end
end
SlashCmdList = {}

-- A fresh client: a mock panel, the core's files and its ADDON_LOADED.
local function World(options)
    options = options or {}
    function GetLocale() return options.locale or "enUS" end
    local M = assert(loadfile("tests/lib/settings_mock.lua"))()
    M.Install()
    if options.before then options.before(M) end
    local loader
    function CreateFrame()
        loader = { RegisterEvent = function() end, UnregisterEvent = function() end }
        function loader:SetScript(_, script) self.script = script end
        return loader
    end
    local published = 0
    local ns = { PublishQuickWheel = function() published = published + 1 end }
    function M.Published() return published end
    for _, file in ipairs({ "Locales", "ScreenPlacement", "SettingsRegistry", "SettingsPages", "DeckCentered" }) do
        assert(loadfile("DeckCentered/" .. file .. ".lua"))("DeckCentered", ns)
    end
    if options.early then options.early() end
    DeckCenteredDB = options.db
    loader.script(loader, "ADDON_LOADED", "Other")
    assert(#M.categories == 0, "pages wait for the core's own ADDON_LOADED")
    loader.script(loader, "ADDON_LOADED", "DeckCentered")
    return M, ns
end

-- A provider over a plain table.
local function Store(values)
    local store = { values = values or {}, writes = {} }
    function store.Item(id, type, fields)
        local item = { id = id, type = type, category = "c", label = id,
            get = function() return store.values[id] end,
            set = function(value)
                store.writes[#store.writes + 1] = id
                store.values[id] = value
            end }
        for key, value in pairs(fields or {}) do item[key] = value end
        return item
    end
    return store
end
local function Register(id, ...)
    local ok, reason = DeckCentered:RegisterSettings({ version = 1, id = id, name = "Name " .. id,
        settings = { ... } })
    assert(ok, reason)
end

-- Core alone, keeping the wheel's saved stick setting only.
local M = World({ db = { menuDoubleTap = false, nativeWheelSettings = true, stickSetting = "1" } })
assert(M.addon.name == "DeckCentered" and table.concat(M.listed, ",") == "Quick wheel" and #M.categories == 2)
assert(DeckCenteredDB.menuDoubleTap == nil and DeckCenteredDB.nativeWheelSettings == nil
    and DeckCenteredDB.stickSetting == "1")
local main = M.Display(M.addon)
assert(#main == 1 and main[1].initializer.template == "DeckCenteredSettingsIntroTemplate")
local shown
local intro = setmetatable({ Text = { SetText = function(_, text) shown = text end } },
    { __index = DeckCenteredSettingsIntroMixin })
intro:Init(main[1].initializer)
assert(shown:find("DeckCentered", 1, true) and shown:find("subpage", 1, true))
assert(io.open("DeckCentered/SettingsPages.xml"):read("*a")
    :find('name="DeckCenteredSettingsIntroTemplate" mixin="DeckCenteredSettingsIntroMixin"', 1, true))
assert(M.addon.expanded == true)
print("main page with the introduction only: ok")

-- The Quick wheel's subpage: a switch per item page and one for the wheels'
-- sounds, on unless saved off.
local function Wheel(mock, name)
    local view = mock.Display(mock.Page(name or "Quick wheel"))
    assert(#view == 4)
    return view, view[1], view[2], view[3], view[4]
end
local wheel, items, quests, gear, sounds = Wheel(M)
assert(sounds.name == "Wheel sounds" and sounds.initializer.template == "checkbox" and sounds.value == true)
assert(items.name == "Consumables" and quests.name == "Quest items" and gear.name == "Equipment")
assert(gear.value == true)
assert(items.initializer.template == "checkbox" and items.value == true and quests.value == true)
assert(M.Published() == 1, "the saved switches are published after loading")
items:Click()
M.Timers()
assert(DeckCenteredDB.quickWheel.consumables == false and DeckCenteredDB.quickWheel.quest == nil)
assert(M.Published() == 2 and items.value == false and quests.value == true)
quests:Click()
M.Timers()
assert(DeckCenteredDB.quickWheel.quest == false and M.Published() == 3)
gear:Click()
M.Timers()
assert(DeckCenteredDB.quickWheel.equipment == false and M.Published() == 4)
M.Defaults(M.Page("Quick wheel"))
M.Timers()
assert(DeckCenteredDB.quickWheel.consumables == true and DeckCenteredDB.quickWheel.quest == true
    and items.value == true and quests.value == true and M.Published() == 7)
assert(DeckCenteredDB.quickWheel.equipment == true and gear.value == true)
sounds:Click()
M.Timers()
assert(DeckCenteredDB.quickWheel.sounds == false and sounds.value == false and items.value == true)
M.Defaults(M.Page("Quick wheel"))
M.Timers()
assert(DeckCenteredDB.quickWheel.sounds == true and sounds.value == true)
M = World({ db = { quickWheel = { quest = false } } })
wheel, items, quests = Wheel(M)
assert(items.value == true and quests.value == false, "saved switches")
M = World({ db = { quickWheel = "broken" } })
wheel, items, quests = Wheel(M)
assert(items.value == true and quests.value == true and type(DeckCenteredDB.quickWheel) == "table")
M = World({ locale = "deDE" })
wheel, items, quests, gear, sounds = Wheel(M, "Schnellrad")
assert(items.name == "Verbrauchsgüter" and quests.name == "Questgegenstände" and sounds.name == "Radklänge")
print("the Quick wheel's subpage: ok")

-- Queued and late providers, control kinds, order and variable names.
local first = Store({ on = true, mode = "a", size = 5 })
local function Early()
    Register("First", first.Item("on", "toggle", { default = true, tooltip = "Switch." }),
        first.Item("mode", "dropdown", { options = { { value = "a", label = "A" }, { value = "b", label = "B" } } }),
        first.Item("size", "slider", { min = 0, max = 10, step = 1, default = 5 }),
        first.Item("spot", "placement", { defaults = { anchor = "TOP", x = 0, y = 8 },
            editable = { anchor = true, x = true, y = true } }),
        first.Item("shift", "offset", { defaults = { x = 0, y = 0 } }))
end
M = World({ early = Early })
assert(table.concat(M.listed, ",") == "Name First,Quick wheel")
M.Display(M.addon)
local second = Store({ on = false })
Register("Second", second.Item("on", "toggle"))
assert(table.concat(M.listed, ",") == "Name First,Quick wheel,Name Second", "late registration is listed")
assert(#M.Page("Name Second").initializers == 1)
local page = M.Display(M.Page("Name First"))
local order = {
    { "checkbox", "on", "DeckCentered.First.on" },
    { "dropdown", "mode", "DeckCentered.First.mode" },
    { "slider", "size", "DeckCentered.First.size" },
    { "dropdown", "spot \226\128\148 Anchor", "DeckCentered.First.spot.anchor" },
    { "slider", "spot \226\128\148 Horizontal inset", "DeckCentered.First.spot.x" },
    { "slider", "spot \226\128\148 Vertical inset", "DeckCentered.First.spot.y" },
    { "button", "spot \226\128\148 Reset placement" },
    { "slider", "shift \226\128\148 Horizontal offset", "DeckCentered.First.shift.x" },
    { "slider", "shift \226\128\148 Vertical offset", "DeckCentered.First.shift.y" },
    { "button", "shift \226\128\148 Reset placement" },
}
assert(#page == #order)
for i, expected in ipairs(order) do
    local view = page[i]
    assert(view.initializer.template == expected[1] and view.name == expected[2], "element " .. i)
    local setting = view.initializer.data.setting
    assert((setting and setting.variable) == expected[3], "variable " .. i)
end
assert(page.on.value == true and page.on:Tooltip() == "Switch." and page.mode.label == "A"
    and page.size.label == "5" and page.size:Tooltip() == "")
assert(page["spot \226\128\148 Anchor"].label == "Top center")
assert(page["spot \226\128\148 Horizontal inset"].label == "Centered")
assert(page["spot \226\128\148 Vertical inset"].label == "8 px")
assert(page["spot \226\128\148 Reset placement"].initializer.data.buttonText == "Reset placement")
assert(#first.writes == 0 and #errors == 0, "showing a page writes nothing")
print("queued and late subpages, control kinds, order and variables: ok")

-- A provider arriving before the core has loaded never needs a second visit.
assert(M.Display(M.Page("Name Second")).on.value == false)
-- A change made elsewhere shows the next time the page is opened.
second.values.on = true
assert(M.Display(M.Page("Name Second")).on.value == true)

-- Writes, refreshes, refused values and no recursion, in both callback orders.
for _, reverse in ipairs({ false, true }) do
    local store = Store({ on = true, mode = "a", size = 5, spot = { anchor = "LEFT", x = 100 } })
    local refused = Store({ no = false, part = 7, pick = "a" })
    M = World({ early = function()
        Register("A", store.Item("on", "toggle", { default = true }),
            store.Item("mode", "dropdown", { options = { { value = "a", label = "A" }, { value = "b", label = "B" } } }),
            store.Item("size", "slider", { min = 0, max = 10, step = 1, default = 5 }),
            store.Item("spot", "placement", { defaults = { anchor = "TOP", x = 0, y = 8 },
                editable = { anchor = true, x = true, y = true } }))
        local no = refused.Item("no", "toggle")
        no.set = function() refused.writes[#refused.writes + 1] = "no" end
        local pick = refused.Item("pick", "dropdown",
            { options = { { value = "a", label = "A" }, { value = "b", label = "B" } } })
        pick.set = no.set
        local part = refused.Item("part", "slider", { min = 0, max = 100, step = 5 })
        part.set = function(value)
            refused.writes[#refused.writes + 1] = "part " .. value
        end
        Register("B", no, pick, part)
    end })
    M.reverse = reverse

    -- An off-step value shows exactly and survives refreshes without a write.
    page = M.Display(M.Page("Name B"))
    assert(page.part.label == "7" and page.part.position > 1.3 and page.part.position < 1.5)
    page.no:Click()
    M.Timers()
    assert(page.no.value == false and #refused.writes == 1, "a refused switch returns")
    page.pick:Choose("b")
    M.Timers()
    assert(page.pick.label == "A" and #refused.writes == 2)
    page.part:Step(1)
    M.Timers()
    assert(refused.writes[3] == "part 10" and #refused.writes == 3, "one write for one step")
    assert(page.part.label == "7" and page.part.position < 1.5, "a refused step returns")
    page.part:Step(-1)
    M.Timers()
    assert(refused.writes[4] == "part 5" and #refused.writes == 4)

    page = M.Display(M.Page("Name A"))
    local anchor, x, y = page["spot \226\128\148 Anchor"], page["spot \226\128\148 Horizontal inset"],
        page["spot \226\128\148 Vertical inset"]
    assert(x.label == "100 px" and x.enabled and y.label == "Centered" and not y.enabled)
    M.Timers()
    anchor:Choose("BOTTOMLEFT")
    M.Timers()
    assert(store.values.spot.anchor == "BOTTOMLEFT" and store.values.spot.x == 0 and store.values.spot.y == 8)
    assert(x.label == "0 px" and y.label == "8 px" and y.enabled, "another anchor restores the sliders")
    assert(#store.writes == 1, "the refresh writes nothing")
    x:Step(1)
    M.Timers()
    assert(x.label == "8 px" and store.values.spot.x == 8 and #store.writes == 2)
    anchor:Choose("BOTTOM")
    M.Timers()
    assert(x.label == "Centered" and not x.enabled and y.enabled)
    x:Step(1)
    assert(#store.writes == 3, "a centered axis is not changeable")
    page["spot \226\128\148 Reset placement"]:Press()
    M.Timers()
    assert(store.values.spot == nil and anchor.label == "Top center" and y.label == "8 px")

    -- Restoring defaults, in either order of the settings.
    store.values.on, store.values.mode, store.values.size = false, "b", 9
    store.values.spot = { anchor = "BOTTOMRIGHT", x = 64, y = 96 }
    page = M.Display(M.Page("Name A"))
    M.Defaults(M.Page("Name A"))
    M.Timers()
    assert(store.values.on == true and store.values.size == 5 and store.values.spot == nil)
    assert(store.values.mode == "b", "no default, so kept")
    assert(page.on.value == true and page.size.label == "5"
        and page["spot \226\128\148 Anchor"].label == "Top center"
        and page["spot \226\128\148 Vertical inset"].label == "8 px")
    local writes = #refused.writes
    M.Defaults(M.Page("Name B"))
    M.Timers()
    assert(#refused.writes == writes, "nothing without a default")
    assert(#errors == 0)
end
print("refresh after writes, refused values, anchor changes, resets and Defaults: ok")

-- Dependencies across several levels.
local chain = Store({ main = true, layout = "row", row = nil, column = nil, extra = true })
M = World({ early = function()
    Register("Chain", chain.Item("main", "toggle", { default = true }),
        chain.Item("extra", "toggle", { parent = "main" }),
        chain.Item("layout", "dropdown", { parent = "main",
            options = { { value = "row", label = "Row" }, { value = "column", label = "Column" } } }),
        chain.Item("row", "offset", { defaults = { x = 0, y = 4 }, parent = "layout", parentValue = "row" }),
        chain.Item("column", "offset", { defaults = { x = 0, y = 4 }, parent = "layout", parentValue = "column" }))
end })
page = M.Display(M.Page("Name Chain"))
local function Enabled(expected)
    local actual = {}
    for i, view in ipairs(page) do actual[i] = view.enabled and "1" or "0" end
    assert(table.concat(actual) == expected, table.concat(actual))
end
Enabled("111111000")
assert(page.extra.initializer.parent == page.main.initializer)
assert(page["row \226\128\148 Horizontal offset"].initializer.parent == page.layout.initializer)
assert(page["row \226\128\148 Reset placement"].initializer.parent == page.layout.initializer)
assert(page.main.initializer.parent == nil)
page.layout:Choose("column")
M.Timers()
Enabled("111000111")
page.main:Click()
M.Timers()
Enabled("100000000")
assert(chain.values.layout == "column" and chain.values.extra == true, "values are kept")
page["column \226\128\148 Vertical offset"]:Step(1)
page["column \226\128\148 Reset placement"]:Press()
assert(#chain.writes == 2, "greyed out options change nothing")
page.main:Click()
M.Timers()
Enabled("111000111")
print("dependencies across several levels: ok")

-- A checkbox sounds when it is told its value, so only changes may tell it.
for _, reverse in ipairs({ false, true }) do
    local store = Store({ main = true, sub = true, leaf = true, other = true, size = 5, mode = "a", stuck = false })
    M = World({ early = function()
        local stuck = store.Item("stuck", "toggle")
        stuck.set = function() end
        Register("Sound", store.Item("main", "toggle", { default = true }),
            store.Item("sub", "toggle", { parent = "main" }),
            store.Item("leaf", "toggle", { parent = "sub" }),
            store.Item("spot", "offset", { defaults = { x = 0, y = 4 }, parent = "sub" }),
            store.Item("other", "toggle"),
            store.Item("size", "slider", { min = 0, max = 10, step = 1 }),
            store.Item("mode", "dropdown", { options = { { value = "a", label = "A" }, { value = "b", label = "B" } } }),
            stuck)
    end })
    M.reverse = reverse
    page = M.Display(M.Page("Name Sound"))
    local reset = page["spot \226\128\148 Reset placement"]
    local function Sounds(expected, what)
        M.Timers()
        assert(M.sounds == expected, what .. ": " .. M.sounds)
        M.sounds = 0
    end
    Sounds(0, "showing a page")
    page.size:Step(1)
    Sounds(0, "a slider step")
    page.mode:Choose("b")
    Sounds(0, "a choice")
    page.other:Click()
    Sounds(1, "the clicked checkbox only")
    -- A grandchild and a button under a checkbox whose value stays.
    page.main:Click()
    M.Timers()
    assert(not page.sub.enabled and not page.leaf.enabled and not reset.enabled)
    assert(M.sounds == 2, "the click and the parent of the grandchild: " .. M.sounds)
    M.sounds = 0
    page.main:Click()
    M.Timers()
    assert(page.sub.enabled and page.leaf.enabled and reset.enabled)
    M.sounds = 0
    page.stuck:Click()
    M.Timers()
    assert(page.stuck.value == false, "a refused value returns")
    M.sounds = 0
    -- Changed elsewhere: shown on reopening.
    for _, value in ipairs({ true, false }) do
        store.values.other = value
        page = M.Display(M.Page("Name Sound"))
        assert(page.other.value == value)
        Sounds(0, "reopening")
    end
end
print("checkbox sounds only for changes, dependents still follow: ok")

-- A checkbox reads its setting whenever its parent changes, which shows nothing.
do
    local store = Store({ top = true, middle = true, low = true, master = true, slave = true })
    M = World({ early = function()
        local master = store.Item("master", "toggle")
        master.set = function(value) store.values.master, store.values.slave = value, value end
        Register("Chain", store.Item("top", "toggle"), store.Item("middle", "toggle", { parent = "top" }),
            store.Item("low", "toggle", { parent = "middle" }),
            store.Item("spot", "offset", { defaults = { x = 0, y = 4 }, parent = "middle" }))
        Register("Follow", master, store.Item("slave", "toggle", { parent = "master" }))
    end })
    page = M.Display(M.Page("Name Chain"))
    local reset = page["spot \226\128\148 Reset placement"]
    for _, on in ipairs({ false, true }) do
        page.top:Click()
        M.Timers()
        assert(page.middle.enabled == on and page.low.enabled == on and reset.enabled == on,
            "the whole chain follows: " .. tostring(on))
    end
    page = M.Display(M.Page("Name Follow"))
    for _, on in ipairs({ false, true }) do
        page.master:Click()
        M.Timers()
        assert(page.slave.value == on, "the child shows what its parent set: " .. tostring(on))
    end
end
print("a chain and a child set by its parent: ok")

-- Defaults can pass through a state between: here the third checkbox is
-- briefly changeable, and reports it, while it is grey before and after.
do
    local store = Store({ a = false, b = true, c = true, d = true })
    M = World({ early = function()
        Register("Between", store.Item("a", "toggle", { default = true }),
            store.Item("b", "toggle", { default = false, parent = "a" }),
            store.Item("c", "toggle", { default = true, parent = "b" }),
            store.Item("d", "toggle", { parent = "c" }))
    end })
    page = M.Display(M.Page("Name Between"))
    M.Defaults(M.Page("Name Between"), { 1, 3, 2, 4 })
    M.Timers()
    assert(not page.c.enabled and not page.d.enabled, "no dependent keeps the state between")
end
print("Defaults in any order: ok")

-- Defaults write the provider's default, whatever the saved value.
-- A row on screen echoes its slider back, one scrolled out of view does not.
for _, case in ipairs({ { false, true }, { true, true }, { false, false }, { true, false } }) do
    local reverse, displayed = case[1], case[2]
    local store = Store({ over = 105, under = -20, edge = 105, far = { x = 600, y = -600 }, near = { x = 511, y = 0 },
        fine = 40 })
    M = World({ early = function()
        local range = { min = 0, max = 100, step = 5 }
        local function Range(id, default)
            return store.Item(id, "slider", { min = range.min, max = range.max, step = range.step, default = default })
        end
        Register("Restore", Range("over", 95), Range("under", 5), Range("edge", 100),
            store.Item("far", "offset", { defaults = { x = 384, y = -384 } }),
            store.Item("near", "offset", { defaults = { x = 512, y = 0 } }),
            Range("fine", 40))
    end })
    M.reverse = reverse
    page = M.Display(M.Page("Name Restore"))
    if not displayed then M.Hide() end
    M.Defaults(M.Page("Name Restore"))
    M.Timers()
    local values = store.values
    assert(values.over == 95 and values.under == 5 and values.edge == 100,
        ("%s %s %s"):format(values.over, values.under, values.edge))
    assert(values.far == nil and values.near == nil, "offsets back to their defaults")
    assert(not displayed or (page.over.label == "95" and page.edge.label == "100"))
    for _, id in ipairs(store.writes) do assert(id ~= "fine", "no write over a default") end
end
print("Defaults from beyond and next to the range: ok")

-- A value close to a step still reaches every step, and a long slider's
-- rounding writes nothing.
do
    local store = Store({ below = { x = 383, y = 511 }, above = { x = 385, y = -511 }, long = 33333.3 })
    M = World({ early = function()
        Register("Near", store.Item("below", "offset", { defaults = { x = 0, y = 0 } }),
            store.Item("above", "offset", { defaults = { x = 0, y = 0 } }),
            store.Item("long", "slider", { min = 0, max = 100000, step = 1 }))
    end })
    page = M.Display(M.Page("Name Near"))
    page.long:Step(0)
    M.Page("Name Near").settings[5]:NotifyUpdate()
    assert(#store.writes == 0, "rounding is no move")
    page["below \226\128\148 Horizontal offset"]:Step(1)
    assert(store.values.below.x == 384, store.values.below.x)
    page["below \226\128\148 Vertical offset"]:Step(1)
    assert(store.values.below.y == 512, store.values.below.y)
    page["above \226\128\148 Horizontal offset"]:Step(-1)
    assert(store.values.above.x == 384, store.values.above.x)
    page["above \226\128\148 Vertical offset"]:Step(-1)
    assert(store.values.above.y == -512, store.values.above.y)
    page.long:Step(1)
    assert(store.values.long == 33334)
end
print("values next to a step: ok")

-- The mouse arrows reach both ends from values between steps.
do
    local placed = { defaults = { anchor = "TOPLEFT", x = 0, y = 0 }, editable = { x = true, y = true } }
    local store = Store({ low = { x = 3, y = 250 }, one = 0.5, two = 0.5, tiny = 7, over = 105 })
    M = World({ early = function()
        Register("Arrows", store.Item("low", "placement", placed),
            store.Item("one", "slider", { min = 0, max = 1, step = 1 }),
            store.Item("two", "slider", { min = 0, max = 1, step = 1 }),
            store.Item("tiny", "slider", { min = 0, max = 100, step = 5 }),
            store.Item("over", "slider", { min = 0, max = 100, step = 5 }))
    end })
    page = M.Display(M.Page("Name Arrows"))
    local x, y = page["low \226\128\148 Horizontal inset"], page["low \226\128\148 Vertical inset"]
    assert(x.label == "3 px" and y.label == "250 px" and page.one.label == "0.5" and #store.writes == 0)
    assert(x:Arrow(-1) and store.values.low.x == 0, "3 px down to 0")
    assert(y:Arrow(1) and store.values.low.y == 256, "250 px up to 256")
    assert(page.one:Arrow(-1) and store.values.one == 0)
    assert(page.two:Arrow(1) and store.values.two == 1)
    assert(page.tiny:Arrow(1) and store.values.tiny == 10)
    assert(page.over:Arrow(-1) and store.values.over == 100)
    M.Timers()
    assert(not x:Arrow(-1) and x.label == "0 px" and not page.over:Arrow(1), "no arrow past an end")
    assert(page.two:Arrow(-1) and store.values.two == 0)
    M.Timers()
    assert(page.two:Arrow(1) and store.values.two == 1, "a single interval steps between its ends")
end
print("mouse arrows reach both ends: ok")

-- Failing and mistyped callbacks stay local.
local bad = Store({ text = "yes", after = true, fine = true, spot = nil })
M = World({ early = function()
    local throwing = bad.Item("thrown", "toggle", { default = true })
    throwing.get = function() error("cannot read") end
    local setter = bad.Item("fine", "toggle")
    setter.set = function() error("cannot write") end
    local number = bad.Item("number", "slider", { min = 0, max = 10, step = 1 })
    number.get = function() error("no number") end
    local choice = bad.Item("choice", "dropdown", { options = { { value = 3, label = "Three" } } })
    local shaped = bad.Item("spot", "placement", { defaults = { anchor = "TOP", x = 0, y = 8 },
        editable = { anchor = true, y = true } })
    shaped.get = function() error("no spot") end
    Register("Bad", throwing, bad.Item("text", "toggle"), setter, number, choice, shaped,
        bad.Item("after", "toggle"))
end })
errors = {}
page = M.Display(M.Page("Name Bad"))
M.Timers()
for _, name in ipairs({ "thrown", "text", "number", "choice", "spot \226\128\148 Anchor",
    "spot \226\128\148 Vertical inset" }) do
    assert(not page[name].enabled and page[name]:Tooltip():find("could not be read", 1, true), name)
end
assert(page.thrown.value == true and page.text.value == false, "the default or a neutral value")
assert(page.number.label == "Error" and page["spot \226\128\148 Vertical inset"].label == "Error")
assert(page.fine.enabled and page.after.enabled and page["spot \226\128\148 Reset placement"].enabled)
assert(#errors == 3, "each failing getter once: " .. #errors)
page.fine:Click()
M.Timers()
assert(#errors == 4 and errors[4]:find("cannot write", 1, true) and page.fine.value == true)
M.Defaults(M.Page("Name Bad"))
M.Timers()
assert(#bad.writes == 0 and bad.values.text == "yes", "nothing is written over an unreadable value")
page.after:Click()
M.Timers()
assert(bad.values.after == false, "other options stay usable")
assert(#errors == 4)
print("throwing and mistyped callbacks: ok")

-- /dc.
M = World()
SlashCmdList.DECKCENTERED("")
assert(M.opened[1] == M.addon:GetID() and #M.opened == 1 and #M.messages == 0)
SlashCmdList.DECKCENTERED("help")
assert(M.messages[1] == "DeckCentered: /dc" and #M.opened == 1)
M.combat = true
SlashCmdList.DECKCENTERED("")
assert(#M.opened == 1 and M.messages[2]:find("after combat", 1, true))
M.combat = false
M.Timers()
assert(#M.opened == 1, "nothing opens after combat")
M = World({ locale = "deDE" })
M.combat = true
SlashCmdList.DECKCENTERED("")
assert(M.messages[1]:find("Kampf", 1, true))

-- Without the native API registration still works and /dc says so.
for _, missing in ipairs({ function() Settings = nil end,
    function() CreateSettingsButtonInitializer = nil end,
    function() Settings.RegisterProxySetting = nil end }) do
    local register
    M = World({ before = function(mock)
        register = mock.Settings.RegisterProxySetting
        missing()
    end, early = function() Register("Queued", Store().Item("on", "toggle")) end })
    Register("Later", Store().Item("on", "toggle"))
    assert(#M.categories == 0)
    SlashCmdList.DECKCENTERED("")
    assert(#M.opened == 0 and M.messages[1]:find("unavailable", 1, true))
    M.Settings.RegisterProxySetting = register
end
print("/dc outside combat, in combat and without the settings API: ok")
