<#
.SYNOPSIS
Trace DeckCentered's API and FrameXML dependencies in a local Gethe snapshot.
.DESCRIPTION
Read-only. Run ghq get https://github.com/Gethe/wow-ui-source once.
After a client update refresh the remote ref without switching checkouts:
  $src = ghq list -p -e github.com/Gethe/wow-ui-source
  git -C $src fetch origin refs/heads/forever:refs/remotes/origin/forever
  powershell -NoProfile -File tools/forever-source.ps1
Use -WowExe for a custom installation, or -Version 1.60.1.71427 to replay
an explicit version/build. -Since takes the previous full snapshot SHA.
Review changed files and recheck signatures against the Forever API index
(record its build separately). Missing text requires manual investigation.
#>
[CmdletBinding(DefaultParameterSetName = 'Installed')]
param(
    [Parameter(ParameterSetName = 'Installed')]
    [string]$WowExe = "${env:ProgramFiles(x86)}\World of Warcraft\_forever_\Wow.exe",
    [Parameter(Mandatory, ParameterSetName = 'Replay')]
    [string]$Version,
    [string]$Source,
    [ValidatePattern('^[0-9a-f]{40}$')]
    [string]$Since
)
$ErrorActionPreference = 'Stop'

if ($PSCmdlet.ParameterSetName -eq 'Installed') {
    # FileVersion's numeric parts split the five-digit build across two fields.
    $Version = (Get-Item -LiteralPath $WowExe).VersionInfo.FileVersion
    Write-Output "Installed file: $WowExe"
} else {
    Write-Output 'Explicit version (installation not checked)'
}
if ($Version -notmatch '^(\d+)\.(\d+)\.(\d+)\.(\d+)$') {
    throw "Expected major.minor.patch.build, got '$Version'."
}
$subject = "$($Matches[1]).$($Matches[2]).$($Matches[3]) ($($Matches[4]))"
$interface = 10000 * [int]$Matches[1] + 100 * [int]$Matches[2] + [int]$Matches[3]
Write-Output "Forever $subject; inferred interface: $interface"

if (!$Source) {
    $Source = ghq list -p -e github.com/Gethe/wow-ui-source
    if ($LASTEXITCODE -ne 0 -or !$Source) { throw 'Gethe/wow-ui-source not found via ghq.' }
}
$ref = 'refs/remotes/origin/forever'
$log = git -C $Source log $ref '--format=%H %s' --fixed-strings "--grep=$subject"
if ($LASTEXITCODE -ne 0) { throw "Cannot read $ref in $Source." }
$hits = @($log | Where-Object { $_.Substring(41) -ceq $subject })
if ($hits.Count -ne 1) {
    throw "Expected one exact '$subject' on $ref, found $($hits.Count). Check fetch/history; no fallback."
}
$rev = $hits[0].Substring(0, 40)
Write-Output "Source: $Source ($ref) $rev"
$toc = Get-Content -LiteralPath "$PSScriptRoot/../DeckCentered/DeckCentered.toc"
if (!($toc -match "^##\s*Interface:\s*$interface\s*$")) {
    throw "DeckCentered.toc does not target inferred interface $interface. Review the client and manifest."
}

$api = 'AddOns/Blizzard_APIDocumentationGenerated'
$pad = 'AddOns/Blizzard_Gamepad'
$nav = "${pad}SmartNavigation"
$shared = "${pad}SharedUtility"
$settings = 'AddOns/Blizzard_Settings_Shared'
$edit = 'AddOns/Blizzard_EditMode'
$tooltip = 'AddOns/Blizzard_GameTooltip'
$tooltipData = 'AddOns/Blizzard_SharedXMLGame'
$restricted = 'AddOns/Blizzard_RestrictedAddOnEnvironment'
$secure = 'AddOns/Blizzard_FrameXML/SecureTemplates'
if ($Since) {
    Write-Output "Changed files in watched areas since $Since (review with git diff):"
    git -C $Source diff --name-status $Since $rev -- "Interface/$api" "Interface/$pad*" `
        "Interface/$settings" "Interface/$edit" "Interface/$tooltip" `
        "Interface/$tooltipData/Tooltip" "Interface/$restricted" "Interface/$secure*" Interface/ui-code-list.txt
    if ($LASTEXITCODE -ne 0) { throw 'Snapshot comparison failed.' }
}

function Trace-Source([string]$Path, [string[]]$Patterns) {
    $lines = @(git -C $Source show "${rev}:Interface/$Path")
    if ($LASTEXITCODE -ne 0) { throw "Cannot read Interface/$Path at $rev." }
    foreach ($pattern in $Patterns) {
        $hit = $lines | Select-String -SimpleMatch -CaseSensitive $pattern | Select-Object -First 1
        if (!$hit) { throw "Review missing text in ${Path}: $pattern" }
        Write-Output "${Path}:$($hit.LineNumber): $($hit.Line.Trim())"
    }
}

Write-Output 'Generated API documentation (text anchors only):'
Trace-Source "$api/KeyBindingsDocumentation.lua" 'Namespace = "C_KeyBindings"', 'Name = "IsBindingContextActive"', 'Name = "GamepadModeInGameCore"'
Trace-Source "$api/CVarDocumentation.lua" 'Namespace = "C_CVar"', 'Name = "GetCVar"'
Trace-Source "$api/UITimerDocumentation.lua" 'Namespace = "C_Timer"', 'Name = "After"'
Trace-Source "$api/InputConstantsDocumentation.lua" 'Name = "Gamepad", Type = "InputDeviceInterfaceType"'

Write-Output 'UI declarations, callers and load hints (paths relative to Interface/):'
Trace-Source "$pad/Blizzard_Gamepad.toc" '## Dependencies:', '## AllowLoadGameType: camelot', 'Utility\Bindings\HoldBindings.lua', 'UI\Radials\GamepadRadial.lua'
Trace-Source 'ui-code-list.txt' 'Blizzard_Gamepad\Bindings.xml', 'Blizzard_GamepadSmartNavigation\SmartNavigation.lua'
Trace-Source "$pad/Bindings.xml" '<Binding name="OPENRADIAL" category="GAMEPAD_LABEL" bindingContext="GamepadModeInGameCore"', 'GamepadMode.OpenRadial()'
Trace-Source "$pad/Utility/Bindings/HoldBindings.lua" 'function GamepadMode.OpenRadial()'
Trace-Source "$pad/Core.lua" 'ActivateBindingContext(Enum.BindingContext.GamepadModeInGameCore)'
Trace-Source "$pad/UI/Radials/GamepadRadial.lua" 'TriggerEvent("Gamepad.ShowMainMenu")'
$radial = "$pad/UI/Radials/GamepadRadial"
# WheelRing.lua reads GamepadRadial.Background, falling back to frame +312, art +10.
Trace-Source "$radial.xml" '<Frame name="GamepadRadial" mixin="GamepadRadialMixin"', '<Anchor point="CENTER" x="312"/>',
    '<Texture parentKey="Background"',
    '<Anchor point="CENTER" y="10"/>', 'parentArray="SegmentList"'
