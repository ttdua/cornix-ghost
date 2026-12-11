# Verification Report

**Change**: `layer-tracking`
**Verified at**: `2026-12-11 10:20`
**Iteration**: `1`
**Verifier**: parent (checks 1, 2, 4 test run, 6) with an independent `superspec.verifier` for checks 3, 4 (mapping) and 5; all results below re-checked in this run.

---

## 1. Structural Validation (`openspec validate layer-tracking`)

- [x] The command passes for this change

**Result**:

```text
Change 'layer-tracking' is valid   (exit 0)
2 warnings: requirement text >500 characters ("Layer state machine", "Layer tap and tap toggle")
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked

16 of 16 boxes `- [x]`, 0 open (`grep -c "^- \[x\]"` = 16, `"^- \[ \]"` = 0). `openspec instructions apply` reports 16/16.

| Open task | Reason | Blocks archive? |
|---|---|---|
| — | — | — |

---

## 3. Requirement Evidence

- [x] ADDED / MODIFIED: implementation evidence (file / line)
- [x] REMOVED: none in this change
- [x] RENAMED: none in this change

| Requirement | Operation | Status | Evidence (file:line) or reason |
|---|---|---|---|
| Layer state machine | ADDED | Pass | `LayerTracker.swift:19-50`, `LayerStack.swift:5-26`, `LayerAction.swift:19` |
| Press-time resolution | ADDED | Pass | `LayerTracker.swift:58`, `:116`; `LayerStack.resolve` |
| Momentary and toggle layers | ADDED | Pass | `LayerTracker.swift` press/release, `LayerAction.decode` |
| One-shot layer | ADDED | Pass | `LayerTracker.swift` `consumeOneShot`; `LayerAction.isModifier` `:39` |
| Layer tap and tap toggle | ADDED | Pass | `LayerTapTiming.swift:5-27` |
| Tracked layer shown in live mode | ADDED | Pass | `GhostModel.swift:107`, `:150-154`; `LayerLegends.swift` |
| Hold deadline timer | ADDED | Pass | `LayerHoldTimer.swift:2-37`; `GhostModel.swift:125`, `:154`, `:172` |
| Reset Layer | ADDED | Pass | `GhostModel.swift:189-193`, `:121-126`; `Hotkey.swift:95`; `MenuTitles.swift:3`; `AppDelegate.swift:119` |
| Known blind spots documented | ADDED | Pass | `README.md:23-28` |
| Cached-mode layer stepping | MODIFIED (layout-view) | Pass | `GhostModel.swift:183-185` (step no-op while live), `Hotkey.swift:95` |
| Highlight reset | MODIFIED (live-keys) | Pass | `GhostModel.swift:121-126` (`setMode` resets tracker) |
| No main-thread HID | MODIFIED (keyboard-session) | Pass | one timer only in `LayerHoldTimer.swift`; HID code unchanged |
| Idle performance budget | MODIFIED (overlay-app-shell) | Pass | `LayerHoldTimer` is the only new timer; no `TimelineView`/`withAnimation` in `Sources` |

---

## 4. Scenario Coverage

- [x] Every scenario maps to a test, or to a recorded manual/inherited check (below)
- [x] The project test command was run fresh in this step

**Test command**: `swift test` in `/Users/naicoi/Projects/oss/cornix-ghost.layer-tracking`, after `swift package clean`
**Result**: exit 0, 376 tests passed, 0 failures (`✘` count 0); clean `swift build` reports 0 warnings (`grep -c "warning:"` = 0).

All 63 delta scenarios were mapped. Layer-tracking scenarios use the plan's names in `LayerTrackerTests`, `LayerTrackerFixtureTests`, `GhostModelLiveTests` (`layerFollowsMO`, `heldKeyKeepsLegend`, `fixtureTransparentDimmed`, `noTimerWithoutLayerTap`, `holdTimerAppliesLayer`, `releaseCancelsTimer`, `resetWhileLive`, `resetWithHeldKey`, `resumeWithHeldKey`, `liveStopResetsTracker`, `pauseResetsTracker`, `stepIgnoredWhileLive`) and `ShortcutTests` (`baseLayerIDUnchanged`, `baseLayerTitle`, `resetLayerMenuTitle`). Inherited scenarios map to existing tests (`GhostModelTests.stepsThroughTenLayersAndWraps`, `resetGoesToZero`, `noLayoutIsNoOp`; `GhostModelLiveTests.cachedClearsHighlights`; `KeyboardSessionTests.idleNoTraffic`, `liveWithNoKeysMovingPublishesNothing`).

| Scenario | Status |
|---|---|
| Scenarios listed above | Pass (test exists and passes) |
| layer-tracking "Reset while a layer key is held" | Partial: `resetWithHeldKey` asserts layer 0 after the re-report and layer 1 after a later re-press, no assertion right after the release step (WARNING 3) |
| layer-tracking "README blind spots" | Not verified by test: manual text check of `README.md:23-28` |
| keyboard-session "Responsive during refresh" | Not verified: baseline scenario carried unchanged, no automated test (WARNING 2) |
| layout-view "Idle budget", overlay-app-shell "Idle footprint", "Live idle footprint" | Manual: measured by hand on the real keyboard (section 6 notes); not reproduced by the verifier |

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code, with one doc drift
- [x] Contracts in plan.md, with the Contract deviations in apply.md, match the code

**Drift warnings** (non-blocking):

- `design.md` names `apply(pressed:at:layout:)`; the code and plan use `apply(pressed:at:keymap:)` (`LayerTracker.swift:27`).
- `plan.md` says `resetLayer()` calls `tracker.resetLayers()` in both modes; in cached mode `GhostModel.swift:189-190` only sets `layerIndex = 0`. Equivalent in practice, because `setMode` already resets the tracker.

Contracts matched with the code: `LayerAction`, `LayerStack`, `LayerTapTiming`, `LayerTracker`, `LayerHoldTimer`, `KeycodeLegends.Range` (internal), `MenuTitles.resetLayer`, `GhostModel.init(settings:now:sleep:)`, `LayerLegends`, `step(by:)`, the `baseLayer` title. All apply.md "Contract deviations" are present in the code. `@MainActor` is on `GhostModel`, `ShortcutActions`, `AppDelegate`, `OverlayController` and `SuspensionObserver`.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --porcelain` empty before this receipt)

