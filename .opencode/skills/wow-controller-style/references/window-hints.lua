-- Reference: controller-focusable window hints, Lua 5.1.
--
-- This pure state selector is the required behavior for the window-hint
-- pattern; it does not call WoW APIs or create UI. Adapt it to the addon's
-- state model. It has not been tested inside the Forever client.
--
-- Inputs must reflect current, verified client state:
--   visible             Window is visible.
--   controllerMode      Controller interface mode is active.
--   focusable           This window supports controller focus.
--   focused             This window currently owns controller focus.
--   focusActionUsable   Its actual focus action is bound and usable now,
--                       including any modal or other restrictions.
--
-- "help": render the focused window's contextual actions with their actual
-- bindings and device glyphs. Provide access to actions that do not fit.
-- "focus": render the actual focus action's glyph and make sure it works.
-- "none": hide both hints.
--
-- The caller owns focus acquisition, glyph and binding lookup, rendering,
-- and refreshing this state when any input changes. Verify those APIs,
-- combat restrictions, and the complete behavior in the target client.
local function SelectWindowHint(visible, controllerMode, focusable, focused, focusActionUsable)
    if not visible or not controllerMode or not focusable then
        return "none"
    end

    if focused then
        return "help"
    end

    if focusActionUsable then
        return "focus"
    end

    return "none"
end

return SelectWindowHint
