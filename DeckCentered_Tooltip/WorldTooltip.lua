local _, ns = ...

-- Places the game's own tooltip of a world unit or object. Only its anchors
-- change, after the game has set them; text, size, fade and every other tooltip
-- stay the game's.
--
-- Forever 71619 (wow-ui-source 2b3f093): SetWorldCursor anchors the tooltip (at
-- the default place, the cursor or the object) and then calls ProcessInfo with
-- the getter "GetWorldCursor"; TooltipDataHandler's rebuild calls it again. A
-- post-hook runs before the next frame is drawn, so the tooltip is never seen at
-- the game's place. On mouse-off the default anchor is set again, then the
-- tooltip fades.

-- The health bar hangs this far below the tooltip.
local BAR = 9

local function IsWorld(info)
    if issecretvalue(info) or not info then return false end
    local getter = info.getterName
    if issecretvalue(getter) or getter ~= "GetWorldCursor" then return false end
    local data = info.tooltipData
    local kind = data.type
    if issecretvalue(kind) or (kind ~= Enum.TooltipDataType.Unit and kind ~= Enum.TooltipDataType.Object) then
        return false
    end
    -- Loot lying in the world has an item's tooltip.
    local loot = data.worldLootObjectInventoryType
    return not issecretvalue(loot) and not loot
end

function ns.StartWorldTooltip()
    local tip = GameTooltip
    if not (tip and tip.ProcessInfo and tip.GetPrimaryTooltipInfo and tip.GetAnchorType
        and tip.SetAnchorType) then return end
    -- The game's anchoring while the tooltip is at ours, to give it back.
    local native
    local dismissed

    -- The anchor is a point of the screen, so that the tooltip keeps its place
    -- when its lines or size change.
    local function Place()
        local screenScale, scale = UIParent:GetEffectiveScale(), tip:GetEffectiveScale()
        if issecretvalue(screenScale) or issecretvalue(scale) then return end
        scale = scale / screenScale
        local placement = DeckCentered.ScreenPlacement.resolve(ns.placementDefaults, DeckTooltipDB.placement)
        local direction = assert(DeckCentered.ScreenPlacement.points[placement.anchor])
        local x, y = direction[1] * placement.x / scale, direction[2] * placement.y / scale
        if direction[2] == 1 then y = math.max(y, BAR) end
        if not native then
            local saved = { anchorType = tip:GetAnchorType() }
            for i = 1, tip:GetNumPoints() do saved[i] = { tip:GetPoint(i) } end
            native = saved
        end
        -- A tooltip at the cursor would follow it.
        if tip:GetAnchorType() ~= "ANCHOR_NONE" then tip:SetAnchorType("ANCHOR_NONE") end
        tip:ClearAllPoints()
        tip:SetPoint(placement.anchor, UIParent, placement.anchor, x, y)
        tip:SetClampedToScreen(true)
    end

    local function Restore()
        local saved = native
        if not saved then return end
        native = nil
        tip:ClearAllPoints()
        if saved.anchorType ~= "ANCHOR_NONE" then tip:SetAnchorType(saved.anchorType) end
        for _, point in ipairs(saved) do tip:SetPoint(unpack(point, 1, 5)) end
    end

    function ns.UpdateWorldTooltip()
        if tip:IsForbidden() then return end
        local read, world = pcall(function() return IsWorld(tip:GetPrimaryTooltipInfo()) end)
        if not (DeckTooltipDB.enabled and read and world and pcall(Place)) then pcall(Restore) end
    end

    hooksecurefunc(tip, "ProcessInfo", function()
        dismissed = nil
        ns.UpdateWorldTooltip()
    end)
    -- A new owner: the tooltip is the game's to anchor again.
    hooksecurefunc(tip, "SetOwner", function(_, owner, anchor)
        -- The world tooltip's dismissal gives it to UIParent once more.
        dismissed = native and owner == UIParent and GetTime() or nil
        -- The caller sets its own point next; ours must not stay beside it.
        if native and anchor == "ANCHOR_NONE" then pcall(tip.ClearAllPoints, tip) end
        native = nil
    end)
    if tip.FadeOut then
        -- Unit frames call FadeOut too: only a world tooltip dismissed in this
        -- frame moves back to where it was.
        hooksecurefunc(tip, "FadeOut", function()
            local recent = dismissed == GetTime()
            dismissed = nil
            if recent and DeckTooltipDB.enabled and not tip:IsForbidden() then pcall(Place) end
        end)
    end
end
