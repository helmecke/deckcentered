-- The button hints below the controller list and a module's window: the menu
-- footer (InputPromptLegendMixin) of prompts, each a 24 icon and a label.
local _, ns = ...

local PADDING, GAP, ICON, SPACE = 10, 15, 24, 4
ns.FOOTER_HEIGHT = 44
ns.FOOTER_ATLASES = { "gamepad-footer-slot-bg", "gamepad-footer-slot-frameneutral" }

-- A footer below "anchor", by default its parent. It has no prompts yet.
function ns.NewFooter(parent, anchor)
    local footer = CreateFrame("Frame", nil, parent)
    footer:SetHeight(ns.FOOTER_HEIGHT)
    footer:SetPoint("TOPLEFT", anchor or parent, "BOTTOMLEFT", 0, 0)
    footer:SetClampedToScreen(true)
    for index, layer in ipairs({ "BACKGROUND", "BORDER" }) do
        local art = footer:CreateTexture(nil, layer)
        art:SetAllPoints()
        art:SetAtlas(ns.FOOTER_ATLASES[index])
    end
    footer.prompts = {}
    return footer
end

-- prompts: { { key = gamepad key, text = label } }, shown in this order with
-- the buttons of the controller in use. A key without an icon is left out.
function ns.SetPrompts(footer, prompts)
    local x, used = PADDING, 0
    for _, prompt in ipairs(prompts) do
        local glyph = ns.WheelGlyph(prompt.key)
        if glyph then
            used = used + 1
            local slot = footer.prompts[used]
            if not slot then
                slot = { icon = footer:CreateTexture(nil, "ARTWORK"),
                    label = footer:CreateFontString(nil, "OVERLAY", "GameFontNormal") }
                footer.prompts[used] = slot
            end
            -- WheelGlyph sizes for a 26 prompt; the footer's is 24.
            slot.icon:SetAtlas(glyph.atlas)
            slot.icon:SetSize(glyph.size - 2, glyph.size - 2)
            slot.icon:ClearAllPoints()
            slot.icon:SetPoint("CENTER", footer, "LEFT", x + ICON / 2, 0)
            slot.icon:Show()
            slot.label:SetText(prompt.text)
            slot.label:ClearAllPoints()
            slot.label:SetPoint("LEFT", footer, "LEFT", x + ICON + SPACE, 0)
            slot.label:Show()
            x = x + ICON + SPACE + math.ceil(slot.label:GetStringWidth()) + GAP
        end
    end
    for index = used + 1, #footer.prompts do
        footer.prompts[index].icon:Hide()
        footer.prompts[index].label:Hide()
    end
    footer:SetWidth(used > 0 and x - GAP + PADDING or 2 * PADDING)
end
