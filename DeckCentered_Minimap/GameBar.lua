-- Hides the game's experience bar while the ring is on screen. Relies on the
-- insides of Forever 1.60.1's tracking bar containers: their alpha belongs to
-- the game's animations, so only parts of them change, and every value goes
-- back to what was found. A fade in ends by writing its final alpha on every
-- part, so the parts are hidden again after it.
local _, ns = ...

local function Parts(container, experience)
    if not container then return false end
    if not (container.bars and container.BarFrameTexture and container.HorizontalDividersPool
        and container.HorizontalDividersPool.EnumerateActive and container.ApplyPendingBarToShow
        and container.UpdateDividers and container.shownBarIndex
        and container.FadeInAnimation and container.FadeInAnimation.HookScript) then
        return false
    end
    local bar = container.bars[experience]
    return bar ~= nil and bar.ExhaustionTick ~= nil
end

-- Nothing is touched when a part is missing.
function ns.StartGameBar(ring)
    local experience = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
        and StatusTrackingBarInfo.BarsEnum.Experience
    local containers = { MainStatusTrackingBarContainer, SecondaryStatusTrackingBarContainer }
    if not (experience and EventRegistry and hooksecurefunc and Parts(containers[1], experience)
        and Parts(containers[2], experience)) then
        return
    end

    local editing = false
    local alphas = {} -- what each hidden region had
    local inputs = {} -- what each frame without mouse input had

    local function SetInput(frame, off)
        local had = inputs[frame]
        if off == (had ~= nil) then return end
        -- A protected frame keeps its mouse input until the fight ends.
        if InCombatLockdown() then
            local protected = frame:IsProtected()
            if issecretvalue(protected) or protected then return end
        end
        if off then
            inputs[frame] = { frame:IsMouseClickEnabled(), frame:IsMouseMotionEnabled() }
            frame:SetMouseClickEnabled(false)
            frame:SetMouseMotionEnabled(false)
        else
            inputs[frame] = nil
            frame:SetMouseClickEnabled(had[1])
            frame:SetMouseMotionEnabled(had[2])
        end
    end

    local function Apply()
        local hide = ring:IsVisible() and not editing
        local unseen = {}
        for _, container in ipairs(containers) do
            local bar = container.bars[experience]
            if hide then unseen[bar] = true end
            -- The frame and tick marks only while experience is what they frame.
            if hide and container.shownBarIndex == experience then
                unseen[container.BarFrameTexture] = true
                -- Made by Blizzard's UpdateDividers, not declared in XML.
                ---@diagnostic disable-next-line: undefined-field
                for divider in container.HorizontalDividersPool:EnumerateActive() do unseen[divider] = true end
            end
            SetInput(bar, hide)
            SetInput(bar.ExhaustionTick, hide)
        end
        for region, alpha in pairs(alphas) do
            if not unseen[region] then
                region:SetAlpha(alpha)
                alphas[region] = nil
            end
        end
        for region in pairs(unseen) do
            -- Anything but our 0 is what the game has set since.
            local alpha = region:GetAlpha()
            if alphas[region] == nil or alpha > 0 then alphas[region] = alpha end
            region:SetAlpha(0)
        end
    end

    for _, container in ipairs(containers) do
        hooksecurefunc(container, "ApplyPendingBarToShow", Apply)
        hooksecurefunc(container, "UpdateDividers", Apply)
        container.FadeInAnimation:HookScript("OnFinished", Apply)
        container.FadeInAnimation:HookScript("OnStop", Apply)
    end
    ring:HookScript("OnShow", Apply)
    ring:HookScript("OnHide", Apply)
    EventRegistry:RegisterCallback("EditMode.Enter", function()
        editing = true
        Apply()
    end, ns)
    EventRegistry:RegisterCallback("EditMode.Exit", function()
        editing = false
        Apply()
    end, ns)

    local regen = CreateFrame("Frame")
    regen:RegisterEvent("PLAYER_REGEN_ENABLED")
    regen:SetScript("OnEvent", Apply)
    Apply()
end
