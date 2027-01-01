local _, ns = ...

-- Adapted from ImprovedForever_Immersion 0.16.1 Tooltip.lua: Read, Lines,
-- UnitToken, Portrait and LevelInfo (markg; see IMPROVEDFOREVER-MIT.txt).
local function Read(fs)
    if not fs then return nil end
    local text = fs:GetText()
    if issecretvalue(text) then error("Restricted tooltip text") end
    if not text or text == "" then return nil end
    if text:find("|[aAtThH]") then error("Unsupported tooltip markup") end
    local r, g, b = fs:GetTextColor()
    if issecretvalue(r) or issecretvalue(g) or issecretvalue(b) then
        error("Restricted tooltip color")
    end
    return { text = text, r = r, g = g, b = b }
end

local function Snapshot(tip, data)
    local kind = data.type
    if issecretvalue(kind) or (kind ~= Enum.TooltipDataType.Unit and kind ~= Enum.TooltipDataType.Object) then
        return
    end
    local loot = data.worldLootObjectInventoryType
    if issecretvalue(loot) or loot then return end

    local unit, level
    if kind == Enum.TooltipDataType.Unit then
        local guid = data.guid
        if issecretvalue(guid) then return end
        local token = guid and UnitTokenFromGUID(guid)
        if not issecretvalue(token) and type(token) == "string" then
            local exists = UnitExists(token)
            if not issecretvalue(exists) and exists then
                unit = token
                local value = UnitLevel(unit)
                if not issecretvalue(value) and type(value) == "number" and value > 0 then
                    level = tostring(value)
                end
            end
        end
    end

    local levelRow
    local types = Enum.TooltipDataLineType
    for _, line in ipairs(data.lines) do
        local lineType = line.type
        if issecretvalue(lineType) then return end
        -- Native rules can insert non-text regions for these lines.
        if lineType == types.NestedBlock or lineType == types.Separator then return end
        if kind == Enum.TooltipDataType.Object and lineType ~= types.None and lineType ~= types.Blank
            and lineType ~= types.ErrorLine and lineType ~= types.DisabledLine
            and lineType ~= types.UsageRequirement then return end
        if lineType == types.UnitLevel then
            levelRow = line.lineIndex
            if issecretvalue(levelRow) then return end
        end
    end

    local lines = {}
    local count = tip:NumLines()
    if issecretvalue(count) or count > 20 then return end
    for i = 1, count do
        local left = Read(_G["GameTooltipTextLeft" .. i])
        local right = Read(_G["GameTooltipTextRight" .. i])
        if i == 1 and not left then return end
        -- Strip only the level number and its localized prefix, never creature
        -- type or any other text on the native level row.
        if left and level and i == levelRow then
            local prefix = LEVEL and (LEVEL .. " " .. level)
            if prefix and left.text:sub(1, #prefix) == prefix then
                local rest = left.text:sub(#prefix + 1)
                if rest == "" or rest:match("^%s") then
                    left.text = rest:gsub("^%s+", "")
                    if left.text == "" then left = nil end
                end
            end
        end
        if left or right then lines[#lines + 1] = { left = left, right = right } end
    end
    if #lines > 0 then
        return { lines = lines, isUnit = kind == Enum.TooltipDataType.Unit, unit = unit, level = level }
    end
end

-- Adapted from ImprovedForever 0.21.6 Focus.lua:Fade. Only use an
-- addon-owned group; do not write base alpha or attach a group to GameTooltip.
local function Suppression(tip)
    local owner = CreateFrame("Frame")
    local group = owner:CreateAnimationGroup()
    local alpha = group:CreateAnimation("Alpha")
    if not alpha:SetTarget(tip) then return end
    alpha:SetFromAlpha(0)
    alpha:SetToAlpha(0)
    alpha:SetDuration(3600)
    group:SetLooping("REPEAT")
    return group
end

-- The card's own fade. Stopping it returns the panel to full opacity.
local function CardFade(panel)
    local group = panel:CreateAnimationGroup()
    local alpha = group:CreateAnimation("Alpha")
    alpha:SetFromAlpha(1)
    alpha:SetToAlpha(0)
    alpha:SetDuration(0.3)
    group:SetScript("OnFinished", function() panel:Hide() end)
    return group
end

function ns.StartWorldTooltip()
    local tip = GameTooltip
    if not (tip and tip.ProcessInfo and tip.ClearHandlerInfo and tip.GetPrimaryTooltipInfo) then return end
    local ok, fade = pcall(Suppression, tip)
    if not ok or not fade then return end
    local panel, Layout = ns.CreateCard()
    local cardFade = CardFade(panel)
    local current, dismissed

    local function Restore()
        if fade:IsPlaying() then fade:Stop() end
        if cardFade:IsPlaying() then cardFade:Stop() end
        panel:Hide()
    end
    local function Clear()
        -- The game clears before it fades: remember a presented card for FadeOut.
        if current and panel:IsShown() then dismissed = GetTime() end
        current = nil
        Restore()
    end
    local function Drop()
        Clear()
        dismissed = nil
    end
    -- Hiding clears too (GameTooltip_OnHide calls ClearHandlerInfo); that is not a reuse.
    local function Cleared()
        if cardFade:IsPlaying() and not tip:IsShown() then return end
        Clear()
    end
    local function Replace()
        if not (DeckTooltipDB.enabled and current and not tip:IsForbidden() and tip:IsShown()) then return end
        if tip:GetPrimaryTooltipInfo() ~= current then return end
        local snapshot = Snapshot(tip, current.tooltipData)
        if not snapshot or not Layout(snapshot, DeckTooltipDB.placement) then return end
        -- Show only after layout succeeds; Play can still be refused by the client.
        panel:Show()
        fade:Play()
        return fade:IsPlaying()
    end
    function ns.RefreshWorldCard()
        Restore()
        local rendered, replaced = pcall(Replace)
        if not rendered or not replaced then Restore() end
    end

    -- Forever 71619 (wow-ui-source 2b3f093): SetWorldCursor and TooltipDataHandler's rebuild both
    -- call ProcessInfo; dismissal calls SetOwner, then ClearHandlerInfo and FadeOut, or hides
    -- the frame. Also release before a ClearLines/SetOwner-based UI tooltip takes over.
    tip:HookScript("OnHide", function()
        -- The native fade ended first: release it and let the card finish its own.
        if cardFade:IsPlaying() then
            if fade:IsPlaying() then fade:Stop() end
        else
            Drop()
        end
    end)
    tip:HookScript("OnTooltipCleared", Cleared)
    hooksecurefunc(tip, "SetOwner", Clear)
    hooksecurefunc(tip, "ClearHandlerInfo", Cleared)
    if tip.FadeOut then
        -- Unit frames call FadeOut too: only a card cleared in this frame may fade.
        hooksecurefunc(tip, "FadeOut", function()
            local recent = dismissed == GetTime()
            dismissed = nil
            if not recent or tip:GetPrimaryTooltipInfo() then return end
            panel:Show()
            fade:Play()
            cardFade:Play()
            if not (fade:IsPlaying() and cardFade:IsPlaying()) then Restore() end
        end)
    end
    hooksecurefunc(tip, "ProcessInfo", function(_, info)
        Drop()
        if issecretvalue(info) or not info then return end
        local read, isWorld = pcall(function()
            local getter = info.getterName
            return not issecretvalue(getter) and getter == "GetWorldCursor"
                and tip:GetPrimaryTooltipInfo() == info
        end)
        if read and isWorld then
            current = info
            ns.RefreshWorldCard()
        end
    end)
end
