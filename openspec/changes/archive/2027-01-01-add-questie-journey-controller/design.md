# Design

## Context

See [proposal.md](proposal.md) for the motivation. The facts below come from reading Questie 12.23.0, Questie Gamepad 0.5.16 and the Forever UI source 1.60.1 (71619). Nothing was tried in the client when they were read; what the player has confirmed there since is in the module's README.

**Questie's window**

- `QuestieJourneyFrame` is global and created when first opened. Its pages, tabs and trees are locals of Questie's files; `QuestieLoader:ImportModule` is global but internal, and returns an empty module for an unknown name.
- Nearly every control is an ordinary `Button` with an `OnClick`. The side tabs' buttons are global: `QuestieJourneyFrame_Tab_quests_Button`, `..._history_Button` and `..._settings_Button`. The settings tab is on the left edge and closes the window.
- The list and the details are `WowScrollBoxList`s. Only rows on screen have frames, and frames are reused. A list row's element data is its index.
- A list row draws hover from `OnEnter` and `OnLeave` (`Options_List_Hover`) and the selected entry with `Options_List_Active`, which wins when both apply. Updating a row resets its hover to the real mouse. Other controls use a `HIGHLIGHT` layer, `OnEnter`, or both.
- Every quest selected in the list is remembered for Back. Some rows open another page instead.
- Show Map exists only in the details, as the field `ShowMap` of a row. It calls `C_Map.OpenWorldMap`, which is refused in combat. The window stays open, in the `FULLSCREEN_DIALOG` strata above the map.
- Questie hides the window when combat starts and shows it again afterwards if it was open.
- History's filter is a `WowStyle1DropdownTemplate`. Its generator lists the choices only while the menu opens or is open.
- The question before deleting a note is a frame of Questie's own with `Button1` and `Button2`, found through `QuestiePopup.FindVisible`. It already answers No to B.

**The game and this project**

- Character, Inspect and Legacy windows show LB above the first side tab and RB below the last, from `GamepadTabIndicatorsTemplate` with `isVertical`. That template activates bindings of the game's own system. L2 and R2 normally switch between focused windows.
- The spellbook, the talents and the Legacy window put the cursor into their search box with Select (`GAMEPAD_MENU_LEFT`, View on the Steam Deck) and show its icon there. The talents also leave the box with it. Outside windows the game uses Select to focus its UI.
- A game menu opened from our code took no input and was followed by a blocked action (archived change `add-addon-drawer-access`). Our windows never join the game's focus handling.
- `BindingOwner.lua` is the only place that takes override bindings. `InputState.lua` says what blocks input. `List.lua` shows the working pattern: bind held keys only once released, give keys back only once let go.
- Questie Gamepad binds buttons for its tracker and map journal while they are active. It is GPL-3.0 and only evidence here.

## Goals / Non-Goals

**Goals:**

- Act only through Questie's own controls, so that its rules, sounds and saved data stay its own.
- Find controls by what they are at the moment of the press, so that refreshes and reused rows cannot send a press to the wrong quest.
- Fail to "mouse only", never to a stuck controller.

**Non-Goals:**

- No general controller support for any addon's window, and no interface for other authors.
- No use of Questie's page and tree tables, which are not reachable.

## Decisions

### Decisions of the user

Made during intent grounding on 2026-12-31.

