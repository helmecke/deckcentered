-- A model of Questie's My Journey window, added to a minimap_drawer_mock.lua
-- client. It follows the facts in the change's design.md and what Questie
-- 12.23.0 builds, with code of its own: side tabs, zone tabs, a list whose rows
-- are reused and lose their hover on an update, details, History with its
-- filter, the note window and the question before deleting. Places follow the
-- anchors of Questie 12.23.1 (QuestieOptionsWindow, QuestsTab, JourneyTabBar,
-- JourneyPanes, JourneyScrollBox) for a window of J.width by J.height, with the
-- window's lower left corner at 0,0; y grows upwards. Simulation only.
return function(M)
    local Region = getmetatable(M.CreateFrame("Frame"))

    -- Model only: a place on screen.
    function Region:SetRect(left, bottom, width, height)
        self.left, self.bottom, self.width, self.height = left, bottom, width, height
    end
    function Region:GetLeft() return self.left end
    function Region:GetRight() return self.left and self.left + self.width end
    function Region:GetBottom() return self.bottom end
    function Region:GetTop() return self.bottom and self.bottom + self.height end
    function Region:GetCenter()
        if self.left then return self.left + self.width / 2, self.bottom + self.height / 2 end
    end

    function Region:IsObjectType(kind) return self.kind == kind end
    function Region:GetScript(name) return self.scripts[name] end
    function Region:IsEnabled() return not self.disabled end
    function Region:SetEnabled(value) self.disabled = not value end
    function Region:LockHighlight() self.locked = true end
    function Region:UnlockHighlight() self.locked = false end
    function Region:Click()
        if self.disabled then return end
        if self.scripts.OnClick then self.scripts.OnClick(self, "LeftButton", false) end
    end
    function Region:IsMouseMotionFocus() return M.mouse == self end
    function Region:SetFocus()
        M.focus = self
        if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
    end
    function Region:ClearFocus()
        if M.focus ~= self then return end
        M.focus = nil
        if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
    end
    function Region:HasFocus() return M.focus == self end
    function Region:GetParent() return self.parent end
    function Region:GetText() return self.text end
    function Region:GetRegions()
        local regions = {}
        for _, child in ipairs(self.children) do
            if child.kind == "FontString" or child.kind == "Texture" then regions[#regions + 1] = child end
        end
        return unpack(regions)
    end

    -- The mouse.
    M.cursorX, M.cursorY = 0, 0
    function GetCursorPosition() return M.cursorX, M.cursorY end
    -- Moves the mouse onto a frame, or off everything.
    function M.Mouse(frame)
        local old = M.mouse
        M.cursorX = M.cursorX + 1
        M.mouse = frame
        if old and old ~= frame and old.scripts.OnLeave then old.scripts.OnLeave(old, true) end
        if frame and old ~= frame and frame.scripts.OnEnter then frame.scripts.OnEnter(frame, true) end
    end

    GameTooltip = { shown = false }
    function GameTooltip:SetOwner(owner) self.owner, self.text = owner, nil end
    function GameTooltip:SetText(text) self.text = text end
    function GameTooltip:Show() self.shown = true end
    function GameTooltip:Hide() self.shown = false end
    function GameTooltip:IsOwned(owner) return self.owner == owner end

    ScrollBoxConstants = { AlignNearest = "nearest", AlignBegin = "begin" }
    GAMEPAD_DPAD_LEFT, GAMEPAD_DPAD_RIGHT = "PADDLEFT", "PADDRIGHT"
    GAMEPAD_FACE_LEFT, GAMEPAD_FACE_TOP, GAMEPAD_MENU_LEFT = "PAD3", "PAD4", "PADBACK"
    GAMEPAD_SHOULDER_LEFT, GAMEPAD_SHOULDER_RIGHT = "PADLSHOULDER", "PADRSHOULDER"
    GAMEPAD_TRIGGER_LEFT, GAMEPAD_TRIGGER_RIGHT = "PADLTRIGGER", "PADRTRIGGER"
    GAMEPAD_DPAD, FRAME_ACTION_NAVIGATE = "DIRPAD", GetLocale() == "deDE" and "Navigieren" or "Navigate"
    function GetCurrentKeyBoardFocus() return M.focus end

    -- Named frames of an earlier client are gone.
    for _, name in ipairs({ "", "NoteFrame", "Frame_Tab_quests_Button", "Frame_Tab_history_Button",
        "Frame_Tab_settings_Button" }) do
        _G["QuestieJourney" .. (name == "" and "Frame" or name)] = nil
    end

    -- The default size; the smallest a player can drag it to is 550 by 400.
    local J = { clicks = {}, maps = {}, width = 1000, height = 665 }
    -- The canvas of a tab: 10 in from the window's sides, 74 below its top.
    local function Canvas() return 10, 10, J.width - 20, J.height - 84 end
    -- Of the two panes, the list's width.
    local function Half() return (J.width - 22) / 2 end
    M.journey = J

    -- The world map. "refused" in combat; "late" one frame after the call.
    WorldMapFrame = CreateFrame("Frame", nil, UIParent)
    WorldMapFrame:Hide()
    function J.map(node)
        if M.combat then return end
        J.maps[#J.maps + 1] = node
        if J.late then J.late = false C_Timer.After(0, function() WorldMapFrame:Show() end)
        else WorldMapFrame:Show() end
    end
    local function Log(text) J.clicks[#J.clicks + 1] = text end

    local function Frame(parent, left, bottom, width, height, name)
        local frame = CreateFrame("Frame", name, parent)
        frame:SetRect(left, bottom, width, height)
        return frame
    end
    local function Button(parent, left, bottom, width, height, onClick, name)
        local button = CreateFrame("Button", name, parent)
        button:SetRect(left, bottom, width, height)
        button:SetScript("OnClick", onClick)
        return button
    end
    local function EditBox(parent, left, bottom, width, height)
        local box = CreateFrame("EditBox", nil, parent)
        box:SetRect(left, bottom, width, height)
        box.click = true
        return box
    end
    -- A button that lights a mark and shows a tooltip under the mouse.
    local function Hovering(button, text)
        button.label = text
        button:SetScript("OnEnter", function()
            button.hovered = true
            GameTooltip:SetOwner(button)
            GameTooltip:SetText(button.label)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function()
            button.hovered = false
            GameTooltip:Hide()
        end)
        return button
    end

    -- A MinimalScrollBar as far as its place and its handle go. Hidden while
    -- everything fits.
    local function ScrollBar(parent, left, bottom, height)
        local bar = Frame(parent, left, bottom, 12, height)
        bar.Track = Frame(bar, left, bottom + 12, 12, height - 24)
        bar.Track.Thumb = Frame(bar.Track, left, bottom + height - 36, 12, 24)
        bar:Hide()
        return bar
    end

    -- A scroll box. A details row can have a height of its own. Only the rows on
    -- screen have frames, and the frames are reused. A list's element data is its index, a
    -- details box's the row's own table. Rows are initialized when the shown range
    -- or the data changes, not by a scroll that moves nothing.
    local function ScrollBox(parent, left, bottom, width, height, rowHeight, kind, create, update)
        local box = Frame(parent, left, bottom, width, height)
        local target = Frame(box, left, bottom, width, height)
        local pool, offset, data, size, callbacks = {}, 0, {}, 0, {}
        -- The scroll bar, beside the box in the same parent.
        local bar = ScrollBar(parent, left + width, bottom, height)
        box.bar = bar
        local function Height(index)
            return kind ~= "list" and data[index] and data[index].height or rowHeight
        end
        -- The last row that fits below "first", and the first above "last".
        local function Last(first)
            local used, last = 0, first - 1
            while last < size and used + Height(last + 1) <= height do
                last = last + 1
                used = used + Height(last)
            end
            return last
        end
        local function First(last)
            local used, first = 0, last + 1
            while first > 1 and used + Height(first - 1) <= height do
                first = first - 1
                used = used + Height(first)
            end
            return first
        end
        local function Range() return size > 0 and First(size) - 1 or 0 end
        local function Element(index)
            if kind == "list" then return index end
            return data[index]
        end
        local function Init(row)
            update(row, row.elementData)
            for _, callback in ipairs(callbacks) do callback.fn(callback.owner, row, row.elementData) end
        end
        local function Layout()
            offset = math.max(0, math.min(offset, Range()))
            bar:SetShown(Range() > 0)
            local count, top = Last(offset + 1) - offset, bottom + height
            for slot = 1, math.max(count, #pool) do
                local index = offset + slot
                if slot <= count then
                    local row = pool[slot]
                    if not row then
                        row = CreateFrame(kind == "list" and "Button" or "Frame", nil, target)
                        pool[slot] = row
                        row:SetRect(left, top - Height(index), width, Height(index))
                        create(row)
                    end
                    top = top - Height(index)
                    row:SetRect(left, top, width, Height(index))
                    row.elementData = Element(index)
                    -- The accessors of a row. A list's provider counts its
                    -- entries and cannot look one up.
                    row.GetElementData = function(self) return self.elementData end
                    row.GetElementDataIndex = function(self)
                        assert(kind ~= "list", "an index range data provider has no FindIndex")
                        for i = 1, size do
                            if data[i] == self.elementData then return i end
                        end
                    end
                    row:Show()
                    Init(row)
                elseif pool[slot] then
                    pool[slot]:Hide()
                end
            end
        end
        -- Model only: other rows, a count for a list, tables for details.
        function box:SetRows(rows)
            if kind == "list" then size = rows else data, size = rows, #rows end
            Layout()
        end
        function box:ReinitializeFrames()
            for _, row in ipairs(pool) do
                if row:IsShown() then Init(row) end
            end
        end
        local function Scroll(to)
            to = math.max(0, math.min(to, Range()))
            if to == offset then return end
            offset = to
            Layout()
        end
        function box:FindElementData(index)
            if index >= 1 and index <= size then return Element(index) end
        end
        function box:GetDataProviderSize() return size end
        function box:GetScrollTarget() return target end
        function box:ScrollToElementDataIndex(index, alignment, _, noInterpolation)
            assert(noInterpolation, "at once")
            if alignment == ScrollBoxConstants.AlignBegin or index <= offset then Scroll(index - 1)
            elseif index > Last(offset + 1) then Scroll(First(index) - 1) end
        end
        function box:HasScrollableExtent() return Range() > 0 end
        function box:GetDerivedScrollRange() return Range() * rowHeight end
        function box:GetScrollPercentage() return Range() > 0 and offset / Range() or 0 end
        function box:SetScrollPercentage(percentage)
            Scroll(math.floor(math.max(0, math.min(1, percentage)) * Range() + 0.5))
        end
        function box:RegisterCallback(event, fn, owner)
            assert(event == "OnInitializedFrame" and owner ~= nil, event)
            callbacks[#callbacks + 1] = { fn = fn, owner = owner }
        end
        -- Model only: the shown row of an element.
        function box:Row(index)
            local row = pool[index - offset]
            if row and row:IsShown() then return row end
        end
        -- The bar's arrows are buttons too.
        -- They act on mouse down, through a callback.
        bar.Back = Button(bar, left + width, bottom + height - 12, 12, 12)
        bar.Forward = Button(bar, left + width, bottom, 12, 12)
        bar.Back:SetScript("OnMouseDown", function() Log("bar back") end)
        bar.Forward:SetScript("OnMouseDown", function() Log("bar forward") end)
        return box
    end

    -- A list row: hover and selection share one background, and an update takes
    -- the hover from the real mouse.
    local function ListRow(select)
        return function(row)
            row.Toggle = row:CreateTexture()
            row.Label = { GetText = function() return row.node.text end }
            row.Note = { GetText = function() return row.node.note end }
            local function Draw() row.look = row.selected and "active" or (row.hovered and "hover" or nil) end
            row.draw = Draw
            row:SetScript("OnClick", function() select(row.elementData) end)
            row:SetScript("OnEnter", function()
                row.hovered = true
                Draw()
            end)
            row:SetScript("OnLeave", function()
                row.hovered = false
                Draw()
            end)
        end
    end

    -- A details row holds at most one of each control and reuses them.
    local function DetailsRow(row)
        row.caption = row:CreateFontString()
        row.step = Hovering(Button(row, 0, 0, 1, 1, function() row.data.onClick() end), "")
        row.map = Button(row, 0, 0, 1, 1, function() row.data.onShowMap() end)
        row.ShowMap = row.map
        row.part = CreateFrame("Frame", nil, row)
        row.part.Button = CreateFrame("Frame", nil, row.part)
        row.part.ShowMap = Button(row.part.Button, 0, 0, 1, 1, function() row.data.entityMap() end)
        row.tiles = {}
        for side = 1, 2 do
            row.tiles[side] = Button(row, 0, 0, 1, 1, function() row.data.tiles[side]() end)
        end
    end
    local function UpdateDetails(row, data)
        row.data = data
        row.caption:SetText(data.text)
        local left, bottom, width, height = row.left, row.bottom, row.width, row.height
        -- A row without a link does not take the mouse.
        row.step:EnableMouse(data.onClick ~= nil)
        row.step.label = data.text
        row.map:SetShown(data.onShowMap ~= nil)
        row.part:SetRect(left, bottom, width, height)
        row.part.Button:SetRect(left, bottom, width, height)
        row.part.ShowMap:SetRect(left + width - 90, bottom, 90, height)
        row.part.ShowMap:SetShown(data.entityMap ~= nil)
        if data.nested then
            -- As in Questie's rows about a quest giver: a small button at the
            -- top right, inside the one that fills the row.
            row.step:SetRect(left, bottom, width, height)
            row.map:SetRect(left + width - 90, bottom + height / 2, 90, height / 2)
        else
            row.step:SetRect(left, bottom, width - (data.onShowMap and 90 or 0), height)
            row.map:SetRect(left + width - 90, bottom, 90, height)
        end
        -- Two tiles beside each other, or in a narrow row one above the other.
        for side, tile in ipairs(row.tiles) do
            tile:SetShown(data.tiles ~= nil and data.tiles[side] ~= nil)
            if data.stacked then
                tile:SetRect(left, bottom + (2 - side) * height / 2, width, height / 2)
            else
                tile:SetRect(left + (side - 1) * width / 2, bottom, width / 2, height)
            end
        end
    end

    -- A list with headers over the data of one page: { text, header, open,
    -- quest, source }.
    local function Tree(parent, page)
        local rows = {}
        local function Visible()
            rows = {}
            local open = true
            for _, node in ipairs(page.nodes) do
                if node.header then
                    open = node.open
                    rows[#rows + 1] = node
                elseif open then
                    rows[#rows + 1] = node
                end
            end
        end
        local box
        box = ScrollBox(parent, 14, 26, Half() - 26, J.height - 144, 20, "list", ListRow(function(index)
            local node = rows[index]
            if node.header then
                node.open = not node.open
                Visible()
                box:SetRows(#rows)
            elseif node.source then
                page.onSource(node.source)
            else
                page.selected = node
                box:ReinitializeFrames()
                page.onSelect(node)
            end
        end), function(row, index)
            local node = rows[index]
            row.node, row.text = node, node.text
            row.fillTooltip = not (node.header or node.source or node.overview) and function()
                J.modules.JourneyLinks.FillTooltip(node.kind or "quest", node.quest)
            end or nil
            row.selected = node == page.selected
            row.isSelected = row.selected
            row.Toggle:SetShown(node.header and true or false)
            row.hovered = row:IsMouseMotionFocus()
            row.draw()
        end)
        function box:Refresh()
            Visible()
            box:SetRows(#rows)
        end
        return box
    end

    local function Details(parent)
        local left, height = 12 + Half(), J.height - 114 - 22
        local frame = Frame(parent, left, 22, Half(), height)
        local box = ScrollBox(frame, left + 4, 56, Half() - 26, height - 38, 48, "details", DetailsRow, UpdateDetails)
        local footer = Frame(frame, left, 22, Half(), 30)
        footer.buttons = {}
        for index = 1, 2 do
            footer.buttons[index] = Hovering(Button(footer, left + (index - 1) * 130 + 8, 28, 120, 22, function()
                Log("footer " .. index)
            end), "footer " .. index)
        end
        box.footer = footer
        return box
    end

    -- A frame that its anchors place, as the client does. "place" sets the
    -- rectangle once the "count" anchors are there.
    local function Anchored(frame, count, place)
        local points = {}
        frame.anchorings = 0
        function frame:GetNumPoints() return #points end
        function frame:GetPoint(index) return unpack(points[index]) end
        function frame:SetPoint(name, to, relative, x, y)
            local at = #points + 1
            for index, point in ipairs(points) do
                if point[1] == name then at = index end
            end
            points[at] = { name, to, relative, x, y }
            self.anchorings = self.anchorings + 1
            if #points == count then place(self, points) end
        end
        function frame:Reflow() place(self, points) end
    end

    -- Zone tabs: one for where the player is, more that can be closed, and the
    -- plus, which shows the overview.
    local function TabBar(parent, page)
        local bar = Frame(parent, 0, 0, 0, 1)
        bar.buttons = {}
        local plusTab = Frame(bar, x, y, 44, 37)
        plusTab.click = false
        bar.plus = Hovering(Button(plusTab, x, y, 44, 37, function() page.Show("overview") end), "plus")
        plusTab.Plus = bar.plus
        function bar.Update()
            local x, y, room = bar.left, bar.bottom, bar.width
            -- Long names are cut when the tabs do not fit.
            local wide = math.min(120, math.floor((room - 44) / #page.tabs) - 2)
            for index, name in ipairs(page.tabs) do
                local button = bar.buttons[index]
                if not button then
                    button = Hovering(Button(bar, 0, 0, 1, 1, function() page.Show(bar.buttons[index].name) end), "")
                    button.close = Hovering(Button(button, 0, 0, 1, 1, function()
                        table.remove(page.tabs, index)
                        if page.shown == bar.buttons[index].name then page.Show(page.tabs[1]) else bar.Update() end
                    end), "close")
                    button.Close = button.close
                    bar.buttons[index] = button
                end
                local left = x + (index - 1) * (wide + 2)
                button.name, button.label = name, name
                button.tab = { isSelected = page.shown == name }
                button:SetRect(left, y, wide, page.shown == name and 37 or 34)
                button:Show()
                button.close:SetRect(left + wide - 24, y + 12, 15, 15)
                button.close:SetShown(index > 1)
            end
            for index = #page.tabs + 1, #bar.buttons do bar.buttons[index]:Hide() end
            plusTab:SetRect(x + #page.tabs * (wide + 2), y, 44, 37)
            bar.plus:SetRect(x + #page.tabs * (wide + 2), y, 44, 37)
        end
        Anchored(bar, 2, function(_, points)
            local left, right = parent.left + points[1][4], parent:GetRight() + points[2][4]
            bar:SetRect(left, parent:GetTop() + points[1][5], right - left, 1)
            -- OnSizeChanged lays the tabs out again.
            if page.tabs and page.zones then bar.Update() end
        end)
        bar:SetPoint("BOTTOMLEFT", parent, "TOPLEFT", 194, 1)
        bar:SetPoint("BOTTOMRIGHT", parent, "TOPRIGHT", -16, 1)
        return bar
    end

    local function QuestNodes(prefix, count)
        local nodes = { { header = true, open = true, text = prefix .. " header" } }
        for index = 1, count do
            nodes[#nodes + 1] = { text = prefix .. " " .. index, quest = index }
        end
        return nodes
    end

    -- What the details of a quest show: links, one of them with a map.
    local function QuestRows(page, node)
        local rows = { {}, { text = "giver", onClick = function() page.Open("giver") end },
            { text = "status", onShowMap = not node.noMap and function() J.map(node) end or nil },
            {}, { text = "chain", onClick = function() page.Open("chain") end } }
        for index = 6, node.long or 5 do rows[index] = {} end
        if node.long then rows[node.long] = { text = "ender", entityMap = function() J.map("ender") end } end
        return rows
    end

    local function QuestsPage(canvas)
        local page = { tabs = { "here", "Westfall" }, shown = "here", back = {},
            nodes = QuestNodes("here", 100), zones = { here = false } }
        J.quests = page
        page.search = EditBox(canvas, 0, 0, 120, 22)
        page.search.clearButton = Button(page.search, 0, 0, 17, 17,
            function() page.search.text = "" end)
        page.search.clearButton:Hide()
        Anchored(page.search, 1, function(search, points)
            local left, bottom = canvas.left + points[1][4], canvas:GetTop() + points[1][5] - 11
            search:SetRect(left, bottom, 120, 22)
            search.clearButton:SetRect(left + 100, bottom + 2.5, 17, 17)
        end)
        page.search:SetPoint("LEFT", canvas, "TOPLEFT", 56, 19)
        -- Model only: what typing does. Results take the list's place.
        -- "count" is how many quests match; without it, three.
        function page.Type(text, count)
            page.search.text = text
            page.search.clearButton:Show()
            -- Without a match there is not even a header.
            page.nodes = count == 0 and {} or QuestNodes(text, count or 3)
            page.tree:Refresh()
        end
        page.bar = TabBar(canvas, page)
        page.backButton = Hovering(Button(canvas, 8, J.height - 106, 24, 24, function()
            page.Select(table.remove(page.back))
        end), "back")
        page.forwardButton = Button(canvas, 30, J.height - 106, 24, 24, function() Log("forward") end)
        local divider = Button(canvas, 6 + Half(), 22, 10, J.height - 136, nil)
        divider:SetScript("OnMouseDown", function() Log("divider") end)
        page.listFrame = Frame(canvas, 10, 22, Half(), J.height - 136)
        page.tree = Tree(page.listFrame, page)
        page.categoriesFrame = Frame(canvas, 10, 22, Half(), J.height - 136)
        page.categories = ScrollBox(page.categoriesFrame, 14, 26, Half() - 26, J.height - 144, 48, "details", DetailsRow,
            UpdateDetails)
        page.details = Details(canvas)

        function page.Update()
            page.backButton:SetEnabled(#page.back > 0)
            page.forwardButton:SetEnabled(false)
            page.bar.Update()
        end
        function page.Select(shown)
            page.current = shown
            page.details:SetRows(shown.node and QuestRows(page, shown.node) or shown.rows)
            page.details.footer:SetShown(shown.node ~= nil)
            page.Update()
        end
        -- A link: what was shown can be gone back to.
        function page.Open(name)
            page.back[#page.back + 1] = page.current
            page.selected = nil
            page.tree:ReinitializeFrames()
            page.Select({ name = name, rows = { { text = name .. " link", onClick = function() Log(name) end } } })
        end
        function page.onSelect(node)
            -- Questie builds the details anew, also for the selected quest.
            J.shown = (J.shown or 0) + 1
            if page.current and page.current.node ~= node then page.back[#page.back + 1] = page.current end
            page.Select({ node = node })
        end
        function page.onSource(source) page.Show(source) end
        -- Questie fills a list from a thread, a frame or more after showing it.
        -- "J.slow" is how many; without it the rows are there at once.
        local function Fill()
            local left = J.slow
            if not left then return page.tree:Refresh() end
            page.tree:SetRows(0)
            local function Wait()
                left = left - 1
                if left > 0 then C_Timer.After(0, Wait) else page.tree:Refresh() end
            end
            C_Timer.After(0, Wait)
        end
        function page.Show(name)
            local overview = name == "overview"
            page.shown = name
            page.bar.Update()
            page.listFrame:SetShown(not overview)
            page.categories:SetShown(overview)
            if overview then
                local tiles, rows = {}, {}
                for index = 1, 30 do
                    rows[index] = { tiles = { function() page.Show("zone" .. index) end,
                        function() page.Show("group" .. index) end } }
                end
                page.categories:SetRows(rows)
                page.details:SetRows(tiles)
                page.details.footer:Hide()
                page.current = nil
            else
                local listed
                for _, tab in ipairs(page.tabs) do listed = listed or tab == name end
                if not listed then page.tabs[#page.tabs + 1] = name end
                page.zones[name] = page.zones[name] or (name == "here" and page.nodes) or QuestNodes(name, 5)
                page.nodes = page.zones[name]
                Fill()
                page.details:SetRows({})
                page.details.footer:Hide()
                page.current = nil
            end
            page.Update()
        end
        page.zones.here = page.nodes
        page.Show("here")
        return page
    end

    -- History's filter: a dropdown whose generator lists the choices only while
    -- the menu opens or is open.
    local function Picker(canvas, choices, onPick)
        -- The game's intrinsic dropdown is a Button with a mixin.
        local picker = CreateFrame("Button", nil, canvas)
        picker:SetRect(12, J.height - 106, 180, 22)
        picker.click = true
        picker.menuGenerator = function(_, root)
            if picker.isOpening or picker:IsMenuOpen() then
                root:SetScrollMode(480)
                for _, choice in ipairs(choices) do
                    root:CreateButton(choice, function() onPick(choice) end)
                end
            end
        end
        function picker:IsMenuOpen() return self.menu ~= nil end
        function picker:SetupMenu(generator) self.menuGenerator = generator end
        -- What the mouse does; opening the game's menu is not for addon code.
        picker:SetScript("OnMouseDown", function() error("addon code opened a game menu") end)
        return picker
    end

    local function NoteWindow()
        local note = Frame(UIParent, 290, 200, 420, 440, "QuestieJourneyNoteFrame")
        note:Hide()
        note.layoutType = "PortraitFrameTemplate"
        note.CloseButton = Button(note, 686, 616, 24, 24, function() note:Hide() end)
        note.canvasContainer = Frame(note, 300, 210, 400, 400)
        note.titleBox = EditBox(note.canvasContainer, 318, 538, 370, 22)
        note.container = Button(note.canvasContainer, 314, 264, 374, 250, function() note.messageBox:SetFocus() end)
        -- As in Questie's window and the game's ScrollingEditBoxTemplate: a scroll
        -- box that is no list, around the message, in a frame of its own, with the
        -- bar beside that frame.
        local message = Frame(note.container, 314, 264, 374, 250)
        local scroll = Frame(message, 314, 264, 374, 250)
        note.scrollBox, note.bar = scroll, ScrollBar(note.container, 676, 264, 250)
        note.bar:Show()
        -- Model only: whether the message is longer than its box.
        function note.Fit(fits)
            note.fits = fits
            note.bar:SetShown(not fits)
        end
        local position = 0
        scroll.SetScrollPercentage = function(_, value) position = value end
        scroll.GetScrollPercentage = function() return position end
        scroll.HasScrollableExtent = function() return not note.fits end
        scroll.GetDerivedScrollRange = function() return 600 end
        note.messageBox = EditBox(scroll, 324, 270, 350, 230)
        note.dragBar = Frame(note, 340, 616, 340, 28)
        note.add = Button(note.canvasContainer, 492, 214, 200, 30, function()
            if note.titleBox:GetText() == "" or note.messageBox:GetText() == "" then return end
            J.history.Add(note.titleBox:GetText())
            note.titleBox:SetText("")
            note.messageBox:SetText("")
            note:Hide()
        end)
        function note.titleBox:GetText() return self.text or "" end
        function note.messageBox:GetText() return self.text or "" end
        return note
    end

    -- The question handles a B of its own as well; the module's B reaches the
    -- same button.
    local function Question(onAccept)
        local popup = Frame(UIParent, 340, 400, 320, 120)
        popup:Hide()
        popup.Button1 = Button(popup, 390, 414, 100, 22, function()
            popup:Hide()
            onAccept()
        end)
        popup.Button2 = Button(popup, 510, 414, 100, 22, function() popup:Hide() end)
        return popup
    end

    local function HistoryPage(canvas)
        local page = { nodes = {}, filter = "Everything" }
        J.history = page
        page.picker = Picker(canvas, { "Everything", "Quests", "Level ups", "Notes" }, function(choice)
            page.filter = choice
            -- Questie writes the choice on the dropdown.
            page.picker.text = choice
            page.Update()
        end)
        page.noteButton = Button(canvas, J.width - 234, J.height - 103, 220, 26, function()
            J.note = J.note or NoteWindow()
            J.note:SetShown(not J.note:IsShown())
            if J.note:IsShown() then J.note.titleBox:SetFocus() end
        end)
        page.listFrame = Frame(canvas, 10, 22, Half(), J.height - 136)
        page.tree = Tree(page.listFrame, page)
        page.details = Details(canvas)
        page.all = {}
        function page.Update()
            page.nodes = {}
            for _, node in ipairs(page.all) do
                if page.filter == "Everything" or page.filter == node.kind then page.nodes[#page.nodes + 1] = node end
            end
            page.tree:Refresh()
        end
        function page.Add(title)
            page.all[#page.all + 1] = { text = title, kind = "Notes" }
            page.Update()
        end
        function page.onSelect(node)
            page.details:SetRows({ {}, { text = "delete", onClick = function()
                J.question = J.question or Question(function() J.accept() end)
                J.accept = function()
                    for index, other in ipairs(page.all) do
                        if other == node then table.remove(page.all, index) break end
                    end
                    page.details:SetRows({})
                    page.Update()
                end
                J.question:Show()
            end } })
            page.details.footer:Hide()
        end
        page.details:SetRows({})
        page.details.footer:Hide()
        return page
    end

    -- The modules of Questie that the addon may ask for.
    J.modules = {
        JourneyLinks = { FillTooltip = function(kind) GameTooltip:SetText(kind) end },
        QuestiePopup = { FindVisible = function(key)
            assert(key == "QUESTIE_DELETE_NOTE_CONFIRM", key)
            return J.question and J.question:IsShown() and J.question or nil
        end },
        JourneyWindow = { ShowAgain = function()
            J.shownAgain = (J.shownAgain or 0) + 1
            QuestieJourneyFrame:Show()
        end },
    }

    -- Creates the window as Questie does at its first opening, on the tab, or
    -- shows it again. "without" leaves a part out: a side tab's name, "list" or
    -- "details".
    function J.Open(tab, without)
        local window = QuestieJourneyFrame
        if window then
            if tab then J.Select(tab) end
            window:Show()
            return window
        end
        local W, H = J.width, J.height
        window = Frame(UIParent, 0, 0, W, H, "QuestieJourneyFrame")
        window.layoutType = "PortraitFrameTemplate"
        window:Hide()
        J.window = window
        window.CloseButton = Button(window, W - 24, H - 23, 24, 24, function() window:Hide() end)
        window.dragBar = Frame(window, 55, H - 28, W - 85, 28)
        window.dragBar.button = Button(window.dragBar, 400, H - 25, 20, 20, function() Log("drag bar") end)
        window.resizeGrip = Button(window, W - 19, 3, 16, 16, function() Log("grip") end)
        window.canvasContainer = Frame(window, 10, 10, W - 20, H - 40)
        local canvases, sides = {}, {}
        -- A drag of the resize grip: what is anchored to the window follows.
        function J.Resize(width)
            J.width = width
            window:SetRect(0, 0, width, J.height)
            window.canvasContainer:SetRect(10, 10, width - 20, J.height - 40)
            for _, canvas in pairs(canvases) do canvas:SetRect(Canvas()) end
            J.quests.search:Reflow()
            J.quests.bar:Reflow()
        end
        function J.Select(key)
            J.selectedTab = key
            if not canvases[key] then
                canvases[key] = Frame(window.canvasContainer, Canvas())
                local page = key == "history" and HistoryPage(canvases[key]) or QuestsPage(canvases[key])
                if without == "list" then page.listFrame:Hide() end
                if without == "details" then page.details:Hide() end
            end
            for name, canvas in pairs(canvases) do canvas:SetShown(name == key) end
            for name, button in pairs(sides) do
                if name ~= "settings" and button.parent.Selected then button.parent.Selected:SetShown(name == key) end
            end
        end
        local function SideTab(name, left, top, onClick)
            if without == name then return end
            local bottom = H - top - 60
            local tab = Frame(window, left, bottom, 55, 60, "QuestieJourneyFrame_Tab_" .. name)
            if without ~= "selected" then
                tab.Selected = tab:CreateTexture()
                tab.Selected:Hide()
            end
            sides[name] = Hovering(Button(tab, left + (name == "settings" and 4.5 or 0.5), bottom + 4, 50, 50, onClick,
                "QuestieJourneyFrame_Tab_" .. name .. "_Button"), name)
        end
        J.sides = sides
        SideTab("quests", W - 1, 35, function() J.Select("quests") end)
        SideTab("history", W - 1, 95, function() J.Select("history") end)
        SideTab("settings", -54, 95, function()
            window:Hide()
            Log("settings")
        end)
        window:Show()
        J.Select(tab or "quests")
        return window
    end
    return J
end