# GameTooltip methods hooked by DeckCentered_Tooltip/WorldTooltip.lua.
Trace-Source 'ui-code-list.txt' 'Blizzard_GameTooltip\Mainline\GameTooltip.lua', 'Blizzard_SharedXMLGame\Tooltip\TooltipDataHandler.lua'
Trace-Source "$tooltip/Blizzard_GameTooltip.toc" '[Family]\GameTooltip.lua', '[Family]\GameTooltip.xml'
Trace-Source "$tooltipData/Blizzard_SharedXMLGame.toc" 'Tooltip\TooltipDataHandler.lua'
Trace-Source "$tooltipData/Tooltip/TooltipDataHandler.lua" 'function TooltipDataHandlerMixin:ProcessInfo(info)',
    'function TooltipDataHandlerMixin:ClearHandlerInfo()', 'function TooltipDataHandlerMixin:GetPrimaryTooltipInfo()'
Trace-Source "$tooltip/Mainline/GameTooltip.lua" 'GameTooltipDataMixin = CreateFromMixins(TooltipDataHandlerMixin);',
    'C_TooltipInfo.GetWorldCursor()', 'getterName = "GetWorldCursor",', 'self:ProcessInfo(tooltipInfo);', 'self:ClearHandlerInfo();', 'self:FadeOut();', 'function GameTooltip_OnHide(self)'
Trace-Source "$tooltip/Mainline/GameTooltip.xml" 'mixin="GameTooltipDataMixin" inherits="SharedTooltipTemplate"',
    '<StatusBar parentKey="StatusBar"', '<Size x="0" y="8"/>'
# How the world tooltip is anchored, and what keeps it on the screen.
Trace-Source "$tooltip/Mainline/GameTooltip.lua" 'anchorType == Enum.WorldCursorAnchorType.Default',
    'anchorType == Enum.WorldCursorAnchorType.Cursor', 'anchorType == Enum.WorldCursorAnchorType.Nameplate'
Trace-Source 'AddOns/Blizzard_SharedXML/SharedTooltipTemplates.lua' 'function GameTooltip_SetDefaultAnchor(tooltip, parent)',
    'tooltip:SetOwner(parent, "ANCHOR_NONE");'
Trace-Source 'AddOns/Blizzard_SharedXML/SharedTooltipTemplates.xml' 'name="SharedTooltipTemplate" inherits="SharedTooltipArtTemplate" clampedToScreen="true"'
Trace-Source "$tooltipData/Tooltip/TooltipComparisonManager.lua" 'sideAnchorFrame.GetAnchorType',
    'sideAnchorFrame:SetAnchorType(anchorType, slideAmount, 0);'
Trace-Source "$settings/Blizzard_Settings_Shared.toc" 'Blizzard_Keybindings.lua'
Trace-Source "$settings/Blizzard_Keybindings.lua" 'GetBindingKey(action, nil, bindingContext)'
Trace-Source "$nav/Blizzard_GamepadSmartNavigation.toc" '## AllowLoad: Both', 'Utility.lua', 'SmartNavigation.lua', 'SmartNavigation.xml'
Trace-Source "$nav/SmartNavigation.lua" 'function SmartNavigationMixin:SelectFirstButton('
Trace-Source "$nav/Utility.lua" 'function SmartNavigation_CanFocusFrame('
Trace-Source "$shared/Blizzard_GamepadSharedUtility.toc" '## Dep: Blizzard_GamepadSmartNavigation', 'FrameControlsManager.lua'
Trace-Source "$shared/FrameControlsManager.lua" 'self.isUIFocused =', 'TriggerEvent("Gamepad.RefreshFrameFocus")'
Trace-Source "$edit/Blizzard_EditMode.toc" 'Shared\EditModeManager.xml'
Trace-Source "$edit/Shared/EditModeManager.xml" '<Frame name="EditModeManagerFrame"'
# Combat-safe wheels: secure templates, restricted snippets and their methods.
Trace-Source "$secure.xml" 'name="SecureActionButtonTemplate"'
Trace-Source "$secure.lua" 'SECURE_ACTIONS.spell =', 'SECURE_ACTIONS.item =', 'SECURE_ACTIONS.macro =',
    'SECURE_ACTIONS.target =', 'SecureButton_GetAttribute(self, "useOnKeyDown")',
    'local clickAction = (down and useOnKeyDown) or (not down and not useOnKeyDown);'
Trace-Source "$restricted/SecureHandlerTemplates.xml" 'name="SecureHandlerBaseTemplate"',
    'name="SecureHandlerStateTemplate"', 'name="SecureHandlerClickTemplate"', 'SecureHandler_OnClick(self, "_onclick", button, down)'
Trace-Source "$restricted/SecureHandlers.lua" 'self:GetAttribute("_onstate-" .. stateid)',
    'function SecureHandlerWrapScript(frame, script, header, preBody, postBody)', 'function SecureHandlerSetFrameRef('
Trace-Source "$restricted/SecureStateDriver.lua" 'function RegisterAttributeDriver(frame, attribute, values)'
Trace-Source "$restricted/RestrictedEnvironment.lua" '"UnitExists",', 'ENV.GetBindingKey = GetBindingKey;',
    'function ENV.IsGamePadEnabled()', 'function ENV.GetGamePadState()'
Trace-Source "$restricted/RestrictedFrames.lua" 'function HANDLE:IsShown()', 'function HANDLE:IsVisible()',
    'function HANDLE:GetAttribute(name)', 'function HANDLE:GetFrameRef(label)', 'function HANDLE:Show(',
    'function HANDLE:Hide(', 'function HANDLE:SetAttribute(name, value)', 'function HANDLE:ClearBindings()',
    'function HANDLE:ClearBinding(key)', 'function HANDLE:SetBindingClick(priority, key, name, button)',
    'function HANDLE:RunAttribute(snippetAttr, ...)'
# DeckCentered_Party's wrap of the gamepad buttons and the party wheel's snippets.
$bars = 'AddOns/Blizzard_GamepadActionBars'
Trace-Source "$bars/MainActionBarFrame.lua" 'function GamepadMainActionBarFrameMixin:PressActionButton(',
    'actionButton:Click(button, down);'
Trace-Source "$bars/PageUnit.lua" 'actionBars.topBar = pageUnit.TopCenteredAnchor.Bar;',
    'actionBars.leftBar = pageUnit.LeftCenteredAnchor.Bar;', 'actionBars.rightBar = pageUnit.RightCenteredAnchor.Bar;',
    'actionBars.bottomBar = pageUnit.BottomCenteredAnchor.Bar;'
Trace-Source "$bars/MainActionBarFrame.xml" 'name="GamepadMainActionBarFrame"', 'parentKey="PageUnit"'
Trace-Source "$bars/ActionBarTemplates.xml" 'parentKey="ActionButton1" inherits="GamepadActionBarButtonTemplate"',
    'parentKey="ActionButton4" inherits="GamepadActionBarButtonTemplate"'
Trace-Source "$bars/ActionBarButton.lua" 'self:SetAttribute("actionpage", 1);', 'self:SetID(storageId or 0);',
    'SecureActionButton_OnClick(self, button, down, isKeyPress, isSecureAction);'
