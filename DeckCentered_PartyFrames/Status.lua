-- Range fading and status marks on the party frames. The game's answers may be
-- secret: range results only pass into the curve call and on to SetAlpha, which
-- nothing reads back, and every other answer is checked with issecretvalue
-- before anything tests, compares or looks it up.
local _, ns = ...
local Status = {}
ns.Status = Status

local FADED = 0.5
local STAY = 10    -- DEFAULT_READY_CHECK_STAY_TIME
local READY = { ready = "UI-LFG-ReadyMark-Raid", notready = "UI-LFG-DeclineMark-Raid",
    waiting = "UI-LFG-PendingMark-Raid" }
local RESURRECTION = "RaidFrame-Icon-Rez"
local AGGRO = "UI-HUD-UnitFrame-Player-CombatIcon"

-- Whose answer a mark holds, or nil when the game keeps that secret.
local function Member(unit)
    local guid = UnitGUID(unit)
    if not issecretvalue(guid) then return guid end
end

-- Each part only with the calls it needs: without them the frames work as before.
local curve = C_CurveUtil and C_CurveUtil.EvaluateColorValueFromBoolean
local ranged = UnitInRange and curve
local phased = UnitPhaseReason
local readyCheck = GetReadyCheckStatus
local resurrection = UnitHasIncomingResurrection
local threat = UnitThreatSituation
local summons = {}    -- SummonStatus -> atlas
local summon = C_IncomingSummon and C_IncomingSummon.HasIncomingSummon and C_IncomingSummon.IncomingSummonStatus
    and Enum and Enum.SummonStatus
if summon then
    summons[Enum.SummonStatus.Pending] = "RaidFrame-Icon-SummonPending"
    summons[Enum.SummonStatus.Accepted] = "RaidFrame-Icon-SummonAccepted"
    summons[Enum.SummonStatus.Declined] = "RaidFrame-Icon-SummonDeclined"
end

local buttons = {}
local fading = true

-- Faded in another phase, or when the range was checked and is too far.
local function Alpha(unit, offline)
    if not fading or offline then return 1 end
    if phased then
        local reason = UnitPhaseReason(unit)
        if not issecretvalue(reason) and reason ~= nil then return FADED end
    end
    if not ranged then return 1 end
    local inRange, checked = UnitInRange(unit)
    return curve(checked, curve(inRange, 1, FADED), 1)
end

-- The one mark on the portrait: the ready check, else a summon, else a
-- resurrection.
local function Mark(button)
    local ready = button.marks.ready
    if ready and READY[ready] then return READY[ready] end
    local unit = button.unit
    if summon then
        local has = C_IncomingSummon.HasIncomingSummon(unit)
        if not issecretvalue(has) and has then
            local status = C_IncomingSummon.IncomingSummonStatus(unit)
            if not issecretvalue(status) and summons[status] then return summons[status] end
        end
    end
    if resurrection then
        local coming = UnitHasIncomingResurrection(unit)
        if not issecretvalue(coming) and coming == true then return RESURRECTION end
    end
end

-- States 2 and 3: an enemy is attacking the member.
local function Attacked(unit)
    if not threat then return false end
    local state = UnitThreatSituation(unit)
    if issecretvalue(state) then return false end
    return state == 2 or state == 3
end

function Status.Refresh(button)
    local unit = button.unit
    if not UnitExists(unit) then return end
    local online = UnitIsConnected(unit)
    local offline = not issecretvalue(online) and not online
    local dead = UnitIsDeadOrGhost(unit)
    dead = not issecretvalue(dead) and dead
    button:SetAlpha(Alpha(unit, offline))

    local marks = button.marks
    local atlas = Mark(button)
    if atlas then marks.slot:SetAtlas(atlas) end
    marks.slot:SetShown(atlas ~= nil)
    marks.badge:SetShown(not dead and not offline and Attacked(unit))
end

-- The ready check answer is kept, because the game forgets it when the check
-- ends and the mark stays a while. Until then only a new check asks again, as on
-- Blizzard's compact frames, but a mark does not pass to another member.
local function OnEvent(button, event)
    local marks = button.marks
    if event == "READY_CHECK_FINISHED" then
        if marks.ready == "waiting" then marks.ready = "notready" end
        marks.held = true
        local check = marks.check
        C_Timer.After(STAY, function()
            if marks.check ~= check then return end
            marks.ready, marks.held = nil, false
            Status.Refresh(button)
        end)
    elseif event == "READY_CHECK" or event == "READY_CHECK_CONFIRM" or event == "GROUP_ROSTER_UPDATE"
        or event == "PLAYER_ENTERING_WORLD" then
        -- The payloads are not read: READY_CHECK's can be secret.
        if event == "READY_CHECK" then marks.check, marks.held = marks.check + 1, false end
        if not UnitExists(button.unit) then
            marks.ready = nil
        elseif readyCheck and not marks.held then
            local status = GetReadyCheckStatus(button.unit)
            marks.ready = not issecretvalue(status) and status or nil
            marks.guid = Member(button.unit)
        elseif marks.guid then
            local guid = Member(button.unit)
            if guid and guid ~= marks.guid then marks.ready = nil end
        end
    end
    Status.Refresh(button)
end

-- One frame per button holds the marks above everything else, unfaded, and
-- hears the events that repaint only its button.
function Status.Attach(button, unit, level)
    local marks = CreateFrame("Frame", nil, button)
    marks:SetAllPoints(button)
    marks:SetFrameLevel(level)
    marks:EnableMouse(false)
    marks:SetIgnoreParentAlpha(true)
    marks.slot = marks:CreateTexture(nil, "ARTWORK")
    marks.slot:SetSize(22, 22)
    marks.slot:SetPoint("CENTER", button.portrait, "CENTER", 0, 0)
    marks.slot:Hide()
    marks.badge = marks:CreateTexture(nil, "OVERLAY")
    marks.badge:SetAtlas(AGGRO)
    marks.badge:SetSize(16, 16)
    -- On the ring's lower left, above the buffs under the row and left of the slot.
    marks.badge:SetPoint("CENTER", button.portrait, "BOTTOMLEFT", -1, 6)
    marks.badge:Hide()
    marks.check = 0
    button.marks = marks

    -- Registering an event the game does not know is an error.
    if ranged then marks:RegisterUnitEvent("UNIT_IN_RANGE_UPDATE", unit) end
    if phased then marks:RegisterUnitEvent("UNIT_PHASE", unit) end
    if threat then marks:RegisterUnitEvent("UNIT_THREAT_SITUATION_UPDATE", unit) end
    if resurrection then marks:RegisterEvent("INCOMING_RESURRECT_CHANGED") end
    if summon then marks:RegisterEvent("INCOMING_SUMMON_CHANGED") end
    if readyCheck then
        for _, event in ipairs({ "READY_CHECK", "READY_CHECK_CONFIRM", "READY_CHECK_FINISHED",
            "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD" }) do
            marks:RegisterEvent(event)
        end
    end
    marks:SetScript("OnEvent", function(_, event) OnEvent(button, event) end)
    buttons[#buttons + 1] = button
end

-- Neither setter touches anything protected, so both also work in combat and
-- under open party targeting.
function Status.SetRange(shown)
    fading = shown
    for _, button in ipairs(buttons) do Status.Refresh(button) end
end

function Status.SetMarks(shown)
    for _, button in ipairs(buttons) do button.marks:SetShown(shown) end
end
