-- Guidance and tooling must not ask for parts of the removed settings window.
local function Lacks(path, ...)
    local file = assert(io.open(path, "rb"))
    local content = file:read("*a")
    file:close()
    for _, text in ipairs({ ... }) do
        assert(not content:find(text, 1, true), path .. " still mentions " .. text)
    end
end
Lacks(".opencode/skills/wow-controller-style/references/steam-deck-acceptance.md",
    "Menu (0005)", "double tap", "Categories (0001", "General alone", "tab art")
Lacks("tools/forever-source.ps1", "LargeSideTabButtonTemplate", "Settings window")
print("no leftovers of the removed window: ok")
