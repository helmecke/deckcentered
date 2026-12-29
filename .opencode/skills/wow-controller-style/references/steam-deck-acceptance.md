# Steam Deck acceptance matrix

Record build, addon revision, actual device, resolution, UI scale, locale, preset and bindings. Start at 1280×800 on Steam Deck; repeat affected cases in Classic and Enhanced. Label desktop approximations separately. For each applicable row record pass, failure or untested, the exact setup and evidence. Use the README for launchers and DeckClock setup.

| Case | Exercise | Accept when |
| --- | --- | --- |
| Small screen | Move to edges, change UI scale, use long translated labels and a full page. | Text, focus, values and prompts remain readable and reachable without obscuring essential UI. |
| Entry and exit | Open `/dc` and the AddOns launcher; navigate, activate, Back, reopen. | Initial focus is visible, one action fires per press, selection is sensible on return and gameplay input resumes on close. |
| Settings pages | Open each DeckCentered subpage; move through it, change every kind of control with D-pad and mouse, use Defaults, register a provider late. | Each provider has one subpage. Greyed out options are skipped and cannot change, dependents follow at once, and one change makes one sound. Passive clock never takes focus. |
| Input ownership (0004) | Open another window or modal; enter and leave combat; close while interrupted. | Local navigation yields, no background activation or stale override occurs, and input returns only when eligible. No native settings focus registration. |
| Prompts and devices | Remap and unbind actions, switch controller to mouse/keyboard and back, disconnect and reconnect. | Glyphs match usable actions and device. No false focus hint, trapped input or stale footer. Mouse access still works. |
| Interaction regression (0004) | After every controller/window change close `/dc`, switch interaction targets, loot, then `/reload`. | Player confirms interaction and loot. `wow-ingame-debugging` verifies a fresh `wowaddons errors DeckCentered --json` capture with no related errors, blocked or forbidden actions. |

Keep source review, simulation and player observations separate. A clean capture alone cannot establish taint safety or successful controller input.