| # | Decision | Condition or reason | Supersedes |
| --- | --- | --- | --- |
| U1 | Make Questie's My Journey window usable by controller. | First request. | |
| U2 | Cover the whole window, including History, notes, side tabs and the link to the settings. | Moving and resizing stay with the mouse. | |
| U3 | Build it as a new DeckCentered module. | Chosen over a contribution to Questie. The user was told that a Questie update can break it. | |
| U4 | Details change as the highlight moves. | Chosen over the recommended A. | |
| U5 | The window takes the controller as soon as it opens. | Chosen over a separate button press. | |
| U6 | B goes from the details to the list, then closes. Questie's Back is on Y. | Chosen over walking back through Questie's history and over always closing. | |
| U7 | L1/R1 for the zones and L2/R2 for the side tabs, with the note "LB RB side tabs copy blizzard legends". | Pick and note disagreed, so it was asked again. | |
| U8 | X in the quest list is Show Map. | Chosen over Hide from map and Search. | |
| U9 | LB/RB switch the side tabs and LT/RT the zone tabs, with legends as in the Character window. | Answer to the repeated question. | U7 |
| U10 | After Show Map the window hides and returns when the map closes. | Chosen over closing it and over leaving it in front. | |
| U11 | Details do not move with the list; A selects. | Correction after the summary. | U4 |
| U12 | The whole plan was confirmed and this change requested. | Presented as a summary with U1 to U11. | |
| U13 | The highlight uses Questie's own mouse hover. | The user pointed out that hover and selection already look different. | A marking of our own |
| U14 | The controller's Select button goes to the search. | Request after the change was written. | |
| U15 | The D-pad does not reach the side tabs or the settings tab; LB and RB switch the side tabs and the settings stay with the mouse. | After trying 27fc5ce in the client: in the game's Character window the D-pad does not reach the side tabs. | U2 for the settings tab |
| U16 | A window that has the controller glows as the game's own windows do, with the game's settings for the glow. | After trying 25f0ddd in the client the player missed the golden glow and took it to be a setting of the game. | |
| U17 | The footer shows the D-pad as "Navigate", as the game's talents window does. | On the D-pad staying in the details: "yes, add dpad Navigate hint like blizzard talent window hint". | |
| U18 | The zone tabs, and the search field with them, move to make room for the button hints. | On 25f0ddd: "looks too small, can we move tabs to make more space?" | Not moving Questie's frames, for My Journey's header row |
| U19 | The button hints have the game's own sizes. | On 25f0ddd: "RB LB Legends are too small, use exact size as blizzard". | The 16 wide icons of 2ab7bdd |
| U20 | The rules for hint size, placement and choice are a capability of their own. | "can we add specs for hint size placement and hints?" | |
| U21 | The window glow is a rule for every DeckCentered module. | "my goal is that all addons match blizzards visual style, for example the window glow" | |

### Decisions of the agent

**One home for the look.** `native-look` holds the glow for every DeckCentered window; `questie-journey` keeps which of My Journey's windows have it. It covers what the core draws: portrait windows and dialogs. The game's radial has no glow, so neither have the wheels. The game's menus glow and the controller list does not; the rule says so instead of the code changing.

**One home for the hint rules.** `controller-hints` holds what any DeckCentered window's hints do; `questie-journey` keeps only what My Journey adds. Where the code differs, the rule says so instead of the code changing: the controller list's footer has no "Navigate" (`addon-drawer`), labels other than "Navigate" may be a module's own words, as My Journey's are, and hints at controls are not held on the screen. Wheels stay with `controller-wheel`, whose page prompts follow the native radial and scale with the wheel. Select works on History but has no hint there, as its hint belongs at the search field, and the footer stays below My Journey while a dialog has the controller. The footer offers X on every quest of the list: whether Questie has a map for one shows only in its details once it is selected, and X on a selected quest without a map does nothing. The scenario "Window at the edge of the screen" is visible only in the client: the tests check only that the footer is clamped to the screen.

**A package `DeckCentered_Questie`.** It requires the core and names Questie as an optional dependency, so it loads without it. The preference is `journeyController` in `DeckQuestieDB`, true unless saved as false. The name leaves room for other Questie windows. Making it part of the Minimap module, which opens the window, would tie two unrelated switches together.

**The core holds the input, the module knows the window.** A new core file, `WindowInput.lua`, gives modules one session per window: which keys, what each press does, the footer's prompts, right stick scrolling and when to let go. It uses `BindingOwner`, `InputState`, the wheel's stick capture and `WheelGlyph`, and registers as a surface so that wheel, list and window cancel one another. The footer is taken out of `List.lua` and shared. Like the list it is for DeckCentered modules only. Letting the module take bindings itself would break the rule of one binding owner.

