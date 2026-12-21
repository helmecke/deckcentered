# Anchor independent addon elements to the screen

Use the same point on the frame and `UIParent`, chosen from the nine screen
anchors. Edge-aligned axes grow inward; centered axes grow symmetrically.
Independent elements may overlap. Internal controls and attached helpers
follow their owner, and native HUD elements remain under native Edit Mode
(ADR 0003). Other addons participate by explicitly opting in.

Store horizontal and vertical inward distances independently in UIParent
units (`px`). Apply a distance only on a noncentered axis. On anchor changes
restore both distances to the provider defaults. This keeps placement
predictable across frame scales; divide distances by the frame's effective
scale relative to UIParent. QuestieForeverGamepad uses this unit convention
in `Settings.lua:176–179` and `ControllerTrackerView.lua:1266–1287,1730–1740`.
DeckCentered keeps text and frame scale unchanged.

The owner supplies a fixed size or the measured content size in frame-local
units, with optional width and height caps. Fit to the available space with
the requested inset first, then reduce the inset if the minimum usable size
needs space. The screen is the final limit. The owner handles overflow and
remeasures on content changes. Fitting never writes preferences.

Use the optional v1 provider contract (ADRs 0001–0002). Providers declare
defaults and editable fields, own account-wide overrides, and apply them
without DeckCentered. The host renders editing and reset through existing
settings navigation and local focus (ADR 0004). A standalone editor is
optional. DeckClock is the fixed-size example: top center, 8 px down.

The settings window opens centered. A mouse drag lasts for the current
opening; the next opening restores the center. This leaves an escape route
from an inconvenient drag while retaining temporary repositioning.

## Verification

Exercise all nine anchors, scaled offsets, fixed-size standalone DeckClock,
settings reopening, and a top-right list that grows left and down, caps, and
shrinks. Use a simulation for the list. Verify controller editing and fresh
post-reload evidence in Forever before claiming client behavior.
