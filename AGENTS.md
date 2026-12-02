# WoW Forever addon

## Design philosophy

- Improve the Steam Deck experience, especially controller interaction and small-screen readability. Prioritize controller usability when these conflict; remain compatible with conventional PCs where practical.
- Remove friction with the least invasive effective change, and respect the player's chosen in-game Classic or Enhanced preset.
- Work independently rather than coordinating behavior with other addons.
- Enable improvements by default, with individual opt-outs exposed through the game's AddOns settings where possible. Keep preferences account-wide.

## Development

- Before changing addon code, load the `wow-addon` skill; it contains the Forever API, validation, and publishing workflow.
- This repo is the DeckCentered addon: `DeckCentered.toc` loads `DeckCentered.lua`; keep those names and TOC load order aligned.
- The slash command is `/dc`; document any command changes in `README.md`.
- The manifest targets Forever interface `16001` and Lua 5.1; verify the installed client/API after client updates.
- Validate changes with `wowaddons check --json` and `wowaddons try DeckCentered --json` when the WowAddons CLI is installed. Run `luac -p DeckCentered.lua` when Lua 5.1 tools are available; these checks do not replace in-game testing.
- After every addon code change that needs in-game testing, copy the complete current addon into `<Forever>/_forever_/Interface/AddOns/DeckCentered/` before asking for a test. Include the manifest and every file it references, including any new Lua modules or assets. Create the addon folder if needed. A new folder requires a client restart; edits to an existing folder can be tested with `/reload`.
- Publishing or external sharing requires explicit user approval.
