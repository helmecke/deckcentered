# Tasks

Settle the row under [Awaiting the user](design.md#awaiting-the-user) before starting group 3.

## 1. Party wheel in the secure ring

- [ ] 1.1 Replace the slot-number guard in `SecureWheel.lua` with the 90-degree aim-angle guard; verify `tests/secure_picking.lua` passes unchanged and a new case covers a flick springing past center.
- [ ] 1.2 Accept `layout = "party"` in `RegisterWheel` and `UpdateWheel`; verify in Lua that a mix with `groups`, a malformed spec and a duplicate ID are rejected without side effects, and that a registration in combat waits for its end.
- [ ] 1.3 Work out the shares in the opening snippet and make `steer` use their count; verify for two to five people that sampled directions around the circle each pick the expected unit, a roster change in combat counts on the next opening, and other wheels still have eight slots.
- [ ] 1.4 Add the launcher's `cast` snippet; verify opening, closing on the same spell, switching to another with the aim dropped, nil without a right stick and nothing captured, and that a pick sets exactly the named spell ID and unit in combat.
- [ ] 1.5 Document party wheels and the `cast` call in `DEVELOPMENT.md`; verify the documented snippet runs in a Lua test.

## 2. Shares and health on the ring

- [ ] 2.1 Draw two to five even shares with highlight, dividers, portrait and name in `WheelRing.lua`; verify in Lua the angles for each count, the fit on a 1280×800 screen, and that an eight-slot wheel opened afterwards shows nothing left over.
- [ ] 2.2 Add health bars and the dead mark; verify with secret-value mocks that values are only passed to the status bar, updates follow both health events while visible and stop when closed, and a dead member stays selectable.

## 3. DeckParty

- [ ] 3.1 Create `addons/DeckParty` with its TOC, saved variable and entry in `tools/packages.ps1`; verify the package check accepts it and that it stays inactive with a DeckCentered lacking party wheels.
- [ ] 3.2 Build the spell list from the spellbook; verify heals, helpful effects, dispels, resurrections and heal-or-harm spells are recognized, and self-only, pet-only, totem and harmful spells are not, with changes in combat applied afterwards.
- [ ] 3.3 Wrap the native gamepad action buttons; verify in Lua every scenario of `party-casting` that casts directly, opens, closes or switches, the slot after a page change in combat, that the release never casts, and that each button is wrapped once.
- [ ] 3.4 Add the settings switch; verify default on, account-wide storage, an immediate effect outside combat and a delayed one in combat.
- [ ] 3.5 Describe DeckParty in its own `README.md`, the root `README.md` and `ARCHITECTURE.md`, including the ControllerForever conflict; verify the text matches the scenarios and that `ARCHITECTURE.md` covers the hook on Blizzard's buttons.

## 4. Integration verification

- [ ] 4.1 Add the relied-on bar, wrap and restricted functions to `tools/forever-source.ps1`; verify it exits 0 against the installed build.
- [ ] 4.2 Run DeckParty and DeckCentered together in one Lua test, from a slot press to the pick's secure attributes, in and out of combat; verify the cast spell, unit and unchanged target.
- [ ] 4.3 Run `powershell -NoProfile -File tools/check.ps1`; verify exit 0 and that the isolated packages contain DeckParty.