Trace-Source "$secure.lua" 'local isSecureMousePress = not isKeyPress and isSecureAction;', 'CastSpellByID(spellID, unit);'
# WheelRing.lua draws a party wheel's spell as a round gamepad action button.
Trace-Source "$bars/ActionBarButton.xml" 'parentKey="CircleMask" atlas="CircleMask"', '<Anchor point="TOPLEFT" x="3" y="-3"/>'
Trace-Source "$bars/ActionBarButton.lua" 'local CIRCLE_NORMAL_FRAME_ATLAS = "gamepad-actionbar-circleslot-border-normal";',
    'self:SetNormalAtlas(CIRCLE_NORMAL_FRAME_ATLAS);', 'self.NormalTexture:SetAllPoints(self);'
Trace-Source "$bars/ActionBarStyles.lua" 'GamepadActionBarStyleUtil.CIRCULAR_BUTTON_EXPANDED_SIZE = 38;'
Trace-Source "$restricted/SecureHandlers.lua" 'local function Wrapped_Click(', 'if (newbutton == false) then'
Trace-Source "$restricted/RestrictedEnvironment.lua" '"UnitPlayerOrPetInParty"', 'function ENV.GetActionInfo(...)',
    'function ENV.PlayerCanAttack(unit)', 'function ENV.PlayerInGroup()'
Trace-Source "$restricted/RestrictedFrames.lua" 'function HANDLE:GetID()'
Trace-Source "$api/SpellDocumentation.lua" 'Name = "IsSpellHelpful"', 'Name = "IsSpellHarmful"', 'Name = "SpellHasRange"',
    'Name = "IsSpellInRange"'
# WheelRing.lua draws a party wheel's spell in the hub.
Trace-Source "$api/SpellDocumentation.lua" 'Name = "GetSpellTexture"', 'Name = "GetSpellName"'
Trace-Source "$api/SpellBookDocumentation.lua" 'Name = "GetSpellBookItemInfo"', 'Name = "GetSpellBookSkillLineInfo"'
# WheelRing.lua's party health fill passes curve results, maybe secret, to SetAlpha.
Trace-Source "$api/CurveUtilDocumentation.lua" 'Name = "CreateCurve"'
Trace-Source "$api/LuaCurveObjectBaseAPIDocumentation.lua" 'Name = "SetType"'
Trace-Source "$api/LuaCurveObjectAPIDocumentation.lua" 'Name = "AddPoint"'
Trace-Source "$api/LuaCurveObjectConstantsDocumentation.lua" 'Name = "Step"'
Trace-Source "$api/UnitDocumentation.lua" 'Name = "UnitHealthPercent"', 'Name = "UnitClass"'
Trace-Source "$api/SimpleFrameAPIDocumentation.lua" 'Name = "SetAlpha"'
Trace-Source "$api/ClassColorDocumentation.lua" 'Name = "GetClassColor"'
# The fill's pictures: turned, tinted and cut by a circle mask.
Trace-Source "$api/SimpleTextureBaseAPIDocumentation.lua" 'Name = "SetRotation"', 'Name = "SetVertexOffset"'
Trace-Source "$api/SimpleRegionAPIDocumentation.lua" 'Name = "SetVertexColor"'
Trace-Source "$api/SimpleFrameAPIDocumentation.lua" 'Name = "CreateMaskTexture"'
Trace-Source "$api/SimpleTextureAPIDocumentation.lua" 'Name = "AddMaskTexture"'
# DeckCentered_PartyFrames/Auras.lua: the game's aura container and filters.
$auraDir = 'AddOns/Blizzard_AuraContainer'
Trace-Source "$auraDir/Blizzard_AuraContainer.toc" '## AllowLoad: game', 'Blizzard_CustomAuraContainer.lua',
    'Blizzard_CustomAuraContainer.xml [LoadIntoEnvironment global]'
Trace-Source "$auraDir/Blizzard_CustomAuraContainer.xml" 'name="CustomAuraContainerTemplate"',
    'key="CustomAuraContainerInboundMixin"'
Trace-Source "$auraDir/Blizzard_CustomAuraContainer.lua" 'function CustomAuraContainerSharedMixin:AddAuraGroup(groupKey, filterString, options)'
Trace-Source "$auraDir/Blizzard_AuraContainer.lua" 'function AuraContainerSharedMixin:SetUnit(unitToken)',
    'AuraContainerUtil.AddUnitEventRegistration(unitEvents, "UNIT_AURA", self:GetUnit());'
Trace-Source "$auraDir/Blizzard_ManagedAuraContainer.lua" 'function ManagedAuraContainerSharedMixin:UpdateAllAuras()'
Trace-Source "$auraDir/Blizzard_CustomAuraContainer.lua" 'function CustomAuraContainerSharedMixin:SetAuraGroupEnabled(groupKey, enabled)'
Trace-Source "$api/UnitDocumentation.lua" 'Name = "UnitIsVisible"'
Trace-Source "$auraDir/Blizzard_AuraContainerFlowLayout.lua" 'function AuraContainerFlowLayoutSharedMixin:SetFlowLayoutAnchorPoint(anchorPoint)',
    'function AuraContainerFlowLayoutSharedMixin:SetFlowLayoutGrowthDirection(horizontalDirection, verticalDirection)'
Trace-Source "$auraDir/Blizzard_AuraContainerShared.lua" 'ExpirationOnly = 5,', 'FrameCreationBatchSize = 10;',
    'DenyTaintedAccessWhenAurasAreSecret', 'maxFrameCount = math.huge;', 'groupLineSpacing = 0;',
    'forceNewLine = false;', '_G.AuraContainerSortMethod'
Trace-Source "$auraDir/Blizzard_AuraContainerFrameProviders.lua" 'securecallfunction(self.initializeFrame, auraFrame:GetObjectTable());'
Trace-Source "$auraDir/Blizzard_CustomAuraButton.lua" 'function CustomAuraButtonSharedMixin:SetIcon(texture)',
    'function CustomAuraButtonSharedMixin:SetApplicationCount(fontString, options)',
    'function CustomAuraButtonSharedMixin:SetDurationCooldown(cooldown)',
    'function CustomAuraButtonSharedMixin:AddDispelTypeTexture(texture, options)'
Trace-Source "$api/AuraContainerSharedDocumentation.lua" 'Name = "Border", Type = "CustomAuraButtonDispelTypeTextureStyle"'
Trace-Source 'AddOns/Blizzard_SharedXMLBase/AnchorUtil.lua' 'AnchorUtil.FlowDirection =',
    'math.max(layoutWidth, 1), math.max(layoutHeight, 1)'
Trace-Source "$auraDir/Blizzard_CustomAuraContainer.lua" 'self:AddForbiddenAspects(Enum.ForbiddenAspect.UntrustedLayoutScriptExecution);',
    'container:SetSize(secretwrap(width, height));'
# What lies under and over the party row.
Trace-Source 'AddOns/Blizzard_EditMode/Mainline/EditModePresetLayouts.lua' 'offsetY = 110,', 'offsetY = 295,'
Trace-Source 'AddOns/Blizzard_GamepadActionBars/ActionBarTemplates.xml' 'name="GamepadActionBarPageUnitTemplate"'
Trace-Source 'AddOns/Blizzard_GamepadActionBars/ActionBarStyles.lua' 'SetActionBarSize(FOCUS_STATES.EXPANDED, 266, 86);'
Trace-Source 'AddOns/Blizzard_FrameXMLUtil/AuraUtil.lua' 'Player = "PLAYER",', 'Raid = "RAID",', 'Helpful = "HELPFUL",',
    'Harmful = "HARMFUL",'
