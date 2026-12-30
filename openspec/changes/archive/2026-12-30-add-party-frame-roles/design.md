# Design

## Context

Facts from Gethe/wow-ui-source `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac` (Forever 1.60.1, 71619). Paths are relative to `Interface/AddOns/`. `UF` is `Blizzard_UnitFrame`. `Blizzard_UnitFrame.toc` loads `Mainline/PartyMemberFrame.lua`, `Camelot/PartyMemberFrame.lua` and `Mainline/PartyFrameTemplates.xml` on Forever.

### The portrait setting

| | |
| --- | --- |
| CVar | `ReplaceOtherPlayerPortraits`, a checkbox |
| English label | "Replace Player Frame Portraits" (`REPLACE_OTHER_PLAYER_PORTRAITS`), tooltip "Replace other player unit frame portraits with class icons" |
| German label | "Spielerfensterporträts ersetzen" |
| Place | Options, Interface, section Display: `Blizzard_SettingsDefinitions_Frame/Interface.lua:114-117` |
| Own portrait | separate `ReplaceMyPlayerPortrait`, "Replace My Frame Portrait" (`Interface.lua:119-122`) |

The labels are global strings 51310 and 51311 of build 1.60.1.71619 (wago.tools `GlobalStrings`, enUS and deDE), not part of the UI source. The settings row exists only if the CVar does (`Interface.lua:115`); both CVar names are in the installed `Wow.exe` 1.60.1.71619.

`UnitFrame_ShouldReplacePortrait` (`UF/Mainline/UnitFrame.lua:1060-1071`) applies `ReplaceMyPlayerPortrait` to your own unit and `ReplaceOtherPlayerPortraits` to every other human player, and neither to anyone else (`UnitIsHumanPlayer`). Party members get this because `PartyMemberFrameMixin:Setup` calls `UnitFrame_Initialize` with its portrait (`UF/Mainline/PartyMemberFrame.lua:344`). So party frames follow `ReplaceOtherPlayerPortraits`.

`UnitFramePortrait_Update` (`UnitFrame.lua:182-197`) takes the class from `UnitClass` and sets the atlas `GetClassAtlas(class)`, which is `classicon-<class>` (`Blizzard_SharedXML/SharedConstants.lua:44-46`), at the portrait's own size. Without a class it uses `SetPortraitTexture`. The party portrait is 37x37 at 7,-6 and always under the `CircleMask` atlas (`UF/Mainline/PartyFrameTemplates.xml:86-100`). Blizzard reacts to the setting through `Settings.SetOnValueChangedCallback` (`UnitFrame.lua:1073-1090`) and to `PORTRAITS_UPDATED` (`UnitFrame.lua:85`, `:227`). An addon hears the CVar through `CVAR_UPDATE` with the CVar's name (`Blizzard_APIDocumentationGenerated/ConsoleDocumentation.lua:176`).

### Leader

`PartyMemberFrameMixin:UpdateLeader` (`PartyMemberFrame.lua:522-538`): if `UnitIsGroupLeader(unit)`, the guide icon when `HasLFGRestrictions()`, else the leader icon. The classic party frame has no assistant icon. Atlases `UI-HUD-UnitFrame-Player-Group-LeaderIcon` and `-GuideIcon`, 16x16, anchored with their bottom to the frame's top at x -10, y -6 (`PartyFrameTemplates.xml:302-311`). Updated on `GROUP_ROSTER_UPDATE` and `PARTY_LEADER_CHANGED` (`PartyMemberFrame.lua:386`, `:650-656`).

### Role

`PartyMemberFrameMixin:UpdateAssignedRoles` (`PartyMemberFrame.lua:555-571`): `UnitGroupRolesAssignedEnum(unit)` against `Enum.LFGRole` Tank, Healer and Damage, atlases `roleicon-tiny-tank`, `-healer` and `-dps`, any other answer hides the icon. The icon is 12x12 (`PartyFrameTemplates.xml:323-328`) at TOPRIGHT x -5, y -7 (`UF/Camelot/PartyMemberFrame.lua:5-8`, applied at `UF/Mainline/PartyMemberFrame.lua:175`). Updated on `GROUP_ROSTER_UPDATE` and `PLAYER_ENTERING_WORLD` (`:644-656`).