**Commit range**: `79391e1..7a6dcc6` (19 commits)

**Manual acceptance and performance (apply 5.1, 5.2)**, two connections, measured in this run on the built app:

| Mode | Transport | Footprint | CPU |
|---|---|---|---|
| cached idle (about 1 min) | USB (only transport present, `ioreg`) | 18 MB | 0.0 % |
| live idle (no key moving) | USB | 25 MB | main thread 0.0 % (`sample`: 2540 of 2540 samples idle in the run loop); total about 4–5 % from the three off-main `VialTransport` poll threads (60 Hz USB poll) |
| cached idle | BLE (earlier run, apply) | 17 MB | 0.0 % |
| live idle | BLE (earlier run, apply) | 26 MB | main thread 0.0 %, total about 2 % |

On USB the user confirmed the four thumb `MO` keys switch the shown layer instantly. Earlier on one Bluetooth LE connection the user confirmed all four thumb `MO` keys switch the shown layer without noticeable delay, and a key held while its `MO` is released first keeps the layer-1 legend. Measured on the built app: cached idle 17 MB footprint, 0.0 % CPU; live idle 26 MB, about 2 % total CPU, of which the main thread 0.0 % (the off-main polling thread is reported, not budgeted, by "Live idle footprint"). All are under the 30 MiB budget.

---

## Issues

**CRITICAL**: none.

**WARNING**
1. **Live CPU is not literally 0 %.** The off-main poll threads cost about 4–5 % total on USB (about 2 % on BLE) while live; the main thread is at 0.0 %. The spec scopes the zero-CPU requirement to the main thread and says the polling cost is "measured and reported, not budgeted to zero", and this is code from the earlier `live-keys` change, not from this one. Recommendation: accept; consider lowering the USB poll cost in a later change if it matters. (Resolved from the earlier "USB not measured" warning: USB is now measured.)
2. **"Responsive during refresh" has no test** (inherited baseline scenario, unchanged by this change). Recommendation: leave it, or add a test in a later change.
3. **`resetWithHeldKey` stops short of the release step.** Recommendation: add an assertion for layer 0 after `model.apply(.keys(pressed: []))` and before the next press.
4. **Doc drift** in `design.md` (`layout:` should be `keymap:`). Recommendation: fix the signature in `design.md` before archive.

**SUGGESTION**
1. Spec requirement text for "Layer state machine" and "Layer tap and tap toggle" exceeds 500 characters (validator warning); consider splitting when the specs are next touched.
2. Parked minors from review: `refreshResolved()` runs twice on a layout change (`GhostModel.swift:24-28`); `holdTimer` is optional only because of `self` capture in `init`.

---

## Overall Decision

- [ ] PASS
- [x] PASS_WITH_WARNINGS: no CRITICAL issues, fresh tests green (376/376); caps at warnings because the README text check is manual, one baseline scenario has no automated test, and live CPU is above zero off the main thread and one baseline scenario has no automated test.
- [ ] FAIL

**Next step**: run `/opsx-continue` with the worktree as working directory to create the finalize artifact, then `/opsx-archive`. 