Trace-Source 'AddOns/Blizzard_FrameXMLUtil/Mainline/Cooldown.xml' 'name="CooldownFrameTemplate"'
# DeckCentered_PartyFrames/Heals.lua: heal calculator, event, art and colors. The
# color globals are made from client data, so only their use can be traced.
Trace-Source "$api/UnitDocumentation.lua" 'Name = "CreateUnitHealPredictionCalculator"',
    'Name = "UnitGetDetailedHealPrediction"', 'LiteralName = "UNIT_HEAL_PREDICTION"',
    'LiteralName = "UNIT_HEAL_ABSORB_AMOUNT_CHANGED"'
Trace-Source "$api/UnitHealPredictionCalculatorAPIDocumentation.lua" 'Name = "GetIncomingHeals"',
    'Name = "amountFromHealer"', 'Name = "SetIncomingHealClampMode"', 'Name = "SetIncomingHealOverflowPercent"'
Trace-Source "$api/UnitHealPredictionCalculatorSharedDocumentation.lua" 'Name = "UnitIncomingHealClampMode"',
    'Name = "MissingHealth", Type = "UnitIncomingHealClampMode"'
Trace-Source "$api/SimpleStatusBarAPIDocumentation.lua" 'Name = "SetStatusBarColor"'
$unitFrame = 'AddOns/Blizzard_UnitFrame'
Trace-Source "$unitFrame/Mainline/PartyFrameTemplates.xml" 'UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health-Status'
Trace-Source "$unitFrame/Shared/UnitFrame.xml" 'value="HEALTHBAR_MY_HEAL_PREDICTION_COLOR"',
    'value="HEALTHBAR_OTHER_HEAL_PREDICTION_COLOR"'
Trace-Source "$unitFrame/Mainline/UnitFrame.lua" 'self:RegisterUnitEvent("UNIT_HEAL_ABSORB_AMOUNT_CHANGED", unit);'
# Its absorb shields: amount, clamp, event, color, art and the widget calls.
Trace-Source "$api/UnitDocumentation.lua" 'LiteralName = "UNIT_ABSORB_AMOUNT_CHANGED"'
Trace-Source "$api/UnitHealPredictionCalculatorAPIDocumentation.lua" 'Name = "GetDamageAbsorbs"',
    'Name = "SetDamageAbsorbClampMode"'
Trace-Source "$api/UnitHealPredictionCalculatorSharedDocumentation.lua" 'Name = "MissingHealth", Type = "UnitDamageAbsorbClampMode"'
Trace-Source "$api/SimpleRegionAPIDocumentation.lua" 'Name = "SetAlphaFromBoolean"'
Trace-Source "$api/SimpleTextureBaseAPIDocumentation.lua" 'Name = "SetHorizTile"', 'Name = "SetVertTile"', 'Name = "SetBlendMode"', 'Name = "SetTexture"'
Trace-Source "$unitFrame/Shared/UnitFrame.xml" 'value="HEALTHBAR_TOTAL_ABSORB_COLOR"', 'Interface\RaidFrame\Shield-Overshield'
Trace-Source "$unitFrame/Shared/StatusBarOverlaySegment.xml" 'Interface\RaidFrame\Shield-Overlay'
Trace-Source "$unitFrame/Mainline/UnitFrame.lua" 'self.overAbsorbGlow:SetPoint("TOPLEFT", self.healthbar, "TOPRIGHT", -7, 0);'
# Auras.lua: Weakened Soul. No spell ID filters on a member's debuffs, so a group
# of short debuffs that players cast, after the removable ones.
Trace-Source "$auraDir/Blizzard_AuraContainerUtil.lua" 'C_Secrets.GetSpellAuraSecrecy(auraData.spellId) == Enum.SecrecyLevel.NeverSecret',
    'auraData.isHarmful and UnitCanAssist("player", unitToken', 'candidateFilters.excludeDispelTypes[auraData.dispelName]',
    'auraData.isFromPlayerOrPlayerPet ~= candidateFilters.isFromPlayerOrPlayerPet',
    'auraData.duration > candidateFilters.maxDuration'
Trace-Source 'AddOns/Blizzard_FrameXMLUtil/AuraUtil.lua' 'CrowdControl = "CROWD_CONTROL",', 'AuraUtil.AuraFilterNegationPrefix = "!";',
    'function AuraUtil.IsValidFilterString(filterString)'
Trace-Source "$auraDir/Blizzard_CustomAuraContainer.lua" 'assert(AuraUtil.IsValidFilterString(filterString));',
    'local function SortFlowLayoutDescriptions(a, b)'
Trace-Source "$auraDir/Blizzard_AuraContainerShared.lua" '_G.AuraContainerSortDirection'
Trace-Source "$auraDir/Blizzard_AuraContainerGroups.lua" 'local maxFrameCount = auraGroup:GetMaxFrameCount();'
Trace-Source 'AddOns/Blizzard_SharedXMLBase/AnchorUtil.lua' 'function AnchorUtil.ApplyFlowLayout(container, groups, layout)'
Trace-Source 'AddOns/Blizzard_SharedXMLBase/Color.lua' 'function CreateColor(r, g, b, a)', 'C_UIColor.GetColors()', 'envTbl[dbColor.baseTag] = color;'
# DeckCentered_PartyFrames/Status.lua: range, phase, marks, events and art.
Trace-Source "$api/UnitDocumentation.lua" 'Name = "UnitInRange"', 'Name = "checkedRange"', 'Name = "UnitPhaseReason"',
    'Name = "UnitThreatSituation"', 'Name = "UnitGUID"', 'LiteralName = "UNIT_IN_RANGE_UPDATE"', 'LiteralName = "UNIT_PHASE"',
    'LiteralName = "INCOMING_RESURRECT_CHANGED"', 'LiteralName = "INCOMING_SUMMON_CHANGED"',
    'LiteralName = "UNIT_THREAT_SITUATION_UPDATE"'
Trace-Source "$api/CurveUtilDocumentation.lua" 'Name = "EvaluateColorValueFromBoolean"'
Trace-Source "$api/IncomingSummonDocumentation.lua" 'Name = "HasIncomingSummon"', 'Name = "IncomingSummonStatus"',
    'Name = "Declined", Type = "SummonStatus"'
Trace-Source "$api/PartyInfoDocumentation.lua" 'LiteralName = "READY_CHECK"', 'LiteralName = "READY_CHECK_CONFIRM"',
    'LiteralName = "READY_CHECK_FINISHED"'
Trace-Source "$api/SimpleFrameAPIDocumentation.lua" 'Name = "RegisterUnitEvent"', 'Name = "SetIgnoreParentAlpha"'
Trace-Source "$unitFrame/Shared/CompactUnitFrame.lua" 'GetReadyCheckStatus(frame.unit)',
    'UnitHasIncomingResurrection(frame.unit)', 'atlas = "RaidFrame-Icon-Rez"', 'atlas = "RaidFrame-Icon-SummonPending"',
    'atlas = "RaidFrame-Icon-SummonAccepted"', 'atlas = "RaidFrame-Icon-SummonDeclined"'
Trace-Source 'AddOns/Blizzard_FrameXML/Mainline/ReadyCheck.lua' '"UI-LFG-PendingMark-Raid"', '"UI-LFG-ReadyMark-Raid"',
    '"UI-LFG-DeclineMark-Raid"'
