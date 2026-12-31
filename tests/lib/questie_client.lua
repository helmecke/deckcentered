-- DeckCentered_Questie loaded into a client with the core's window session and
-- the model of My Journey. Simulation only: see tests/lib/questie_mock.lua.
local World = assert(loadfile("tests/lib/minimap_drawer_mock.lua"))()

-- "spec" holds the minimap mock's options and:
--   saved      DeckQuestieDB of an earlier login
--   noQuestie  Questie is not installed
return function(spec)
    spec = spec or {}
    local M = World({ locale = spec.locale })
    local C = { M = M, J = assert(loadfile("tests/lib/questie_mock.lua"))()(M) }
    assert(loadfile("DeckCentered/WindowInput.lua"))("DeckCentered", M.core)

    local J = C.J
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
