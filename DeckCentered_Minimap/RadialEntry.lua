-- An "Addons" entry on the game's gamepad radial, on the page of Calendar and
-- Clock, that opens the drawer's addons as a list. Relies on private state of Forever
-- 1.60.1's radial. It is drawn over a free place: an entry written into the
-- radial's own tables would taint the game's entries.
local _, ns = ...

local ICON = "Interface\\Icons\\INV_Misc_Gear_01"
local RELEASE_DISTANCE_SQ = 0.04
local DISABLED_ATLAS = "gamepad-radial-menu-disabled"  -- the radial's wedge under a disabled entry

function ns.StartRadialEntry()
    if not (EventRegistry and C_Timer and InputUtil and InputUtil.IsGamepadUIEnabled) then return end
    local observer = CreateFrame("Frame")
    local overlay, icon, label, art
    local wheel, selected, highlighted, closeHandler, closeTarget
    local drawnSegment, drawnCombat, layoutElapsed = nil, nil, 0
    observer:Hide()

    local function Clear()
        -- The game keeps its highlight when the page under the aim changes.
        if highlighted and wheel and wheel.currentIndex ~= 0 and wheel.SegmentList[wheel.currentIndex] == highlighted then
            wheel.SegmentHighlight:SetDesaturated(not highlighted:IsEnabled())
        end
        selected, highlighted, drawnSegment = nil, nil, nil
        if overlay then overlay:Hide() end
    end

    local function Eligible()
        local drawer = ns.DrawerButton()
        local menus = Menu and Menu.GetManager and Menu.GetManager()
        return DeckMinimapDB.drawerAccess and drawer and drawer:IsVisible() and InputUtil.IsGamepadUIEnabled()
            and not (menus and menus:IsAnyMenuOpen())
            and DeckCentered.CanUseList and DeckCentered:CanUseList()
    end

    local function Dismiss(radial)
        if not closeHandler then
            closeHandler = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
        end
        if closeTarget ~= radial then
            closeHandler:SetFrameRef("radial", radial)
            closeTarget = radial
        end
        -- Use the normal native OnHide path without writing a visibility attribute.
        closeHandler:Execute([[ self:GetFrameRef("radial"):Hide(true) ]])
    end

    local function Pick(radial)
        ---@diagnostic disable-next-line: undefined-field
        if radial:IsForbidden() or not radial.inputBindings
            or not (GamepadMode and GamepadMode.IsBindingGroupActive) then return end
        if pcall(Dismiss, radial) and not radial:IsShown() then
            C_Timer.After(0, function()
                ---@diagnostic disable-next-line: undefined-field
                local bindings = radial.inputBindings
                if not radial:IsShown() and not InCombatLockdown() and Eligible()
                    and not GamepadMode.IsBindingGroupActive(bindings) then
                    ns.OpenAddonList()
                end
            end)
        end
    end

    local function Draw(radial, segment, combat)
        if not overlay then
            overlay = CreateFrame("Frame", nil, UIParent)
            overlay:SetFrameStrata("FULLSCREEN_DIALOG")
            overlay:SetSize(38, 38)  -- the radial's plain icons
            icon = overlay:CreateTexture(nil, "ARTWORK")
            icon:SetAllPoints()
            icon:SetTexture(ICON)
            label = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            label:SetWidth(120)
            label:SetText("Addons")
            if C_Texture and C_Texture.GetAtlasInfo(DISABLED_ATLAS) then
                art = overlay:CreateTexture(nil, "BACKGROUND")
                art:SetAtlas(DISABLED_ATLAS, true)
            end
        end
        overlay:SetScale(segment:GetEffectiveScale() / UIParent:GetEffectiveScale())
        local x, y = segment:GetIconOffset("texture")
        overlay:ClearAllPoints()
        overlay:SetPoint("CENTER", segment, "CENTER", x, y)
        local labelX, labelY = segment:GetIconLabelAnchor()
        label:ClearAllPoints()
        label:SetPoint("CENTER", overlay, "CENTER", labelX, labelY)
        icon:SetDesaturated(combat)
        if art then
            -- Laid out as the radial's PositionDisabledHighlight does, where the
            -- radial has what that takes.
            local background = radial.Background
            local placed = combat and background and segment.GetSegmentRotationAndOffset
            if placed then
                local radians, artX, artY = segment:GetSegmentRotationAndOffset()
                art:ClearAllPoints()
                art:SetPoint("CENTER", background, "CENTER", artX, artY)
                art:SetRotation(radians)
            end
            art:SetShown(placed and true or false)
        end
        label:SetTextColor((combat and DISABLED_FONT_COLOR or NORMAL_FONT_COLOR):GetRGB())
        overlay:Show()
    end

    observer:SetScript("OnUpdate", function(_, elapsed)
        local radial = wheel
        if not radial or not radial:IsShown() or not Eligible() or radial.isCancelled then
            return Clear()
        end
        -- Private FrameXML layout, verified against Forever build 71619.
        local page = radial.mainMenuPages and radial.mainMenuPages[3]
        if not page or radial.currentPage ~= page or not page.buttons or not radial.SegmentList then
            return Clear()
        end
        local first, slot
        for i = 1, 8 do
            local segment = radial.SegmentList[i]
            if page.buttons[i] == nil and segment and segment.handler == nil
                and segment.GetIconOffset and segment.GetIconLabelAnchor then
                -- Questie Forever Gamepad uses the first empty slot.
                if first then slot = i else first = i end
            end
        end
        if not slot then return Clear() end

        local segment = radial.SegmentList[slot]
        -- Private GamepadRadial state, absent from the linter stubs.
        ---@diagnostic disable-next-line: undefined-field
        local index, distance = radial.currentIndex, radial.lastDistanceSq
        local combat = InCombatLockdown()
        if selected == segment and index == 0 and type(distance) == "number"
            and distance < RELEASE_DISTANCE_SQ then
            -- In combat the pick is dropped and the radial stays open.
            selected = nil
            if not combat then
                Clear()
                Pick(radial)
            end
            return
        end
        local aimed = index == slot and segment or nil
        -- Sample aim every frame for short flicks; refresh geometry less often.
        layoutElapsed = layoutElapsed + elapsed
        local redraw = drawnSegment ~= segment or drawnCombat ~= combat or layoutElapsed >= 0.1
        if redraw then
            Draw(radial, segment, combat)
            drawnSegment, drawnCombat, layoutElapsed = segment, combat, 0
        end
        if redraw or aimed ~= selected then
            overlay:SetAlpha(aimed and 1 or 0.8)
            -- The game greys its highlight over a place without an entry.
            if aimed and radial.SegmentHighlight then
                radial.SegmentHighlight:SetDesaturated(combat)
                highlighted = segment
            end
        end
        selected = aimed
    end)

    EventRegistry:RegisterCallback("Gamepad.ShowMainMenu", function()
        Clear()
        wheel = GamepadRadial
        if wheel then observer:Show() end
    end, observer)
    EventRegistry:RegisterCallback("Gamepad.HideMainMenu", function()
        observer:Hide()
        Clear()
        wheel = nil
    end, observer)
    observer:RegisterEvent("GAME_PAD_DISCONNECTED")
    observer:SetScript("OnEvent", function()
        observer:Hide()
        Clear()
    end)
end