Trace-Source 'AddOns/Blizzard_FrameXMLBase/Constants.lua' 'DEFAULT_READY_CHECK_STAY_TIME = 10;'
Trace-Source "$unitFrame/Mainline/PlayerFrame.xml" 'UI-HUD-UnitFrame-Player-CombatIcon'
# DeckCentered_PartyFrames: class portraits, by the game's option.
Trace-Source 'AddOns/Blizzard_SettingsDefinitions_Frame/Interface.lua' 'C_CVar.GetCVar("ReplaceOtherPlayerPortraits")'
Trace-Source "$unitFrame/Mainline/UnitFrame.lua" 'function UnitFramePortrait_Update (self)', 'GetClassAtlas(class)',
    'function UnitFrame_ShouldReplacePortrait(self)', 'GetCVarBool("ReplaceOtherPlayerPortraits")', '"PORTRAITS_UPDATED"'
Trace-Source 'AddOns/Blizzard_SharedXML/SharedConstants.lua' 'function GetClassAtlas(className)'
Trace-Source "$api/ConsoleDocumentation.lua" 'LiteralName = "CVAR_UPDATE"'
# DeckCentered/Glow.lua: the game's window glow, its settings and the level
# below tabs that it follows.
$base = 'AddOns/Blizzard_SharedXMLBase'
Trace-Source "$base/FocusEffectTemplates.xml" 'name="FrameGlowTemplate" mixin="FrameGlowMixin"', 'parentKey="GlowTexture"'
Trace-Source "$base/FocusEffects.lua" 'PortraitFrameTemplate = { atlas = "gamepad-uiframemetal-largeportrait-focus"',
    'Dialog = { atlas = "gamepad-uiframediamondmetal-focus-large"', 'return self.layoutType or self:GetParent().layoutType;',
    'r, g, b = 1, 0.9, 0.4;', 'r, g, b = 0, 0, 0;', 'r, g, b = 0.3, 0.5, 1;', 'self:SetAlpha(alpha);',
    'CVarCallbackRegistry:RegisterCallback("GamepadFocusStateColor"', 'CVarCallbackRegistry:RegisterCallback("GamepadFocusStateOpacity"'
Trace-Source 'AddOns/Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml' 'name="PortraitFrameBaseTemplate"',
    'key="layoutType" value="PortraitFrameTemplate"'
Trace-Source 'AddOns/Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua' 'frameGlow:SetFrameLevel(tabLevel - 1);'
Trace-Source "$api/UnitDocumentation.lua" 'Name = "UnitClass"', 'Name = "UnitIsHumanPlayer"', 'LiteralName = "PORTRAITS_UPDATED"'
Trace-Source "$unitFrame/Mainline/PartyFrameTemplates.xml" 'parentKey="PortraitMask" atlas="CircleMask"'
# DeckCentered_PartyFrames/Roles.lua: leader and role icons.
Trace-Source "$unitFrame/Mainline/PartyMemberFrame.lua" 'function PartyMemberFrameMixin:UpdateLeader()', 'HasLFGRestrictions()',
    'function PartyMemberFrameMixin:UpdateAssignedRoles()', 'UnitGroupRolesAssignedEnum(self:GetUnit())',
    'roleicon-tiny-tank', 'roleicon-tiny-healer', 'roleicon-tiny-dps'
Trace-Source "$unitFrame/Mainline/PartyFrameTemplates.xml" 'UI-HUD-UnitFrame-Player-Group-LeaderIcon',
    'UI-HUD-UnitFrame-Player-Group-GuideIcon', 'parentKey="RoleIcon"'
Trace-Source "$unitFrame/Camelot/PartyMemberFrame.lua" 'Role = {'
Trace-Source "$api/UnitDocumentation.lua" 'Name = "UnitIsGroupLeader"', 'Name = "UnitGroupRolesAssignedEnum"'
Trace-Source "$api/PartyInfoDocumentation.lua" 'LiteralName = "PARTY_LEADER_CHANGED"', 'LiteralName = "PLAYER_ROLES_ASSIGNED"'
# DeckCentered_Minimap/Ring.lua: the minimap, its frame art and radial bars.
$minimap = 'AddOns/Blizzard_Minimap'
Trace-Source "$minimap/Mainline/Minimap.xml" '<Frame name="MinimapCluster"', '<Minimap name="Minimap" parentKey="Minimap"',
    '<Size x="198" y="198"/>', '<Frame name="MinimapBackdrop">', '<Texture name="MinimapCompassTexture"', '<Size x="215" y="226"/>'
Trace-Source "$minimap/Camelot/Minimap.lua" 'MinimapCompassTexture:SetSize(w, h);'
Trace-Source "$api/SimpleStatusBarAPIDocumentation.lua" 'Name = "SetRenderMode"', 'Name = "SetStatusBarTexture"',
    'Name = "GetStatusBarTexture"'
Trace-Source "$api/SimpleStatusBarConstantsDocumentation.lua" 'Name = "Radial", Type = "StatusBarRenderMode"'
Trace-Source "$api/SimpleTextureBaseAPIDocumentation.lua" 'Name = "SetRadialProgressBarStartOffset"', 'where 0 is at the bottom',
    'Name = "SetBlendMode"'
Trace-Source "$api/SimpleFrameAPIDocumentation.lua" 'Name = "SetFrameStrata"', 'Name = "SetFrameLevel"'
# DeckCentered_Minimap/DeckCentered_Minimap.lua: experience and when it shows.
Trace-Source 'AddOns/Blizzard_SharedXML/GameRulesUtil.lua' 'function GameRulesUtil.CanShowExperienceBar()',
    'function GameRulesUtil.GetEffectiveMaxLevelForPlayer()'
Trace-Source 'AddOns/Blizzard_SharedXML/AccountUtil.lua' 'function GameLimitedMode_IsBankedXPActive()',
    'function GameLimitedMode_GetLevelLimit()'
Trace-Source "$api/UnitDocumentation.lua" 'Name = "UnitXP"', 'Name = "UnitXPMax"', 'LiteralName = "PLAYER_XP_UPDATE"',
    'LiteralName = "PLAYER_LEVEL_UP"', 'LiteralName = "UPDATE_EXHAUSTION"', 'LiteralName = "PLAYER_MAX_LEVEL_UPDATE"',
    'LiteralName = "UNIT_LEVEL"'
Trace-Source "$api/PlayerScriptDocumentation.lua" 'Name = "GetXPExhaustion"'
Trace-Source "$api/PaperDollInfoDocumentation.lua" 'LiteralName = "ENABLE_XP_GAIN"', 'LiteralName = "DISABLE_XP_GAIN"'
# DeckCentered_Minimap/GameBar.lua: the tracking bar containers and Edit Mode.
$tracking = 'AddOns/Blizzard_StatusTrackingBar'
Trace-Source "$tracking/Mainline/StatusTrackingBar.xml" 'parentKey="BarFrameTexture"',
    '<AnimationGroup parentKey="FadeInAnimation" looping="NONE" setToFinalAlpha="true"',
    'name="MainStatusTrackingBarContainer"', 'name="SecondaryStatusTrackingBarContainer"'