**The module names another addon's buttons.** The game binds its own controller keys as priority overrides of `UIParent`, and so does Questie Gamepad from its frames. Between two of those the later one is expected to win, so binding over Questie Gamepad's button would show no conflict, and the two cannot be told apart from the game's own. The session therefore takes a pattern of binding actions and takes no key while one of its keys has a matching action; the module passes `^CLICK QuestieForeverGamepad`. A binding set over one of the keys while the session holds them needs no name: it shows as a changed action, and the session takes no key until that action changes again or the window is shown again. The action the key had before the session bound it is taken back at once, since the game sets its own binding again when it drops a binding group. An addon not named by the pattern is therefore overridden only if it bound the key first. The precedence is unverified in the client.

**Read the controls fresh on every press.** The module walks the visible frames below the shown page and collects enabled buttons and edit boxes, leaving out the divider, the resize grip and the drag bar, and a button that only surrounds a text field: the one around the note's message hands it the cursor and shows nothing under the mouse, so the highlight would be nowhere to be seen. It leaves out the tabs outside the window (U15) and groups the rest into regions: header, toolbar, list and details. Within a region the D-pad goes to the nearest control in its direction, and between regions to the one last used there, if that lies in the direction too. D-pad right from the list and left from the details go to the other pane before anything else in that direction: from the upper rows a zone tab is closer than any control of the details, and the spec requires the details. No frame is kept across presses. Within a row of a scroll box the D-pad first goes to another control of that row, up and down only to one that lies wholly above or below, since tiles can be stacked, then to the next entry. A row can hold a small button inside the one that fills it, such as Show Map in a row about a quest giver: up and down enter a row at the outer button, and left and right reach the inner one. Up and down never cross between the list and the details, which lie side by side. Right from the list goes into the details or nowhere, right at the edge of the details stays, and no press leaps from the details to the close button, where the next A would close the window. The player tried the window in the client at 27fc5ce and reported that the highlight started in the list and went from there into the details, as wanted, and then on to the side tabs, which is not wanted.

**Know an entry by what it shows.** A list entry is remembered by its row's texts and its index, other controls by region and place. Questie redraws the list in place when the number of entries stays the same, so an index can show another entry afterwards. When that happens, or the number of entries changes, the module looks for the texts, a screen at a time with the view put back, and scrolls to the entry. If it is gone or renamed, the entry at its index stands in. A scroll with the mouse does not move the view back: the nearest entry on screen takes the highlight, so that it is never out of sight. A press of A that finds nothing highlighted, or another control or entry than was shown, only shows the highlight.

**The note window and the question share My Journey's session.** Both open above My Journey, which stays shown, so its session keeps the buttons and the module reads whichever of the two is up: the question first, then the note window. B clicks `Button2` or the note window's close button. My Journey's highlight is kept for the way back.

**Activate with `Click()`.** That runs Questie's own `OnClick`. Calling its modules would skip its sounds and depend on more internals. Edit boxes get `SetFocus()`.

**Hover through Questie's own scripts.** The highlight runs the control's `OnEnter` and, on leaving, `OnLeave`, and locks a button's `HIGHLIGHT` layer. After a row is updated the hover is applied again. A real mouse movement over the window takes the highlight along. Where a cursor merely rests on another control, the module runs that control's `OnLeave`, so two rows never look hovered. After A the tooltip is hidden, because it opens over the details. On the selected quest Questie shows only the selected look, as with the mouse.

**Select as in the game's windows.** It puts the cursor into the field instead of only highlighting it, and leaves it when pressed again. From History it first clicks the Quests side tab, because the search exists only there. The hint is an icon of our own left of the field, where the talents have it (`SearchBoxIcon` in `Blizzard_ClassTalentsFrame.xml`: 22 wide, `RIGHT` to the field's `LEFT`, 7 apart).

