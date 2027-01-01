-- The glow the game draws around the window or menu that has the controller, on
-- a frame of our own: the game's FrameGlowTemplate, with its colour and opacity
-- settings, without joining the game's focus handling.
local _, ns = ...

-- By layout, the atlas the template takes for it. Looked up first: without it
-- there is no glow.
local ATLASES = {
    PortraitFrameTemplate = "gamepad-uiframemetal-largeportrait-focus",
    Dialog = "gamepad-uiframediamondmetal-focus-large",
    -- The game's menus, and so the controller list.
    MenuProxyTemplate = "gamepad-menuproxy-focus-prototype",
}
-- The template's colours for GamepadFocusStateColor. It applies them and the
-- opacity only when a setting changes, so a new glow reads them itself.
local COLORS = { { 1, 0.9, 0.4 }, { 0, 0, 0 }, { 0.3, 0.5, 1 } }
-- Below the window footer, also around a window that lies above it, and so
-- behind the list's background.
local TOP_LEVEL = 599

-- The template reads the layout from its parent once, so each layout gets a
-- holder of its own. Returns false if the client cannot draw it.
local function New(layout, atlas)
    if not C_Texture.GetAtlasInfo(atlas) then return false end
    local holder = CreateFrame("Frame", nil, UIParent)
    holder.layoutType = layout
    holder:Hide()
    local made, glow = pcall(CreateFrame, "Frame", nil, holder, "FrameGlowTemplate")
    if not made then return false end
    local color = COLORS[tonumber(C_CVar.GetCVar("GamepadFocusStateColor"))]
    if color then glow.GlowTexture:SetVertexColor(unpack(color)) end
    local alpha = tonumber(C_CVar.GetCVar("GamepadFocusStateOpacity"))
    if alpha then glow:SetAlpha(alpha) end
    holder.glow = glow
    return holder
end

-- Returns a function that puts the glow around a frame, or away without one.
-- The frame is only read. Called again, it follows a raised frame.
function ns.NewGlow()
    ---@type table<string, table|false>
    local holders = {}
    local shown, marked
    return function(frame)
        local holder ---@type table|false|nil
        if frame then
            local layout = frame.layoutType or "Dialog"
            local atlas = ATLASES[layout]
            if atlas then
                if holders[layout] == nil then holders[layout] = New(layout, atlas) end
                holder = holders[layout]
            end
        end
        if shown and shown ~= holder then shown:Hide() end
        if not frame or type(holder) ~= "table" then
            shown, marked = nil, nil
            return
        end
        if marked ~= frame then
            holder:ClearAllPoints()
            holder:SetAllPoints(frame)
        end
        -- The frame's own level: its children, such as tabs that reach out of
        -- it, stay above the glow, as the game lowers a glow below its tabs.
        local level = math.min(frame:GetFrameLevel(), TOP_LEVEL)
        holder:SetFrameStrata(frame:GetFrameStrata())
        holder:SetFrameLevel(level)
        holder.glow:SetFrameStrata(frame:GetFrameStrata())
        holder.glow:SetFrameLevel(level)
        holder:Show()
        shown, marked = holder, frame
    end
end
