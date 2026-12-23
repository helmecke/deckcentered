---
name: wow-api-research
description: Verify WoW Forever API signatures, events, bindings, templates and FrameXML against a client build. Use for uncertain calls, source conflicts, missing symbols or client updates.
---

# Verify a Forever capability

State the exact question first: public call, event payload, binding action, template, or observed UI behavior? These require different evidence. Apply `ARCHITECTURE.md` and the relevant specs to the proposed use. Keep settings out of the native focus stack even if Blizzard uses it.

## Restricted review

Use only the API and source evidence supplied by the Build agent. Do not call MCP, Git, ghq or the web, follow external links or run the research workflow below.

1. Match the diff's symbol and usage to the supplied client build, API index build, lookup result, signature, payload and restrictions as applicable.
2. Check the supplied Forever revision, build, path, lines and excerpts for the relevant definition, caller, binding context or Camelot load path. Distinguish a source declaration from a public contract or observed behavior.
3. Report what the evidence supports. For each missing or conflicting item, request the specific lookup or source excerpt from Build for the target build. Mark the claim unverified pending that evidence. End here.

## Research with lookup permissions

Use `wow-api-index` and `wow-client-targets` when useful for offline discovery,
related symbols or cross-flavor comparisons. Check the upstream snapshot
against the target build. Use the matching Forever API index and client
source below for implementation evidence.

1. **Identify the target.** Record the installed Forever version, numeric build and interface from the running client's `GetBuildInfo()` or player-provided build evidence. Check the actual installation when several clients exist. Interface 16001 alone cannot distinguish builds. If unknown, label the answer provisional.
2. **Check the API contract.** Read `wowaddons` MCP `addon_guide` once. Use `forever_api_search` to find candidates and `forever_api` for each uncertain name, including replacements. Record the index build, status, arguments, returns, nil/secret values, restrictions and event payload as applicable. HTTP fallback: [Forever API](https://wowaddons.gg/forever-api). A missing lookup is evidence about that index and symbol kind only.
3. **Match the source.** Locate [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever) with `ghq`; clone only if permitted. From Bash:

   ```bash
   ghq get https://github.com/Gethe/wow-ui-source
   src="$(ghq list -p -e github.com/Gethe/wow-ui-source)"
   git -C "$src" fetch origin refs/heads/forever:refs/remotes/origin/forever
   git -C "$src" log origin/forever --format='%H %s' --fixed-strings --grep="($build)"
   ```

   Set `build` to the verified number first. Skip `get` for an existing clone, fetch only when needed and permitted, and stop if the path is empty. Choose the exact version/build subject and use its full SHA as `rev` without switching branches. If unavailable, identify the mismatch; a neighboring revision or branch tip is only a comparison.
4. **Trace the active UI.** Use `git -C "$src" grep -n -F "$symbol" "$rev" -- Interface/AddOns` and `git -C "$src" show "$rev:$path"`. Check FrameXML definitions and callers, `Bindings.xml` names, contexts and handlers, relevant `.toc` game type (`camelot`), dependencies, load order and XML includes. Distinguish Blizzard-only implementation details from supported addon APIs and hardware keys from binding names.
5. **Cross-check uncertainty.** Prefer ControllerForever as an independent implementation reference where relevant. Check its build and license; mirrors of Blizzard source do not independently confirm behavior.
6. **Verify runtime claims.** Specify the smallest real-client observation that distinguishes the alternatives. Use `wow-ingame-debugging` for reproduction and captures. Simulations cannot establish binding delivery, protected behavior or taint safety.

## Example: OPENRADIAL

`forever_api("OPENRADIAL")` reported “not in Forever” for **70959**. In build **71346**, [Bindings.xml](https://github.com/Gethe/wow-ui-source/blob/733304ddcb/Interface/AddOns/Blizzard_Gamepad/Bindings.xml#L2-L4) declares a hidden `OPENRADIAL` binding in `GamepadModeInGameCore` calling `GamepadMode.OpenRadial()`; the [TOC](https://github.com/Gethe/wow-ui-source/blob/733304ddcb/Interface/AddOns/Blizzard_Gamepad/Blizzard_Gamepad.toc#L5) allows `camelot`. This establishes a binding declaration, neither a public function nor the build that introduced it. Verify the player's mapping, active context and actual delivery separately.

Report the target and index builds, source SHA/path/lines, what each source establishes, contradictions, safe implementation consequence and outstanding runtime check. Label documented, source-observed, simulated and player-observed evidence separately.
