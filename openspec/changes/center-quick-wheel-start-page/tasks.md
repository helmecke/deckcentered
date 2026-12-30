# Tasks

## 1. Order and start page

- [ ] 1.1 Order the groups around the start page in `DeckCentered/QuickWheel.lua`, carry the start page through `DeckCentered/Wheel.lua` to the ring and let the `open` snippet in `DeckCentered/SecureWheel.lua` show it; verify in `tests/secure_quick.lua`, in and out of combat: every combination of shown contents, two quest item pages, both shoulders and the wrap, every launcher, a content page appearing or disappearing with the wheel open, and unchanged registered wheels

## 2. Documentation and checks

- [ ] 2.1 Update `README.md` and the launcher notes in `DEVELOPMENT.md`
- [ ] 2.2 Run `powershell -NoProfile -File tools/check.ps1` and `openspec validate center-quick-wheel-start-page --strict`; verify both pass
