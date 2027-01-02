# Design

## Context

Read from the code; nothing here was run in the game.

- `NewWindowInput` (`DeckCentered/WindowInput.lua`) calls `spec.scroll(y, seconds)` while the right stick is tilted. Only `DeckCentered_Questie` uses it. Its `Scroll` picks the details for both the list and the details.
- The game's `GamepadScrollBarHintTemplate` (`Blizzard_GamepadSharedUtility/InputPrompts`) is 32x32 with art 8 beyond and one atlas, `gamepad-xbox1-stick-updown-flat-normal`. The game moves one shared frame of it, `GamepadScrollBarHint`, onto `ScrollBar.Track.Thumb`.
- Questie's scrollbars are unnamed `MinimalScrollBar` frames, not fields of their scroll boxes. In the list, overview and details the bar is a sibling of the box; in the note window it is a sibling of the box's parent. A bar is hidden while everything fits.
- What the highlight does today when the details scroll under it: a row that is initialized marks the window stale; `Refresh` then keeps the entry if it still has a control on screen, else takes the control of the nearest entry. If the box shows no control at all, `ns.Near` takes another control of the same region, and **if there is none, one of any region**, often a list row. The view is not pulled back. D-pad and A continue from the new control.
- Call order: the stick observer's `OnUpdate` calls `scroll`; the game's scroll box releases and initializes rows inside `SetScrollPercentage`, and only when the range of rows changes. The module's driver refreshes in its own `OnUpdate`, in the same frame or the next. Questie's details can lay themselves out again a frame later, with the same row tables, when a row's height changes; a refresh that looks the same keeps the tables and initializes nothing; other content comes as new tables (`JourneyDetails.SetRows`).

The list is also a scroll box with the same row callbacks, so it already gets the first part of this behaviour when the mouse wheel moves it. The last part becomes a fault once the region picks the box: scrolling long details past their only link would move the highlight into the list, and the stick would then scroll the list.

## Goals / Non-Goals

**Goals:**

- One general mechanism in the core for the icon.
- Icon and scrolling cannot disagree.

**Non-Goals:**

- No write to, parenting into or hook on Questie's frames or the game's shared hint.
- No icon for scrollbars the stick does not move, and no change to which windows scroll.
- No tests in the client.

## Decisions

### Intent

| Who | Decision | Why / condition | Supersedes |
| --- | --- | --- | --- |
| User | "should be a general spec": the icon is a rule for every DeckCentered window. | "icon is missing" | – |
| User | Reported: "in my journey scrolling works in details whereever the cursor sits". | – | – |
| User | "I would love scrolling where the the highlight is in my journey." | – | Keeping My Journey's scrolling as it is. |
| Lead | The icon may overlap the right edge of the content beside the bar, and is not shrunk. Told to the user. | The game does the same. | For this icon only, "Hints cover nothing". |
| Lead | Widened: the icon may cover what the game's covers at its size, content and controls on both sides of the bar and the bar's own arrows; clicks go through. | At 32 with art 8 beyond, on Questie's anchors, it reaches past both sides (computed, not seen; review finding S4). | The row above, which named the right edge of the content only. |
| Lead | The icon is the same picture for every controller. Told to the user. | The game's template has one atlas. | For this icon only, "the icon of the controller in use". |
| Lead | Toolbar and header keep scrolling the details. | As before. | – |
| Owner, from the user | This task is planning only; the user reviews the plan before any apply. | – | The task to create and implement the change. |
| Agent (proposed, for review) | In the note window the stick scrolls the message wherever the highlight is. | The message is the window's only scrollable part; without this the window opens on the title with no icon and a dead stick. | Scrolling the message only while it is highlighted. |
| Lead | With no highlight in view, D-pad moves on from the remembered entry in the pressed direction and brings the result into view; A brings that entry back into view, highlights it and activates nothing. X does nothing, as the footer does not offer it. The view may move on such a press, and never moves back by itself during or after scrolling. | A press is the player's own act (review finding S3). | "A first A only shows the highlight", which left the view's jump unstated. |
| Agent (proposed, for review) | Where the scrolled side shows nothing to highlight, show no highlight rather than move to the other side. | Keeps the stick on the side the player is reading. | The fall back to any region, during a stick scroll only. |
| User | "apply it": the proposal is approved, with the two choices proposed by the agent. | Given after a summary that named both. | Planning only. |
| User | "Everything looks right": scrolling and icon confirmed in the game, the change is to be archived and pushed. | After trying the deployed addon. | – |

### The core owns the icon

