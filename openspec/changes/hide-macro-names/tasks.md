# Tasks

## 1. Macro names

- [x] 1.1 Create `DeckCentered_ActionBar` with its TOC (group, icon, required core, `DeckActionBarDB`), entry point and entry in `tools/packages.ps1`; verify `tools/check.ps1` accepts the package.
- [x] 1.2 Hide the name labels of the 28 pageable buttons; verify in a Lua test that a text written later stays hidden and that counts, icons and the reserved slots are unchanged.
- [x] 1.3 Skip missing parts; verify that a missing frame, bar, button or label raises no error and the other labels are still hidden.

## 2. Settings and documentation

- [x] 2.1 Register the switch on its own subpage, in English and German; verify default on, a saved choice, unusable saved data, an immediate effect in both directions and the return of the label's own alpha.
- [x] 2.2 Write the module's `README.md` and add the module to the root `README.md` and `ARCHITECTURE.md`.

## 3. Integration verification

- [x] 3.1 Add the relied-on label and alpha names to `tools/forever-source.ps1`; verify it finds them in the installed build.
- [x] 3.2 Run `powershell -NoProfile -File tools/check.ps1`; verify exit 0.
