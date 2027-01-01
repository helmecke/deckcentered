-- The party wheel marks a dead member with the game's word. Without it,
-- secure_party.lua covers DeckCentered's. Simulation only: see
-- tests/lib/secure_mock.lua.
local H = assert(loadfile("tests/lib/secure_host.lua"))()
local mock = H.mock
UISpecialFrames, SlashCmdList = {}, {}
DEAD = "Mort"

DeckCenteredDB.quickWheel = { consumables = false, quest = false }
H.Load()
assert(DeckCentered:RegisterWheel({ version = 1, id = "Party", title = "Party", layout = "party" }))
mock.group, mock.units = "party", { player = true, party1 = true }
mock.dead = { party1 = true }
H.names = { player = "Me", party1 = "Ann" }
local addon = CreateFrame("Button", "Addon", UIParent, "SecureHandlerClickTemplate")
addon:RegisterForClicks("AnyDown")
SecureHandlerSetFrameRef(addon, "wheel", DeckCenteredWheel_Party)
addon:SetAttribute("_onclick", [[ self:GetFrameRef("wheel"):RunAttribute("cast", 2061) ]])
mock.Click("Addon", "LeftButton", true)
mock.Update()
assert(H.Shown("Mort") and not H.Shown("Dead"), "not the game's word")
assert(#H.errors == 0, H.errors[1])
print("wheel words: ok")