`NewWindowInput` gets an optional `scrollBar()` that returns the bar its `scroll` would move now, or nil. Each watcher frame with the controller, the session asks it, through the same guard as `press` and `scroll` (`Run`: an error goes to the game's handler and the window is left to the mouse until shown again), and shows a frame of its own on `bar.Track.Thumb`, centred; leaving the controller hides it. The frame is a child of `UIParent` from `GamepadScrollBarHintTemplate`, in the footer's strata and level, without mouse input. Anchored to the thumb, it follows the handle by itself; parented to `UIParent`, it keeps the game's size at any window scale (`controller-hints`, "A hint keeps its size"), and so the session checks that bar and thumb are visible. Creation is protected by `pcall` and a look-up of the atlas; without bar, track, thumb, template or art there is no icon. Nor is there one while `ns.StickCaptureAvailable()` is false, because `scroll` is never called then.

Alternatives: `SetOwner` on the game's shared `GamepadScrollBarHint` reparents a game frame into an addon's and competes with the game's own users. A texture of our own would copy the template's size and atlas.

### One function chooses the box

In `DeckCentered_Questie.lua` one function returns the box to scroll now, or nil if it cannot scroll; `Scroll` and `scrollBar` both use it:

- note window: the scroll box around the message field, found from the controls read;
- question: none;
- highlight in the list region: `parts.list` (on the overview that is the categories);
- else: `parts.details`, unless the highlighted control has a scroll box of its own outside list and details, as today.

The bar of a box is the child with `Track.Thumb` of the box's parent, and only if the parent has none, of the grandparent; whether it is shown is the core's question. Questie keeps no reference on the box, so the module looks it up, reading only.

### The highlight during a stick scroll

Reuse `Refresh`: the list gets the details' behaviour. One check is new: where a refresh would put the highlight in another region because its box shows no control, and the **stick stamp** holds, it hides the highlight and keeps the remembered place instead. It looks without seeking first, so this also holds for a refresh that would seek.

The stamp is the scrolled box, an index and that index's element data table (`FindElementData`). `Scroll` sets it at each step for the highlight's box. It holds while the highlight's remembered box is that box and the index still has that very table. It ends:

- when the content is replaced (Questie refreshing to other content, Y, a link): new tables, so the check fails and today's fall back applies;
- when the player moves the highlight (D-pad, mouse, B to the list, Select), also back into the same box; the scroll's own refresh does not count (added after review: without this the stamp was only suspended while the highlight was elsewhere);
- when the highlight is forgotten (side and zone tabs);
- on A with no highlight, and when the window is shown again.

So it covers every refresh a step causes, whether the driver runs before or after the stick in that frame, including Questie's late layout after the last step, without depending on which refresh comes first. It does not cover a later content change in the details or the overview's categories. Questie's lists hold plain indices, so the check always passes there; that is harmless, since every list row is a control and a shown list is never without one. A step that brings no new row leaves a stamp that the next content change voids.

Presses: D-pad already goes through `Current()`, which seeks the remembered entry, moves from there and reveals the target. A goes through `Shown()`, which drops the stamp and calls `Refresh(true)`: the entry is revealed and highlighted, nothing is activated. X returns before that while the stamp holds with no highlight. Nothing else moves the view: a scroll keeps entry count and text, so the refreshes that follow it do not seek.

One refresh seeks regardless: the one when the controller is given back. If the controller was taken between a step and the module's next frame, the highlight is still on an entry that the step scrolled away, and seeking it would pull the view back. That refresh therefore does not seek while the stamp holds; moved entries are still followed, by the entry count and texts. (Corrected during apply: this design first said that no automatic refresh seeks.)

Alternatives: a flag cleared by the next highlight outlives a step that causes no refresh, and would then swallow a later content change. A flag for one refresh, or a `Refresh` called inside `Scroll`, misses the late layout. Remembering the scrolling side apart from the highlight would let footer and prompts describe a highlight that is not on the scrolled side.

## Risks / Trade-offs

- The template's `OnLoad` registers the frame with the game's interface transitions from addon code. The game runs those callbacks with `secureexecuterange` → taint is not expected, but cannot be ruled out outside the game.
- Questie replaces the details' content while there is no highlight, such as on quest progress → the highlight falls back as today, possibly to the list, and the stick follows it.
- The game's scroll box keeps partly visible rows → the highlight can rest on a partly clipped row until it leaves. D-pad scrolls it fully into view.
- Stand-ins create rows only when they fit wholly, and place thumbs themselves → following the handle and the real scroll steps are proved only by the anchor, not on screen.
- A Questie update that moves a scrollbar → no icon; scrolling still works.
