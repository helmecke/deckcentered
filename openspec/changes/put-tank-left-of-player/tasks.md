# Tasks

## 1. Order of the shares

- [ ] 1.1 In `DeckCentered/SecureWheel.lua`, choose the tank outside combat, write it to the ring and let the `open` snippet put it last; add the role call to `tests/lib/secure_mock.lua`; verify in `tests/secure_party.lua`: two to five people, the preference order, ties, no match, healers, a tank player, secret and missing answers, gaps, role changes, roster changes in combat and after it, an open wheel unchanged and no write in combat

## 2. Documentation and checks

- [ ] 2.1 Update `DeckCentered_Party/README.md` and the party wheel section of `DEVELOPMENT.md`, with the in-combat limit
- [ ] 2.2 Run `powershell -NoProfile -File tools/check.ps1` and `openspec validate put-tank-left-of-player --strict`; verify both pass
