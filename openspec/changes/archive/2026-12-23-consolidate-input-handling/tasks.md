# Tasks

## 1. Binding owner

- [x] 1.1 Add `BindingOwner.lua` to `DeckCentered.toc`, use it from `SettingsInput.lua` and `Wheel.lua`; verify `tests/binding_owner.lua` covers combat release, conflict and held keys and `tools/check.ps1` exits 0

## 2. Input eligibility

- [x] 2.1 Add `InputState.lua` and route `DeckCentered.lua`, `Wheel.lua`, `MenuDoubleTap.lua`, `NativeWheelSettings.lua` and `SettingsInput.lua` through it; verify existing behaviour assertions are unchanged and `tools/check.ps1` exits 0
- [x] 2.2 Describe both modules in `ARCHITECTURE.md` and fix the `DEVELOPMENT.md` reference to the state driver; verify with `git diff`
