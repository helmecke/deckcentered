-- Run from the repository root with Lua 5.1.
local frames, checks, messages = {}, {}, {}
local failFooter, failShow = false, false
local Frame = {}
Frame.__index = Frame

local function effective(frame)
    return frame.shown and (not frame.parent or effective(frame.parent))
end

local function snapshot(frame, result)
    result[frame] = effective(frame)
    for _, child in ipairs(frame.children) do snapshot(child, result) end
end

local function notify(frame, before)
    if not before[frame] and effective(frame) and frame.scripts.OnShow then
        frame.showEvents = frame.showEvents + 1
        frame.scripts.OnShow(frame)
    end
    for _, child in ipairs(frame.children) do notify(child, before) end
end

local function change(frame, fn)
    local before = {}
    snapshot(frame, before)
    fn()
    notify(frame, before)
end

function Frame:SetParent(parent)
    change(self, function()
        if self.parent then
            for i, child in ipairs(self.parent.children) do
                if child == self then table.remove(self.parent.children, i); break end
            end
        end
        self.parent = parent
        if parent then parent.children[#parent.children + 1] = self end
    end)
end
function Frame:SetScript(name, fn)
    self.scripts[name] = fn
    self.scriptAssignments[name] = (self.scriptAssignments[name] or 0) + 1
end
function Frame:RegisterEvent() end
function Frame:UnregisterEvent() end
function Frame:SetChecked(value) self.checked = not not value end
function Frame:GetChecked() return self.checked end
function Frame:SetID(value) self.id = value end
function Frame:GetID() return self.id end
function Frame:GetFrameLevel() return 1 end
function Frame:SetSize() end
function Frame:SetPoint() end
function Frame:ClearAllPoints() end
function Frame:SetClampedToScreen() end
function Frame:SetMovable() end
function Frame:EnableMouse() end
function Frame:RegisterForDrag() end
function Frame:SetFrameStrata() end
function Frame:SetFrameLevel() end
function Frame:SetClampRectInsets() end
function Frame:SetTitle() end
function Frame:SetText() end
function Frame:StartMoving() end
function Frame:StopMovingOrSizing() end
function Frame:CreateFontString(_, _, template)
    if failFooter and self.name == "DeckCenteredWindow" and template == "GameFontNormalSmall" then
        failFooter = false
        error("injected partial creation failure")
    end
    return setmetatable({ scripts = {}, children = {}, shown = true, showEvents = 0, scriptAssignments = {} }, Frame)
end
function Frame:Show()
    if failShow and self.name == "DeckCenteredWindow" then
        failShow = false
        error("injected show failure")
    end
    change(self, function() self.shown = true end)
end
function Frame:Hide() change(self, function() self.shown = false end) end
function Frame:IsShown() return self.shown end
function Frame:IsVisible() return effective(self) end

local function newFrame(name, parent)
    local frame = setmetatable({
        name = name, scripts = {}, children = {}, shown = true,
        showEvents = 0, scriptAssignments = {},
    }, Frame)
    if parent then frame:SetParent(parent) end
    if name then _G[name] = frame end
    return frame
end

function CreateFrame(kind, name, parent, template)
    -- Exercise the existing fallback tab branch.
    if template == "LargeSideTabButtonTemplate" then error("template unavailable") end
    local f = newFrame(name, parent or UIParent)
    f.kind, f.template = kind, template
    if kind == "CheckButton" then checks[#checks + 1] = f end
    frames[#frames + 1] = f
    return f
end

UIParent = newFrame()
UISpecialFrames, SlashCmdList = {}, {}
local nativePanel
Settings = {
    RegisterCanvasLayoutCategory = function(panel)
        nativePanel = panel
        panel:SetParent(SettingsPanel)
        return panel
    end,
    RegisterAddOnCategory = function() end,
}
SettingsPanel = newFrame("SettingsPanel", UIParent)
DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) messages[#messages + 1] = message end }
local updates = 0
DeckCenteredDB = { enableEditModeControls = false, unrelated = "preserved" }
local ns = {
    UpdateEditModeControls = function() updates = updates + 1 end,
    InitializeEditModeControls = function() end,
}
assert(loadfile("DeckCentered.lua"))("DeckCentered", ns)
local loader = frames[1]
loader.scripts.OnEvent(loader, "ADDON_LOADED", "DeckCentered")
assert(#checks == 0, "native settings has no Edit Mode checkbox")
assert(DeckCenteredDB.unrelated == "preserved", "saved variables remain intact")
local launcher
for _, frame in ipairs(frames) do
    if frame.parent == nativePanel and frame.template == "UIPanelButtonTemplate" then launcher = frame end
end
assert(launcher and launcher.scripts.OnClick, "native launcher exists")

-- A partial window creation failure must leave Settings open.
failFooter = true
launcher.scripts.OnClick(launcher)
assert(SettingsPanel:IsShown() and #messages == 1, "partial failure keeps Settings open")
assert(#checks == 0, "partial window has no Edit Mode checkbox")
assert(not DeckCenteredWindow:IsShown(), "partial window hidden")

launcher.scripts.OnClick(launcher)
assert(not SettingsPanel:IsShown() and DeckCenteredWindow:IsShown(), "successful launcher closes Settings")
assert(#checks == 0, "General page has no Edit Mode checkbox")

DeckCenteredWindow:Hide()
SlashCmdList.DECKCENTERED("")
assert(DeckCenteredWindow:IsShown(), "/dc reopens the window")

DeckCenteredWindow:Hide()
SettingsPanel:Show()
failShow = true
launcher.scripts.OnClick(launcher)
assert(SettingsPanel:IsShown() and not DeckCenteredWindow:IsShown(), "show failure keeps Settings open")
assert(#messages == 2 and #checks == 0, "show failure reports once without adding controls")
launcher.scripts.OnClick(launcher)
assert(not SettingsPanel:IsShown() and DeckCenteredWindow:IsShown(), "show retry closes Settings")
assert(#checks == 0 and updates == 0, "retry does not add controls or invoke setting callback")
print("settings entry points and lifecycle: ok")