**Scrolling.** Moving past the last visible row uses the scroll box's `ScrollToElementDataIndex`. The right stick changes the scroll box's scroll percentage. It moves the details while the highlight is in them or in the list. Elsewhere "the page that holds the highlight" is read as the scroll box around the highlighted control, such as the message of the note window, and where there is none as the shown page's details, so that the header and the toolbar scroll what is read on that page. The speed is in pixels, so that long and short content move alike. Holding a D-pad direction repeats after a short delay, because zone lists have around a hundred quests.

**X selects first.** Show Map exists only in the details, so X clicks the row if needed, scrolls the details to the top and clicks the `ShowMap` of the quest's status row there. People and objects further down have a `ShowMap` of their own, on a button inside their part of the row, which tells them apart. The list also holds people, objects, items, zones and factions, whose rows look much the same as a quest's. A row's `fillTooltip` names the kind to `JourneyLinks.FillTooltip`, so the module calls it with that one function replaced by a recorder and restored right after, also after an error. An icon does not tell: some quests have none. Without that function or a quest as the kind, the row has no X and no prompt for it.

**Return from the map.** The window is hidden with its frame's `Hide` once the map is shown after a press on one of its controls. When the map is hidden again, outside combat, the window is shown through `JourneyWindow.ShowAgain` if that exists, else with `Show`. A map that was open already counts only for a press on Show Map. A map that has not appeared a second after the press is not waited for, so that a refused one hides nothing later. The pending return is dropped when the player opens My Journey, reloads or turns the switch off. The map is only watched, never hooked or written to.

**Tab hints of our own.** Small frames with the game's button icons; the template itself would activate the game's bindings. All four are 26 wide, as `GamepadTabIndicatorButtonTemplate`, the size of the Character window's hints at its side tabs (`isVertical`) and at the paper doll's sidebar tabs; neither window scales them. LB and RB hang as `GamepadTabIndicatorsTemplate` hangs them, against the first and last side tab. LT and RT keep 7 from the zone tabs, the talents' space before their search field, instead of the template's 0: some sets draw their icons with a margin reaching 5 further on every side (`InputIconTextureMixin`). The talents draw their own LB and RB 30 wide, in a window scaled down to fit the screen; the task named the Character window for these. LB and RB switch only Quests and History, because the settings tab closes the window.

