# Verify Receipt

**Change**: `vial-layout-sync`
**Iteration**: `2`
**Verified at**: 2026-12-10
**Worktree**: `/Users/naicoi/Projects/oss/cornix-ghost.vial-layout-sync` (branch `vial-layout-sync`)
**Commit range**: `d0c8bc8..79a20ec` (20 commits, apply iteration 2 receipt included)

## Overall Decision

**PASS_WITH_WARNINGS**

No CRITICAL issues. Fresh tests are green. Task 5.4 was done on the real Cornix in iteration 2 and found two real defects, both fixed. One manual item (start-up on Bluetooth, observed by eye) is not verified, which caps the outcome at PASS_WITH_WARNINGS.

## Fresh test run

- Iteration 2, run fresh in `cornix-ghost.feat-vial-layout-sync` (the worktree branch was merged and removed at finalize): `swift test` exit 0, `Test run with 155 tests passed`, 0 failed; `swift build` 0 warnings; `openspec validate` valid (same long-requirement warning); tasks 13 of 13 ticked; `git status --porcelain` empty; range `d0c8bc8..79a20ec`, 20 commits; `rg` ZSA grep matches only `main.swift:3`.
- Iteration 1 (superseded): 151 tests passed.
- `swift build`: 0 `warning:` lines.
- Evidence also collected independently by a verifier agent (read-only), whose report I cross-checked against these runs.

## Checks

| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | Structural validation | pass | `openspec validate vial-layout-sync` exit 0, "valid"; one WARNING: requirement "Device choice" over 500 characters |
| 2 | Task completion | pass | 13 of 13 ticked, 5.4 recorded in `apply.md` iteration 2 |
| 3 | Requirement evidence | pass | All 17 requirements have file:line evidence, e.g. transport `VialTransport.swift:16-17,25,89-93,150`; protocol `VialProtocol.swift:22-43,79-86`; client `VialClient.swift:30-80`; device choice `DeviceChoice.swift:8-14`; session `KeyboardSession.swift:122-160,201-257`; visibility `GhostVisibility.swift:4-26`, `OverlayController.swift:179-181,332-334`; date `LayoutCache.swift:57-60`; placeholder `GhostView.swift:89-90`; source grep matches only `main.swift:3` |
| 4 | Scenario coverage | pass with warnings | 46 scenarios: 37 automated, 6 manual-only (discovery filter, responsive BLE refresh, click-through, menu-bar icon, no network/HID idle, menu items), 3 partial (stale reply, unplug event, first-launch visibility). Fresh `swift test` recorded above |
| 5 | Design and contract coherence | pass with warnings | Contracts and `apply.md` deviations match the code (see below) |
| 6 | Clean tree | pass | `git status --porcelain` empty; range recorded above |

### Contracts (check 5)

Matched with files compared: `VialProtocol`, `VialDevice`, `VialTransportError` (+`writeFailed`), `ConnectionKind`, `VialDescriptor`, `VialTransportEvent`, `VialDeviceSource` (class-bound), `VialTransport`, `ExchangeGate` (`accepts` variant, recorded), `VialClient` (`timeout`, `Failure`, recorded), `ConnectionState`, `SessionUpdate`, `DeviceChoice.pick`, `KeyboardSession` (`start`/`stop`, DEBUG hooks, recorded), `LayoutCache.date`/`saveIfChanged`/`lastUsedUID`, `Settings.hideWhenUnplugged` (default false).
Warning: `EntropyWatcher` is declared `: AnyObject` in `EntropyWatcher.swift:4`, which neither `plan.md` nor `apply.md` records.
Not verified: `VialTransport` runtime behaviour against IOKit (no unit-testable counterpart).

## Manual acceptance on the real Cornix (task 5.4, iteration 2)

Entropy not running, firmware V1.12. Details in `apply.md`.

- Evidence measured here: cold start over USB writes the cache in ~0.77 s (including app launch); layout read 0.136 s over USB and 2.04 s ×3 over BLE, identical to the fixture; unchanged refresh does not rewrite the cache file; idle footprint 17–21 MB (peak 22 MB), CPU 0.0 %.
- Confirmed by the user: unplug shows `Keyboard: Bluetooth` with the ghost kept; replug shows `Keyboard: USB`; Hide When Unplugged; edit in Entropy and quit shows the new layout; Entropy open pauses and quitting resumes.
- **Defects found and fixed**: manager never opened, so all exchanges timed out (`bd73c29`); removal callback reports registry ID 0, so unplug was never seen (`8f4673a`). Regression tests: `HardwareTransportTests` (opt-in, `CORNIX_HW=1`), `DeviceRegistryTests`.
- Not verified: app start while on Bluetooth (cache instantly, status after ~2 s, responsive UI) by eye; the user's step 6 was skipped because the app was closed. The BLE read time itself is measured.

## Issues

### CRITICAL
None.

### WARNING
1. **Stale `FE xx` reply only partly covered.** (BLE read ×3 and Entropy handover showed no mismatch; a late reply beyond the 250 ms quarantine is still untested.) `VialDevice.swift:50-56` accepts any report for `FE xx` (no echo exists); protection is the post-timeout quarantine of `min(timeout, 250 ms)` (`ExchangeGate.swift:9,106-116`). A reply later than that could be taken as the answer of the next `FE` request. `staleReplyDiscarded` covers only command `12`. Recommendation: confirm on hardware during 5.4 (BLE) that replies never arrive later than the quarantine; if they do, lengthen it or add a sequence check.
2. **BLE start-up by eye not confirmed.** See above. Recommendation: open the app while on Bluetooth once and check the cache shows at once and the menu reaches `Keyboard: Bluetooth` in ~2 s.
3. **Fixture is a stand-in.** `spike/fixtures/cornix-vial-definition.xz` is the JSON compressed with `xz`, not a device capture. The decoder handled the real keyboard's stream in the live tests, so the risk is low. Recommendation: replace it with the dump from `spike/vial-probe.swift` when convenient.
4. **`EntropyWatcher: AnyObject` unrecorded.** Add it to `plan.md` Contracts or `apply.md` deviations.

### SUGGESTION
1. Split the long "Device choice" requirement (validate warning) into the ordering rule and the last-used rule.
2. `showsPlaceholder` reuses `reloadEnabled` to mean "connected"; add a named `isConnected` helper.
3. Add a test for a valid UID with no stored file in `LayoutCacheTests` and one for the overlay visibility wiring.
4. `devices.open` failure has no retry until the next event; watch for it on first BLE reconnect.

## Next step

Push `feat/vial-layout-sync` to update PR #9 (finalize already ran; record the two fixes in `finalize.md`), then `/opsx-archive` after code review.
