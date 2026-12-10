# Verify Receipt

**Change**: `vial-layout-sync`
**Iteration**: `1`
**Verified at**: 2026-12-10
**Worktree**: `/Users/naicoi/Projects/oss/cornix-ghost.vial-layout-sync` (branch `vial-layout-sync`)
**Commit range**: `d0c8bc8..6e2890c` (14 commits, receipt commit included)

## Overall Decision

**PASS_WITH_WARNINGS**

No CRITICAL issues. Fresh tests are green. Task 5.4 (manual hardware acceptance) and six scenarios that need the real keyboard are *not verified* by design, which caps the outcome at PASS_WITH_WARNINGS.

## Fresh test run

- `swift test` in the worktree: exit 0, `Test run with 151 tests passed`, 0 failed.
- `swift build`: 0 `warning:` lines.
- Evidence also collected independently by a verifier agent (read-only), whose report I cross-checked against these runs.

## Checks

| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | Structural validation | pass | `openspec validate vial-layout-sync` exit 0, "valid"; one WARNING: requirement "Device choice" over 500 characters |
| 2 | Task completion | pass with reason | 12 of 13 ticked; `5.4` open, reason in `apply.md` (needs the real Cornix, Entropy and `footprint`) |
| 3 | Requirement evidence | pass | All 17 requirements have file:line evidence, e.g. transport `VialTransport.swift:16-17,25,89-93,150`; protocol `VialProtocol.swift:22-43,79-86`; client `VialClient.swift:30-80`; device choice `DeviceChoice.swift:8-14`; session `KeyboardSession.swift:122-160,201-257`; visibility `GhostVisibility.swift:4-26`, `OverlayController.swift:179-181,332-334`; date `LayoutCache.swift:57-60`; placeholder `GhostView.swift:89-90`; source grep matches only `main.swift:3` |
| 4 | Scenario coverage | pass with warnings | 46 scenarios: 37 automated, 6 manual-only (discovery filter, responsive BLE refresh, click-through, menu-bar icon, no network/HID idle, menu items), 3 partial (stale reply, unplug event, first-launch visibility). Fresh `swift test` recorded above |
| 5 | Design and contract coherence | pass with warnings | Contracts and `apply.md` deviations match the code (see below) |
| 6 | Clean tree | pass | `git status --porcelain` empty; range recorded above |

### Contracts (check 5)

Matched with files compared: `VialProtocol`, `VialDevice`, `VialTransportError` (+`writeFailed`), `ConnectionKind`, `VialDescriptor`, `VialTransportEvent`, `VialDeviceSource` (class-bound), `VialTransport`, `ExchangeGate` (`accepts` variant, recorded), `VialClient` (`timeout`, `Failure`, recorded), `ConnectionState`, `SessionUpdate`, `DeviceChoice.pick`, `KeyboardSession` (`start`/`stop`, DEBUG hooks, recorded), `LayoutCache.date`/`saveIfChanged`/`lastUsedUID`, `Settings.hideWhenUnplugged` (default false).
Warning: `EntropyWatcher` is declared `: AnyObject` in `EntropyWatcher.swift:4`, which neither `plan.md` nor `apply.md` records.
Not verified: `VialTransport` runtime behaviour against IOKit (no unit-testable counterpart).

## Issues

### CRITICAL
None.

### WARNING
1. **Stale `FE xx` reply only partly covered.** `VialDevice.swift:50-56` accepts any report for `FE xx` (no echo exists); protection is the post-timeout quarantine of `min(timeout, 250 ms)` (`ExchangeGate.swift:9,106-116`). A reply later than that could be taken as the answer of the next `FE` request. `staleReplyDiscarded` covers only command `12`. Recommendation: confirm on hardware during 5.4 (BLE) that replies never arrive later than the quarantine; if they do, lengthen it or add a sequence check.
2. **Task 5.4 not verified.** USB cold start, BLE cache-then-refresh, Reload Layout, replug, Entropy pause/resume, `footprint` under 30 MiB, and that input-report callbacks registered at manager level receive reports (manager is never opened with `IOHIDManagerOpen`). Recommendation: run them on the real Cornix before finalize.
3. **Fixture is a stand-in.** `spike/fixtures/cornix-vial-definition.xz` is the JSON compressed with `xz`, not a device capture. Recommendation: run the updated `spike/vial-probe.swift` once and replace the fixture.
4. **`EntropyWatcher: AnyObject` unrecorded.** Add it to `plan.md` Contracts or `apply.md` deviations.

### SUGGESTION
1. Split the long "Device choice" requirement (validate warning) into the ordering rule and the last-used rule.
2. `showsPlaceholder` reuses `reloadEnabled` to mean "connected"; add a named `isConnected` helper.
3. Add a test for a valid UID with no stored file in `LayoutCacheTests` and one for the overlay visibility wiring.
4. `devices.open` failure has no retry until the next event; watch for it on first BLE reconnect.

## Next step

Run `/opsx-continue` with the worktree as working directory to create `finalize`, then `/opsx-archive`. Do 5.4 first, or record it as the finalize reason.
