-- DeckCentered_Questie loaded into a client with the core's window session and
-- the model of My Journey. Simulation only: see tests/lib/questie_mock.lua.
local World = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()

-- "spec" holds the minimap mock's options and:
--   saved      DeckQuestieDB of an earlier login
--   noQuestie  Questie is not installed
return function(spec)
    spec = spec or {}
    -- The stick frames are those of WheelInput.xml.
    local observer, camera
    local M = World({ locale = spec.locale, setup = function(W)
        local function Listener(name, propagates)
            local frame = W.CreateFrame("Frame", UIParent)
            frame:Hide()
            function frame:IsGamePadStickEnabled() return true end
            function frame:GetPropagateKeyboardInput() return propagates end
            _G[name] = frame
            return frame
        end
        observer = Listener("DeckCenteredWheelStickObserver", true)
        camera = Listener("DeckCenteredWheelCameraCapture", false)
    end })
    local C = { M = M, J = assert(loadfile("tests/lib/questie_mock.lua"))()(M) }
    assert(loadfile("DeckCentered/Glow.lua"))("DeckCentered", M.core)
    assert(loadfile("DeckCentered/WindowInput.lua"))("DeckCentered", M.core)

    local J = C.J
    local stick = { x = 0, y = 0 }
    function C_GamePad.GetActiveDeviceID() return 1 end
    function C_GamePad.GetDeviceMappedState() return { stickCount = 2, sticks = { { x = 0, y = 0 }, stick } } end
    function C_GamePad.StickIndexToConfigName(index) return index == 0 and "Movement" or "Camera" end
    -- The right stick held at "y" for "seconds". True if the camera got
    -- nothing of it.
    function C.Stick(y, seconds)
        stick.y = y
        local taken = false
        if observer.shown then
            observer.scripts.OnGamePadStick(observer, "Right", 0, y)
            if camera.shown then taken = camera.scripts.OnGamePadStick(camera, "Camera", 0, y) == false end
        end
        if observer.shown and observer.scripts.OnUpdate then observer.scripts.OnUpdate(observer, seconds) end
        -- Let go again.
        stick.y = 0
        M.Settle()
        return taken
    end
    QuestieLoader = not spec.noQuestie and {
        ImportModule = function(_, name) return J.modules[name] or {} end,
    } or nil
    DeckQuestieDB = spec.saved
    local ns = {}
    C.ns = ns
    for line in io.lines("DeckCentered_Questie/DeckCentered_Questie.toc") do
        local file = line:match("^([%w_]+%.lua)%s*$")
        if file then assert(loadfile("DeckCentered_Questie/" .. file))("DeckCentered_Questie", ns) end
    end
    M.Fire("ADDON_LOADED", "DeckCentered_Questie")

    function C.Switch()
        return assert(loadfile("tests/lib/settings_rows.lua"))()(M.core).Find(nil, "Questie")
    end
    function C.Open(tab, without)
        C.J.Open(tab, without)
        M.Settle()
    end
    -- The D-pad's four directions and the nine other keys are the window's, or
    -- none is.
    function C.Has(step)
        assert(#M.errors == 0, M.errors[1])
        assert(M.Bound() == 13, step .. ": not taken, " .. M.Bound())
    end
    function C.Free(step)
        assert(M.Bound() == 0, step .. ": not given back")
    end
    return C
end
