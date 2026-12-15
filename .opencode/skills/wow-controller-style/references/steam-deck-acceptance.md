# Steam Deck acceptance matrix

Record build, addon revision, actual device, resolution, UI scale, locale, preset and bindings. Start at 1280×800 on Steam Deck; repeat affected cases in Classic and Enhanced. Label desktop approximations separately. For each applicable row record pass, failure or untested, the exact setup and evidence. Use the README for launchers and DeckClock setup.

| Case | Exercise | Accept when |
| --- | --- | --- |
| Small screen | Move to edges, change UI scale, use long translated labels and a full page. | Text, selected tab art, focus, values and prompts remain readable and reachable without obscuring essential UI. |
| Entry and exit | Open `/dc` and the AddOns launcher; navigate, activate, Back, reopen. | Initial focus is visible, one action fires per press, selection is sensible on return and gameplay input resumes on close. |
| Menu (0005) | Single press, hold, release and tap twice within 350 ms from gameplay, repeat while open, disable and reload. Try starting in an already focused menu and interrupting between taps with combat, a dialog or Edit Mode. | Single press responds immediately; holding counts once. The native menu appearing after the first press allows the second. Valid double tap opens once; no toggle, selection reset or deferred opening. Account-wide opt-out preserves fallback launchers. |
| Categories (0001–0002) | Try General alone, Display with DeckClock, Extensions with an unknown category, late registration, wrap both directions, mouse clicks, disabled rows and scrolling beyond a page. | Only populated extra categories appear, once each. Page, tab art, row highlight, scroll position and prompts agree. Disabled actions cannot fire. Passive clock never takes focus. |
| Input ownership (0004) | Open another window or modal; enter and leave combat; close while interrupted. | Local navigation yields, no background activation or stale override occurs, and input returns only when eligible. No native settings focus registration. |
| Prompts and devices | Remap and unbind actions, switch controller to mouse/keyboard and back, disconnect and reconnect. | Glyphs match usable actions and device. No false focus hint, trapped input or stale footer. Mouse access still works. |
| HUD (0003) | Enter native Edit Mode, select, adjust, cancel or save and reopen. | Native selection and persistence work without a competing settings draft. |
| Interaction regression (0004) | After every controller/window change close `/dc`, switch interaction targets, loot, then `/reload`. | Player confirms interaction and loot. `wow-ingame-debugging` verifies a fresh `wowaddons errors DeckCentered --json` capture with no related errors, blocked or forbidden actions. |

Keep source review, simulation and player observations separate. A clean capture alone cannot establish taint safety or successful controller input.
