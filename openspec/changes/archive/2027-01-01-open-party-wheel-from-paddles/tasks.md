# Tasks

## 1. Paddle presses

- [x] 1.1 Share the decision snippet and hook the paddle slots; verify in `tests/party_casting.lua` that opening, picking, switching, closing and direct casts work from paddles, in and out of combat, without a double cast.
- [x] 1.2 Find slots made after the module's turn, added later or during a fight; verify that each is hooked once and that missing or misshapen data raises no error.

## 2. Documentation and verification

- [x] 2.1 Describe paddles, the supported version and what is untested in the module's `README.md`.
- [x] 2.2 Run `powershell -NoProfile -File tools/check.ps1` and `openspec validate open-party-wheel-from-paddles --strict`; verify both pass.