Trace-Source "$tracking/Shared/StatusTrackingBarConstants.lua" 'StatusTrackingBarInfo.BarsEnum = {', 'Experience = 4,'
Trace-Source "$tracking/Shared/StatusTrackingManager.lua" 'function StatusTrackingBarContainerMixin:ApplyPendingBarToShow()',
    'self.shownBarIndex = self.pendingBarToShowIndex;', 'return self.bars[self.shownBarIndex];'
Trace-Source "$tracking/Mainline/StatusTrackingManagerOverrides.lua" 'self.bars[barIndex] = bar;',
    'function StatusTrackingBarContainerMixin:UpdateDividers(numSegments)', 'self.HorizontalDividersPool = CreateFramePool(',
    'return GameRulesUtil.CanShowExperienceBar();'
Trace-Source "$tracking/Mainline/ExpBar.xml" '<Button parentKey="ExhaustionTick"', '<OnEnter method="OnEnter"/>'
Trace-Source "$api/SimpleScriptRegionAPIDocumentation.lua" 'Name = "IsProtected"', 'Name = "IsMouseClickEnabled"',
    'Name = "IsMouseMotionEnabled"', 'Name = "SetMouseClickEnabled"', 'Name = "SetMouseMotionEnabled"'
Trace-Source "$edit/Shared/EditModeManager.lua" 'EventRegistry:TriggerEvent("EditMode.Enter");',
    'EventRegistry:TriggerEvent("EditMode.Exit");'
Trace-Source 'AddOns/Blizzard_SharedXMLBase/CallbackRegistry.lua' 'function CallbackRegistryMixin:RegisterCallback(event, func, owner, ...)'
Trace-Source 'AddOns/Blizzard_SharedXMLBase/Pools.lua' 'function ObjectPoolMixin:EnumerateActive()'
# DeckCentered_Minimap/RadialEntry.lua: the radial's page, places and aim.
Trace-Source "$radial.lua" 'self.mainMenuPages = {', '"time",', '"calendar",', '"pvp",', 'segment.radial = self;',
    'self.currentIndex = 0;', 'self.lastDistanceSq = distanceSq;', 'self.isCancelled = true', 'self.currentPage = radial;',
    'GamepadMode.CreateBindingGroup("RadialBindings");', 'TriggerEvent("Gamepad.HideMainMenu")',
    'self.SegmentHighlight:SetDesaturated(not segment:IsEnabled());', 'function GamepadRadialSegmentMixin:IsEnabled()',
    'function GamepadRadialSegmentMixin:GetIconOffset(kind)', 'function GamepadRadialSegmentMixin:GetIconLabelAnchor()'
Trace-Source "$radial.xml" 'parentKey="SegmentHighlight"'
Trace-Source "$restricted/RestrictedFrames.lua" 'function HANDLE:Hide(skipAttr)'
Trace-Source 'AddOns/Blizzard_SharedXML/Mainline/InputUtil.lua' 'function InputUtil.IsGamepadUIEnabled()'
# DeckCentered_Minimap/Drawer.lua and Icons.lua: the addon drawer, its entries,
# their order and what a click gives them.
$compartment = "$minimap/Mainline/AddonCompartment.lua"
Trace-Source "$minimap/Camelot/AddonCompartment.xml" 'name="AddonCompartmentFrame"', 'key="menuPoint" type="string" value="TOPRIGHT"'
Trace-Source $compartment 'self.registeredAddons = { };', 'table.sort(self.registeredAddons, SortAddons);',
    'strcmputf8i(C_StringUtil.StripHyperlinks(addonData1.text)', 'texture:SetSize(16, 16);',
    'button:SetOnEnter(addonData.funcOnEnter);', 'button:SetOnLeave(addonData.funcOnLeave);',
    'C_AddOns.GetAddOnMetadata(addonIndex, "AddonCompartmentFunc")', 'addonData.text = title;',
    'menuInputData.buttonName', 'function AddonCompartmentMixin:RegisterAddon(addonData)',
    'function AddonCompartmentMixin:UpdateDisplay()', 'self:SetShown(featureEnabled and (addonCount > 0));'
Trace-Source "$api/AddOnsDocumentation.lua" 'Name = "GetNumAddOns"', 'Name = "GetAddOnMetadata"', 'Name = "GetAddOnInfo"'
Trace-Source "$api/UITimerDocumentation.lua" 'Name = "NewTicker"'
Trace-Source "$api/SimpleFrameAPIDocumentation.lua" 'Name = "GetNumChildren"', 'Name = "GetChildren"'
# DeckCentered/List.lua: the drawer menu's place, background, rows and sounds.
$menu = 'AddOns/Blizzard_Menu'
Trace-Source "$menu/DropdownButton.xml" 'key="menuRelativePoint" type="string" value="BOTTOMLEFT"'
Trace-Source "$menu/Blizzard_Menu.toc" '[Family]\MenuVariants.lua', 'Camelot\Menu.xml'
Trace-Source "$menu/Camelot/Menu.xml" 'key="minimumElementWidth" type="number" value="50"'
Trace-Source "$menu/Mainline/MenuVariants.lua" 'function MenuVariants.GetDefaultMenuMixin()', 'return MenuStyle1Mixin;'
Trace-Source "$menu/Mainline/MenuTemplates.lua" 'function MenuStyle1Mixin:Generate()', 'local background = self:AttachTexture();',
    'background:SetAtlas("common-dropdown-bg");', 'function MenuStyle1Mixin:GetInset()',
    'function MenuStyle1Mixin:GetChildExtentPadding()'
Trace-Source "$menu/MenuVariants.lua" 'fontString:SetHeight(20);',
    'highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight");', 'highlight:SetBlendMode("ADD");',
    'function MenuVariants.GetButtonSoundKit()', 'return SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON;',
    'function MenuVariants.GetDropdownOpenSoundKit()', 'function MenuVariants.GetDropdownCloseSoundKit()',
    'return SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF;'
Trace-Source "$menu/Compositor.lua" 'fontString:SetFontObject("GameFontHighlight");'
Trace-Source "$menu/Menu.lua" 'local strata = "FULLSCREEN_DIALOG";', 'self.footer:AddStandardSelectPrompt();',
    'self.footer:AddStandardBackPrompt(FRAME_ACTION_CLOSE);', 'function MenuManagerProxyMixin:IsAnyMenuOpen()'
Trace-Source "$menu/MenuTemplates.lua" 'button.customSmartNavOffsetX = 0;'
# The list's controller pointer and button hints.
Trace-Source "$nav/SmartNavigation.xml" '<Frame name="SmartNavigation" parent="UIParent"', '<Size x="32" y="32" />',
    'atlas="gamepad-largecursor-white" useAtlasSize="true" scale="0.8"', '<Color color="GAMEPAD_SMARTNAV_CURSOR_COLOR"/>',
    'offsetX="4" offsetY="0"'
Trace-Source "$nav/SmartNavigation.lua" 'self:SetPoint("RIGHT", self.currentButton, "LEFT", xOffset, yOffset);'
$prompts = "$shared/InputPrompts"
Trace-Source "$shared/PromptedBindings/PromptedBindingFooter.lua" 'optionalLabel or ACTION_LABEL_SELECT;',
    'local KEYS_IN_SORT_ORDER =',
    'self.inputLegend:SetPoint("TOPLEFT", self.parentFrame, "BOTTOMLEFT", self.xOffset, self.yOffset);'