Forever does assign roles, but only when somebody chooses one: "Set role" in the unit menu (`Blizzard_UnitPopup/Camelot/UnitPopupMenus.lua:20`, `:36`, `:79`; `Blizzard_UnitPopupShared/UnitPopupSharedButtonMixins.lua:3579-3614`), the role poll (`Blizzard_FrameXML/Mainline/RolePoll.lua`, loaded by `Blizzard_FrameXML.toc` for every game type) and the group finder listing (`Blizzard_GroupFinder_VanillaStyle/Blizzard_LFGVanilla_Listing.lua:581-594`, loaded on camelot). Many parties will have no roles, and then there are no icons.

### Secrecy

`Blizzard_APIDocumentationGenerated/UnitDocumentation.lua`: `UnitClass` (`:911-927`), `UnitGroupRolesAssignedEnum` (`:1334-1347`) and `UnitIsGroupLeader` (`:2039-2053`) are `SecretWhenUnitIdentityRestricted`. `UnitClass` may return nothing. `UnitIsHumanPlayer` (`:2056-2069`) has no secrecy flag. `HasLFGRestrictions` is undocumented.

## Goals / Non-Goals

**Goals:**

- Show what Blizzard's classic party frame shows for leader, role and portrait.
- Cover no name, bar, aura icon, mark or badge.

**Non-Goals:**

- No class icon for yourself (there is no own frame), no setting of the module's own for portraits.
- No assistant icon, no setting a role from the frames.
- No change to clicks, D-pad targeting or combat deferral.

## Decisions

### From the user

- Leader and role icons, and Blizzard's "replace player frame portaits" setting is respected (2026-12-30).

### From the lead

- Follow exactly what Blizzard does for party members; no switch of the module's own for portraits.
- Leader and role icons belong to the switch "Party frame status marks"; no new switch.
- Dead or offline members keep both icons, and a class icon is desaturated like the portrait.
- Start from Blizzard's positions; cover no name, bar, aura icon, mark or badge, stay readable on a Steam Deck, and keep the space right of a column frame free.
- Every possibly secret answer is checked with `issecretvalue` before any use; unknown shows nothing, and the normal portrait stays.

### Planner choices

- **The setting meant is `ReplaceOtherPlayerPortraits`.** Its English label is word for word what the user wrote, and it is the one Blizzard applies to party members.
- **Leader and role icons fade with an out-of-range frame.** They describe the member, as name and portrait do, and Blizzard's `PartyMemberOverlay` fades with its frame. The ready check, summon, resurrection and aggro marks stay unfaded because they ask for action. Alternative: put them on the unfaded mark frame. Rejected: two bright icons on every faded frame would weaken the fade.
- **Role icon at Blizzard's place and size**, 12x12 at TOPRIGHT -5,-7. It spans x 103 to 115 and y 7 to 19 below the top: right of the name (48 to 103), above the health bar (from 20), below the debuff line (ends at 3).
- **Leader and guide icon move** to the portrait's upper left, 16x16 at TOPLEFT -2,-3 (x -2 to 14, y 3 to 19), mirroring the aggro badge. Blizzard's place (x 42 to 58, 10 above to 6 below the top) lies under the row's debuff line, which ends at 3 below the top. The new place is left of the mark's slot (from x 14.5), above the badge (from y 29) and below the debuffs. One place serves row and column. Alternative: Blizzard's place in the column only. Rejected: the icon would move with the layout for no gain.
- **Both icons sit on one frame of their own** above the frame art, a child of the button, so they fade with it and the switch hides them at once, also in combat.
- **Blizzard's `CircleMask` on the portrait, always**, as in the party template. A class icon atlas is square without it.
- **The role also follows `PLAYER_ROLES_ASSIGNED`**, in addition to the events Blizzard's classic frame uses, so a role change shows even without a roster update.
- **`HasLFGRestrictions` absent or secret counts as unrestricted**: the leader is known, so the leader icon shows.
- **A missing API removes only its own icon.**

## Risks / Trade-offs

- [The icons are the game's small 16x16 art, the role at 12x12] → Blizzard's sizes; larger ones would cover the name. Readability on a Steam Deck can only be judged in the client.
- [The leader icon covers the portrait's upper left corner] → mostly outside the round picture.
- [The game keeps class, leader or role secret in instances] → no icon and the normal portrait.
- [`CVAR_UPDATE` does not fire for this CVar in the client] → the portrait changes at the next refresh of the member; the client check covers it.
