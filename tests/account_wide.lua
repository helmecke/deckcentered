-- Every switch persists account-wide (addon-family): each module the checkout
-- ships saves into account variables only, so another character reads them.
-- Run from the repository root with Lua 5.1.
local function Contents(path)
    local file = assert(io.open(path, "rb"))
    local contents = file:read("*a")
    file:close()
    return contents
end

-- tools/packages.ps1 is the list, so that a new module is checked too.
local checked = 0
for name, folder in Contents("tools/packages.ps1"):gmatch("Name = '(DeckCentered[%w_]*)'; Folder = '([^']+)'") do
    local toc = Contents(folder .. "/" .. name .. ".toc")
    assert(toc:find("## SavedVariables: ", 1, true), name .. ": saves nothing")
    assert(not toc:find("PerCharacter", 1, true), name .. ": saves per character")
    checked = checked + 1
end
assert(checked == 8, "the core and seven modules, found " .. checked)

io.write("account-wide switches: ok\n")
