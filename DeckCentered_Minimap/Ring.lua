-- Draws the ring around the minimap. tools/ring-art.lua reads the measures.
local ADDON_NAME, ns = ...

-- In the minimap's units while it is 198 wide: the band lies just outside the
-- rim of the frame art (its size comes from the game's atlas), with a dark edge
-- on both sides.
local MAP_WIDTH = 198
local INNER, EDGE, BAND = 108, 1, 3
-- The widths of the pictures, in units and in pixels.
local SPAN, ART_SIZE = 230, 512
local GLOW_SIZE, GLOW_ART = 14, 64

local ART = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Art\\"
local RING, GLOW = ART .. "xp-ring.tga", ART .. "xp-glow.tga"
-- Radial offsets count from the bottom, clockwise.
local TOP = 0.5
local TRACK = { 0.08, 0.07, 0.05, 0.85 }
local FILL = { 1, 0.76, 0.18, 1 }
local RESTED = { 1, 0.92, 0.66, 0.55 }
local SWEEP = { 1, 0.82, 0.35, 1 }
-- Seconds.
local SLIDE, FLASH_FADE = 0.6, 0.4
local SWEEP_TIME, SWEEP_FADE = 0.8, 0.3
local STEADY = 0.6

-- Whether the client can draw a radial status bar from our picture. The
-- methods exist only on objects, so this asks an unused one.
local function CanDraw()
    if not (Minimap and Enum and Enum.StatusBarRenderMode and Enum.StatusBarRenderMode.Radial) then
        return false
    end
    local probe = CreateFrame("StatusBar")
    probe:Hide()
    if not (probe.SetRenderMode and probe:SetStatusBarTexture(RING)) then return false end
    local texture = probe:GetStatusBarTexture()
    return texture ~= nil and texture.SetRadialProgressBarStartOffset ~= nil
end

-- The hidden ring as a child of the minimap, or nil when it cannot be drawn.
function ns.CreateRing()
    if not CanDraw() then return nil end

    local frame = CreateFrame("Frame", nil, Minimap)
    frame:Hide()
    frame:SetPoint("CENTER", Minimap, "CENTER", 0, 0)
    -- Below the frame art, the compass pointer and the minimap's buttons.
    frame:SetFrameStrata("BACKGROUND")
    frame:SetFrameLevel(1)

    local track = frame:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints(frame)
    track:SetTexture(RING)
    track:SetVertexColor(unpack(TRACK))

    local function Bar(level, color)
        local bar = CreateFrame("StatusBar", nil, frame)
        bar:SetAllPoints(frame)
        bar:SetFrameLevel(level)
        bar:SetStatusBarTexture(RING)
        bar:SetRenderMode(Enum.StatusBarRenderMode.Radial)
        bar:GetStatusBarTexture():SetRadialProgressBarStartOffset(TOP)
        bar:SetStatusBarColor(unpack(color))
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(0)
        return bar
    end
    local rested = Bar(2, RESTED)
    local fill = Bar(3, FILL)
    local sweep = Bar(4, SWEEP)
    sweep:GetStatusBarTexture():SetBlendMode("ADD")
    sweep:Hide()

    local tip = CreateFrame("Frame", nil, frame)
    tip:SetAllPoints(frame)
    tip:SetFrameLevel(5)
    local glow = tip:CreateTexture(nil, "OVERLAY")
    glow:SetTexture(GLOW)
    glow:SetBlendMode("ADD")
    glow:SetVertexColor(1, 0.9, 0.55)

    local ring = { frame = frame }
    local shown, target, flash, scale = 0, 0, 0, 1
    local slide, run -- the running slide and sweep

    local function Draw(share)
        shown = share
        fill:SetValue(share)
        local radius = (INNER + EDGE + BAND / 2) * scale
        local angle = share * 2 * math.pi
        glow:ClearAllPoints()
        glow:SetPoint("CENTER", frame, "CENTER", radius * math.sin(angle), radius * math.cos(angle))
        local size = GLOW_SIZE * scale * (1 + 0.5 * flash)
        glow:SetSize(size, size)
        glow:SetAlpha(STEADY + (1 - STEADY) * flash)
        glow:SetShown(share > 0)
    end

    local function Resize()
        scale = Minimap:GetWidth() / MAP_WIDTH
        frame:SetSize(SPAN * scale, SPAN * scale)
        Draw(shown)
    end

    local function OnUpdate(_, elapsed)
        if slide then
            slide.time = slide.time + elapsed
            local left = 1 - math.min(slide.time / SLIDE, 1)
            flash = slide.time < SLIDE and 1 or math.max(0, 1 - (slide.time - SLIDE) / FLASH_FADE)
            Draw(target - (target - slide.from) * left * left)
            if slide.time >= SLIDE + FLASH_FADE then slide = nil end
        end
        if run then
            run = run + elapsed
            sweep:SetValue(math.min(run / SWEEP_TIME, 1))
            sweep:SetAlpha(math.max(0, math.min(1, 1 - (run - SWEEP_TIME) / SWEEP_FADE)))
            if run >= SWEEP_TIME + SWEEP_FADE then
                run = nil
                sweep:Hide()
            end
        end
        if not (slide or run) then frame:SetScript("OnUpdate", nil) end
    end

    -- Ends every motion at its goal.
    local function Finish()
        slide, run, flash = nil, nil, 0
        sweep:Hide()
        frame:SetScript("OnUpdate", nil)
        Draw(target)
    end

    function ring.Fill(share)
        slide, flash, target = nil, 0, share
        Draw(share)
    end

    -- Slides to "share", from "from" or from where the fill is.
    function ring.Slide(share, from)
        slide, target, flash = { time = 0, from = from or shown }, share, 1
        Draw(slide.from)
        frame:SetScript("OnUpdate", OnUpdate)
    end

    function ring.Sweep()
        run = 0
        sweep:SetValue(0)
        sweep:SetAlpha(1)
        sweep:Show()
        frame:SetScript("OnUpdate", OnUpdate)
    end

    -- Where the rested stretch ends, counted from the top; 0 for none.
    function ring.Rested(share)
        rested:SetValue(share)
    end

    frame:SetScript("OnHide", Finish)
    Minimap:HookScript("OnSizeChanged", Resize)
    Resize()
    return ring
end
