## Context

`Publish` in `DeckCentered/QuickWheel.lua` builds the groups in priority order and the secure `open` snippet shows page 1 unless the launcher names a content.

## Goals / Non-Goals

**Goals:** start page in the middle of the page row, also in combat.

**Non-Goals:** no option for the order or the start page, no change to addon wheels or party wheels, no change to paging.

## Decisions

Decided by the user:

- The wheel starts on consumables, in the middle of the page row, and further pages alternate after and before it. User's words: "I don't like page ordering we should start with consumable but it should be in the middle so page switches only take few switches in either direction, new wheel should alternate after before". Supersedes the order consumables, quest items, equipment, addon windows with consumables first.

Decided by the lead:

- Only shown contents count: the first shown content by priority is the start page and the others alternate around it, so that the start stays in the middle whatever is switched off or absent.
- A content's pages stay together in reading order, so that "1/2" is left of "2/2".
- Paging keeps wrapping around at both ends.

Decided by the agent:

- The internal builder takes `start = true` on one group and returns that group's first page as `start`; the ring keeps it in `w<number>-start`, written with the other attributes outside combat. The `open` snippet uses it for a launcher without a content key, and page 1 without it. The public methods never read the group option, so addon wheels are unchanged.

## Risks / Trade-offs

- Where the start page lies in the row depends on what is shown, so a page's shoulder direction can change when a content appears or disappears → it follows from the user's rule; content macros stay stable.
- With an even number of pages the start cannot be exactly central → the extra page is after it.