Trace-Source "$prompts/InputLegendPromptGroup.lua" '"gamepad-footer-slot-frameneutral"', '"gamepad-footer-slot-bg"',
    'local LEGEND_BACKGROUND_PADDING = 10;', 'local STANDARD_PROMPT_PADDING = 15;', 'local ICON_SIZE = 24;'
Trace-Source "$prompts/InputPrompts.xml" 'name="InputPromptOneIconWithTextTemplate"', 'inherits="GameFontNormal"'
Trace-Source "$prompts/InputPrompts.lua" 'local TEXT_LEFT_PADDING_FOLLOWING_ICON = 4;'
$icons = 'AddOns/Blizzard_SharedXML/Shared/InputIcons/InputIconTexture.lua'
Trace-Source $icons 'function InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture(buttonKey, variant)',
    'texture:SetPoint("TOPLEFT", -5, 5);'
# DeckCentered_FiveSecondRule: the player frame's mana bar and vehicle art.
$playerFrame = "$unitFrame/Mainline/PlayerFrame"
Trace-Source "$unitFrame/Blizzard_UnitFrame.toc" '[Family]\PlayerFrame.lua', '[Game]\PlayerFrame.lua', '[Family]\PlayerFrame.xml'
Trace-Source "$playerFrame.xml" '<StatusBar parentKey="ManaBar"', '<Size x="124" y="10"/>'
Trace-Source "$playerFrame.lua" 'function PlayerFrame_GetManaBar()', 'function PlayerFrame_UpdateArt(self)',
    'PlayerFrame_ToVehicleArt(self);', 'PlayerFrame_ToPlayerArt(self);',
    'function PlayerFrame_ToVehicleArt(self, vehicleType)', 'function PlayerFrame_ToPlayerArt(self)'
Trace-Source "$unitFrame/Mainline/UnitFrame.lua" 'self.unit = unit;'
# Its casts and their mana cost.
Trace-Source "$api/UnitDocumentation.lua" 'LiteralName = "UNIT_SPELLCAST_SUCCEEDED"', 'LiteralName = "UNIT_DISPLAYPOWER"',
    'Name = "UnitPowerType"'
Trace-Source "$api/SystemDocumentation.lua" 'LiteralName = "PLAYER_ENTERING_WORLD"'
Trace-Source "$api/SpellDocumentation.lua" 'Name = "GetSpellPowerCost"'
Trace-Source "$api/SpellSharedDocumentation.lua" 'Name = "SpellPowerCostInfo"', 'Name = "type", Type = "PowerType"',
    'Name = "cost", Type = "number"'
Trace-Source "$api/PowerTypeConstantsDocumentation.lua" 'Name = "Mana", Type = "PowerType", EnumValue = 0'
# The marker: the cast bar's picture on a bar the client animates.
Trace-Source "$api/DurationUtilDocumentation.lua" 'Name = "CreateDuration"'
Trace-Source "$api/LuaDurationObjectAPIDocumentation.lua" 'Name = "SetTimeFromStart"'
Trace-Source "$api/SimpleStatusBarAPIDocumentation.lua" 'Name = "SetTimerDuration"', 'Name = "direction", Type = "StatusBarTimerDirection"',
    'Name = "SetStatusBarTexture"', 'Name = "GetStatusBarTexture"', 'Name = "SetStatusBarColor"'
Trace-Source "$api/SimpleStatusBarConstantsDocumentation.lua" 'Name = "Immediate", Type = "StatusBarInterpolation"',
    'Name = "RemainingTime", Type = "StatusBarTimerDirection"'
Trace-Source "$api/UITimerDocumentation.lua" 'Name = "NewTimer"'
Trace-Source "$api/TextureUtilsDocumentation.lua" 'Name = "GetAtlasInfo"'
Trace-Source "$api/SimpleTextureBaseAPIDocumentation.lua" 'Name = "SetAtlas"'
Trace-Source 'AddOns/Blizzard_UIPanels_Game/Mainline/CastingBarFrame.xml' 'atlas="ui-castingbar-pip"', '<Size x="8" y="20"/>'
# DeckCentered_ActionBar: the label that carries a macro's name.
Trace-Source "$bars/ActionBarButton.xml" 'name="GamepadActionBarButtonTemplate" inherits="ActionBarButtonTemplate"'
Trace-Source 'AddOns/Blizzard_ActionBar/Mainline/ActionButtonTemplate.xml' 'name="$parentName" parentKey="Name"',
    'name="ActionBarButtonTemplate" inherits="ActionButtonTemplate, ActionBarButtonCodeTemplate"'
Trace-Source 'AddOns/Blizzard_ActionBar/Shared/ActionButton.lua' 'local actionName = self.Name;',
    'actionName:SetText(C_ActionBar.GetActionText(action));'
Trace-Source "$api/SimpleRegionAPIDocumentation.lua" 'Name = "GetAlpha"', 'Name = "SetAlpha"'
# DeckCentered/WindowInput.lua: what a window's keys did before, and the stick.
Trace-Source 'AddOns/Blizzard_FrameXML/Mainline/CoinPickupFrame.lua' 'GetBindingAction(key)'
Trace-Source "$api/InputDocumentation.lua" 'Name = "IsKeyDown"'
Trace-Source "$api/GamePadDocumentation.lua" 'Name = "GetActiveDeviceID"', 'Name = "GetDeviceMappedState"',
    'Name = "StickIndexToConfigName"'
# DeckCentered_Questie: the controller keys beyond those above.
Trace-Source 'AddOns/Blizzard_SharedXML/Shared/GamepadConstants.lua' 'GAMEPAD_DPAD_TOP = ', 'GAMEPAD_DPAD_BOTTOM = ',
    'GAMEPAD_DPAD_LEFT = ', 'GAMEPAD_DPAD_RIGHT = ', 'GAMEPAD_FACE_BOTTOM = ', 'GAMEPAD_FACE_RIGHT = ',
    'GAMEPAD_FACE_LEFT = ', 'GAMEPAD_FACE_TOP = ', 'GAMEPAD_SHOULDER_LEFT = ', 'GAMEPAD_SHOULDER_RIGHT = ',
    'GAMEPAD_TRIGGER_LEFT = ', 'GAMEPAD_TRIGGER_RIGHT = ', 'GAMEPAD_MENU_LEFT = ', 'GAMEPAD_DPAD = '
# The talents' prompt for the D-pad.
Trace-Source 'AddOns/Blizzard_PlayerSpells/Blizzard_PlayerSpellsFrame.lua' 'CreatePromptedBinding(GAMEPAD_DPAD, nil, FRAME_ACTION_NAVIGATE);'
# Its lists: rows, their entries and scrolling. A list's data is an index range,
# which cannot look an entry up.
$scroll = 'AddOns/Blizzard_SharedXML/Shared/Scroll'
Trace-Source "$scroll/ScrollBox.lua" 'AlignBegin = 0,', 'AlignNearest = -1,', 'function ScrollBoxBaseMixin:GetScrollTarget()',
    'function ScrollBoxBaseMixin:SetScrollPercentage(scrollPercentage, noInterpolation)',
    'function ScrollBoxBaseMixin:HasScrollableExtent()', 'function ScrollBoxBaseMixin:GetDerivedScrollRange()',
    'function ScrollBoxListMixin:GetDataProviderSize()', 'self:TriggerEvent(ScrollBoxListMixin.Event.OnInitializedFrame',
    'function ScrollBoxListMixin:ScrollToElementDataIndex(dataIndex, alignment, offset, noInterpolation)'