**Room in the header.** Questie 12.23.1 leaves 18 between the search field (66 to 186 from the window's left) and the first zone tab (204), too little for icons of the game's size. The module moves the field 27 right, which leaves Select past the portrait, the start of the tab bar 49 right, which leaves LT, and the bar's end 14 left, which leaves RT behind the plus. Questie anchors both once, when it builds the quests page, and places the tabs along the bar, laying them out again when the bar's width changes, so the module moves those anchors once and back, and replaces no function. It does so while the controller interface is active and the module is switched on, not with the controller session, so that nothing jumps when the filter list, the map or combat takes the controller. The bar is 63 narrower. Questie narrows its tabs to fit, so all stay in the window, but it keeps one tab fewer at some widths: it closes the last tab when a new one has no room of 120 each. At the default (1000) and narrowest width (550) the number stays 5 and 2. Moving the row has not been tried in the client.

**Navigate in the footer.** The talents add `CreatePromptedBinding(GAMEPAD_DPAD, nil, FRAME_ACTION_NAVIGATE)`, and `PromptedBindingFooter` orders prompts by key: A, X, Y, then the D-pad, and B last. The footer here does the same with the same key and string, wherever the D-pad moves the highlight. To fit under the narrowest window in German, "Auf Karte zeigen" became "Karte". The controller list's footer is unchanged.

**B with an empty list.** A search without a match empties the quest list and leaves the details. B in the details then has no entry to go to, so it closes the window and the footer says "Close". One condition decides both.

**History's filter in the controller list.** The module calls the dropdown's `menuGenerator` with a recorder that collects the choices. Questie's generator only lists them while `IsMenuOpen` is true, so that method answers true on this one dropdown for the length of the call and is restored right after, also after an error. The choices open in `DeckCentered:OpenList`. If this fails, the filter is left out of the highlight. Opening the game's menu is ruled out by the earlier trial.

**Check before use.** On first opening, the module checks for the side tab buttons, the mark of the shown tab, one list and one details area. If one is missing it stays off for the session. Errors in Questie's handlers go to the game's error handler and release the buttons until the window is shown again. The module sees those of `OnEnter` and `OnLeave`, which it calls itself. An error inside `Click()` releases them only if the client passes it to the caller, which the Lua stand-in does and which is unverified in the client. An error during the check for the parts counts as a missing part. An error while the module follows the window, which it does every frame, releases the buttons the same way, so that a part that changes later does not leave them taken.

**Lists filled late.** Questie fills the quest lists from a thread, so the window can have the controller before there is an entry. The highlight then rests on the search field, or without one on the leftmost other control, never on the close button, and is chosen again once rows appear unless the player has moved or pressed A, which does there what a click does; a list filled anew likewise gets its entry back. It never starts on the close button, where the first A would close the window, also not when it was closed from there. A highlight whose list or details give way to another page, as the overview does to a zone, starts anew the same way.

**The glow is the game's template on a frame of our own.** Questie's window is a `PortraitFrameTemplate` and so has a hidden `FrameGlow`, which the game shows only for windows its focus manager knows. Showing it would write to Questie's window and registering would join the focus handling, so the core creates `FrameGlowTemplate` on a holder of its own that only carries the `layoutType`: the window's, `PortraitFrameTemplate`, or `Dialog` for the question, which has none. The template picks atlas and offsets and follows `GamepadFocusStateColor` and `GamepadFocusStateOpacity` through `CVarCallbackRegistry`, which calls only on a change, so the core applies both once itself. The glow takes the window's strata and frame level, below the side tabs, as `PanelTemplates_SetNumTabs` lowers a window's glow below its tabs, and never above 599, below the footer. The game moves its glow to the menu or dialog that takes focus: the note window and the question therefore take it from My Journey, and while the filter's list or another window or menu has the controller, My Journey shows none. The controller list has no glow of its own. Nothing of this has been tried in the client: the look, how the window's border lies over the glow, and that creating the template from addon code causes no taint.

## Risks / Trade-offs

- [Questie changes its window] → Few names are relied on, each is checked, and the failure is "mouse only". The relied-on names are listed in the module's README with the Questie version.
- [LT or RT is set up as a modifier, so that no key press arrives] → Unverified with such a setup; otherwise the player confirmed them. The zone tabs also stay reachable with the D-pad and A.
- [The controller buttons do not act while a text field has the cursor] → The player confirmed B in the search field. Leaving the field with the Steam keyboard's Escape remains, as with the mouse today.
- [The game takes the focus for the map late or not at all] → The window releases its buttons before it hides, so the map gets them in any case.
- [`Click()` from an addon taints something Questie does later] → Questie runs as addon code already, and the actions used are open to addons outside combat.
- [L2 and R2 mean something else here than in the game's windows] → Accepted with U9; the hints at the tabs show it.
- [The client draws a button's `HIGHLIGHT` layer under a resting cursor itself] → Such a button can look hovered besides the highlight until the mouse moves. No addon function takes that away. Unverified.
- [Entries with the same texts cannot be told apart] → The one nearest to the old index is taken.
- [On the selected quest, highlighted and not highlighted look the same] → Accepted with U13; no other control looks hovered then.
- [Rebuilding the control list on every press costs time] → Only visible frames of one page are read, and only on a press or refresh.

## Migration Plan

The module is a new package. Removing its folder or turning its switch off restores the present behavior.

## Assumptions

- The player opens the Steam keyboard. No function that lets an addon open one was found in the Forever source.
- The existing ways to open My Journey, the addon list and Questie's key binding, are enough.