Trace-Source "$scroll/ScrollController.lua" 'function ScrollControllerMixin:GetScrollPercentage()'
Trace-Source "$scroll/ScrollBoxListView.lua" 'frame.GetElementData = function(self)',
    'frame.GetElementDataIndex = function(self)'
Trace-Source 'AddOns/Blizzard_SharedXML/IndexRangeDataProvider.lua' 'function IndexRangeDataProviderMixin:GetSize()'
Trace-Source "$scroll/ScrollTemplates.lua" 'function ScrollingEditBoxMixin:GetScrollBox()'
# The search field's cross, the keyboard focus, the hover and the dropdown.
Trace-Source 'AddOns/Blizzard_SharedXML/Shared/InputBox/InputBoxTemplates.xml' 'name="SearchBoxTemplate"',
    'parentKey="clearButton"'
Trace-Source 'AddOns/Blizzard_Game/Mainline/EventImplementation.lua' 'GetCurrentKeyBoardFocus()'
Trace-Source "$api/SimpleScriptRegionAPIDocumentation.lua" 'Name = "IsMouseMotionFocus"'
Trace-Source "$api/SimpleFrameAPIDocumentation.lua" 'Name = "LockHighlight"'
Trace-Source "$api/InputDocumentation.lua" 'Name = "GetCursorPosition"'
Trace-Source "$menu/DropdownButton.lua" 'function DropdownButtonMixin:SetupMenu(generator)', 'self.menuGenerator = generator;',
    'function DropdownButtonMixin:IsMenuOpen()'
Trace-Source "$menu/MenuUtil.lua" 'CreateButton = MenuUtil.CreateButton,', 'CreateDivider = MenuUtil.CreateDivider,'
Trace-Source "$menu/Menu.lua" 'function BaseMenuDescriptionMixin:SetScrollMode(maxScrollExtent)'
# Where its button icons go at the tabs, and the map it steps aside for.
Trace-Source "$shared/Tab/TabIndicators.lua" 'self.LeftTabButton:SetPoint("BOTTOM", firstTab, "TOP", 0, 0);',
    'self.RightTabButton:SetPoint("TOP", lastTab, "BOTTOM", 0, 0);',
    'self.LeftTabButton:SetPoint("RIGHT", firstTab, "LEFT", 0, 0);'
# The sizes of its button icons: the Character window's tab hints and the
# talents' search field.
$camelot = 'AddOns/Blizzard_UIPanels_Game/Camelot'
Trace-Source "$shared/Tab/TabIndicators.xml" 'name="GamepadTabIndicatorButtonTemplate"', '<Size x="26" y="26" />'
Trace-Source "$camelot/CharacterFrame.xml" 'inherits="GamepadTabIndicatorsTemplate"', '<KeyValue key="isVertical" value="true" type="boolean"/>'
Trace-Source "$camelot/CharacterFrame.lua" 'CharacterFrame.TabIndicators:SetUpTabs(CharacterFrame.ModeTabs.Tabs);',
    'PaperDollFrame.TabIndicators:SetUpTabs(PaperDollSidebarTabs.Tabs, reverse);'
Trace-Source 'AddOns/Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.xml' 'parentKey="SearchBoxIcon"',
    '<Size x="22" y="22"/>', '<Anchor point="RIGHT" relativeKey="$parent.SearchBox" relativePoint="LEFT" x="-7" y="0" />'
Trace-Source "$api/TextureUtilsDocumentation.lua" 'Name = "GetAtlasInfo"'
Trace-Source "$api/RestrictedActionsDocumentation.lua" 'Name = "InCombatLockdown"'
Trace-Source 'AddOns/Blizzard_WorldMap/Blizzard_WorldMap.xml' '<Frame name="WorldMapFrame"'
# The game's menu glow, radial sounds and disabled art, on DeckCentered's list,
# wheels (WheelRing.lua) and radial entry (DeckCentered_Minimap/RadialEntry.lua).
Trace-Source "$base/FocusEffects.lua" 'MenuProxyTemplate = { atlas = "gamepad-menuproxy-focus-prototype"'
Trace-Source 'AddOns/Blizzard_SharedXML/Mainline/SoundKitConstants.lua' 'GAMEPAD_RADIAL_MENU_OPEN =',
    'GAMEPAD_RADIAL_MENU_CLOSE =', 'GAMEPAD_RADIAL_MENU_TAB_OVER =', 'GAMEPAD_RADIAL_MENU_HIGHLIGHT ='
Trace-Source "$radial.lua" 'PlaySound(SOUNDKIT.GAMEPAD_RADIAL_MENU_OPEN);', 'PlaySound(SOUNDKIT.GAMEPAD_RADIAL_MENU_CLOSE);',
    'SOUNDKIT.GAMEPAD_RADIAL_MENU_TAB_OVER', 'SOUNDKIT.GAMEPAD_RADIAL_MENU_HIGHLIGHT',
    'SegmentHighlight:SetDesaturated(', 'function GamepadRadialMixin:PositionDisabledHighlight(segment)',
    'segment.SegmentDisabled:SetPoint("CENTER", self.Background, xPos, yPos);',
    'function GamepadRadialSegmentMixin:GetSegmentRotationAndOffset()', 'local width, height = 38, 38;'
Trace-Source "$radial.xml" 'parentKey="SegmentDisabled" atlas="gamepad-radial-menu-disabled" useAtlasSize="true"'
# The game's words, by a caller of each.
Trace-Source 'AddOns/Blizzard_Channels/Mainline/ChannelFrame.lua' 'nil, ACTION_LABEL_SELECT)', 'nil, FRAME_ACTION_BACK)',
    'nil, FRAME_ACTION_CLOSE)'
Trace-Source 'AddOns/Blizzard_PlayerSpells/Blizzard_PlayerSpellsFrame.lua' 'FRAME_ACTION_NAVIGATE'
Trace-Source 'AddOns/Blizzard_Collections/Mainline/Blizzard_MountCollection.lua' 'button2 = NO,'
Trace-Source "$unitFrame/Shared/CompactUnitFrame.lua" 'frame.statusText:SetText(DEAD);', 'frame.statusText:SetText(PLAYER_OFFLINE);'
# DeckCentered_PartyFrames: the game's unit tooltip and its guard.
Trace-Source "$unitFrame/Mainline/UnitFrame.lua" 'function UnitFrame_OnEnter (self)', 'function UnitFrame_OnLeave (self)',
    'function UnitFrame_UpdateTooltip (self)', 'self.UpdateTooltip = UnitFrame_UpdateTooltip;', 'UNIT_POPUP_RIGHT_CLICK'
Trace-Source "$api/SecretPredicateAPIDocumentation.lua" 'Name = "ShouldUnitIdentityBeSecret"'
Trace-Source "$api/UnitDocumentation.lua" 'Name = "UnitName"'
Write-Output 'Static evidence only. Verify API contracts, runtime loading, input delivery and taint separately.'
