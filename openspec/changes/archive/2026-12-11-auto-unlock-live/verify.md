# Verification Report

**Change**: `auto-unlock-live`
**Verified at**: `2026-12-11 13:20`
**Iteration**: `1`
**Verifier**: parent session (inline checks) + `superspec.verifier` (independent evidence) + real-keyboard run on the user's Cornix LP (USB)

---

## 1. Structural Validation (`openspec validate auto-unlock-live`)

- [x] The command passes for this change

```text
Change 'auto-unlock-live' is valid   (exit 0, run in the worktree this invocation)
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked: 6 of 6 (`openspec instructions apply`: complete 6, remaining 0)

| Open task | Reason | Blocks archive? |
|---|---|---|
| none | | |

---

## 3. Requirement Evidence

| Requirement | Operation | Status | Evidence |
|---|---|---|---|
| Opt-in live mode | MODIFIED | Pass | `LiveKeys.swift:65-112` (`EntryResult`, `enter(startsFlow:)`: locked and not suspended → `startFlow`); `LiveCoordinator.swift:118-128` applies the result; `recover` uses `recoverIfUnlocked` (`:267`, never starts a flow); `SessionCore.swift:117-120` no device while paused |
| Unlock flow | MODIFIED | Pass | `UnlockFlow.swift:24-39`; no user cancel in `KeyboardSession`/`SessionCore`/`SessionEvent`/`LiveCoordinator`; `LiveKeys.cancelUnlock` (`:134`) internal; unplug/switch → `disconnected()` (`LiveCoordinator.swift:146`) sends no `FE 08` |
| Unlock prompt | MODIFIED | Pass | `UnlockHintView.swift:6-43`; `GhostView.swift:154` (centre gap), `:84,:91` (placeholder), `HUDView.swift:32`; edit hints win (`GhostView.swift:146`, `HUDView.swift:30`); `UnlockPromptController.swift` deleted |
| Lock on exit and yield | MODIFIED | Pass | `AppDelegate.swift:87-89` → `KeyboardSession.stopForQuit` (`:65-74`) → `SessionCore.quitNow` (`:110`) → `LiveCoordinator.quitNow` (`:192-202`): outside `.unlocking` only `keys.stop()`, no `FE 08`; in `.unlocking` → `lockAbandoningRequest`; yield still locks: `SessionCore.swift:165-172` → `lockForYield` |
| Lock robustness | MODIFIED | Pass | `mayBeUnlocked` cleared only by a locked status or a successful lock (`LiveCoordinator.swift:210,241,271`); failed lock only logged; quit bounded by the 300 ms semaphore (`KeyboardSession.swift:65-74`), `muted` stops main-thread delivery |

Leftover grep (`locks the keyboard again when it quits`, `quit app → keyboard locked`, `lockNow`, `stopAndLock`) over README, docs/design.md, Sources, Tests: 0 matches.

---

## 4. Scenario Coverage

**Test command**: `swift test` (worktree, HEAD `ecaec30`, run twice in this invocation: parent and verifier)
**Result**: exit 0, **388 tests passed**, 0 issues; `swift build` 0 warnings

| Scenario | Test |
|---|---|
| Locked at connect | `KeyboardSessionTests.lockedConnectStartsUnlockWithoutUserAction`, `LiveKeysTests.lockedAtConnectStartsUnlock` |
| Already unlocked at connect | `unlockedAtConnectGoesLive`, `unlockedAtConnectWithCacheGoesLive` |
| Status read fails | `statusFailureStaysCached`, `LiveKeysTests.statusFailureSendsNoUnlockStart` |
| Declined is not retried | `declinedAutoFlowIsCachedAndNotRetried`, `LiveKeysTests.declinedAutoFlowNotRetried` |
| Paused keyboard | `pausedKeyboardOpensNoDeviceAndSendsNoUnlock` |
| Suspended at connect | `suspendedAtConnectSendsNoUnlock`, `LiveCoordinatorTests.suspendedConnectDoesNotAutoUnlock` |
| Declined keeps Unlock… available | `LiveCoordinatorTests.declinedAutoFlowKeepsUnlockAvailable`, `LiveMenuTests.lockedMenuOffersUnlock` |
| Pause during the automatic flow | `entropyDuringAutoUnlockSendsLock` |
| Quit during the automatic flow | `LiveCoordinatorTests.quitDuringAutoUnlockSendsLock` |
| Unlock succeeds / Countdown bounces | `LiveKeysTests.autoUnlockSucceedsThenPolls`, `countdownBounces` |
| Cancel (unplug / switch) | `unplugWhileUnlockingSendsNoLock`, `LiveKeysTests.stopDuringFlowSendsNoLockForTheFlow` |
| Unlock unavailable | `beginUnlockIgnoredWhenNotConnected`, `…WhenPaused`, `…WhenAlreadyLive`, `LiveKeysTests.secondBeginUnlockSendsNoSecondStart` |
| Legends / Missing legend | `UnlockPromptTests` |
| No separate window | **no automated test**; structural (panel type deleted) and seen on the real app |
| Hint ends with the flow | `UnlockPromptTests.stateFollowsTheFlow` (state level) |
| Quit while live / suspended / after silent entry | `stopForQuitWhileLiveLeavesKeyboardUnlocked`, `stopForQuitWhileSuspendedLeavesKeyboardUnlocked`, `LiveCoordinatorTests.silentLiveEntrySetsMayBeUnlockedAndQuitKeepsItUnlocked` |
| Quit during the unlock countdown | `stopForQuitWhileUnlockingEndsTheCountdown` |
| Next launch goes live | `unlockedAtConnectGoesLive` + real keyboard (below) |
| Entropy launches while live / Sleep / Device switch / Cached quit | `entropyWhileLiveLocksBeforeHookAndClose`, `wakeStillUnlockedResumesWithoutUnlock`, `deviceSwitchWhileLiveSendsNoLock`, `stopForQuitInCachedModeSendsNothing` |
| Quit after a failed poll | `failedPollWithStatusStillFailingKeepsLockPendingForYield` (pause lock), `quitWithoutHungPollSendsNoLock` (no quit lock) |
| Lock failure does not block the yield / Bounded quit | `failedLockDoesNotBlockHookOrClose`, `quitIsBoundedWhilePollHangs`, `quitWhileEntryStatusPendingSendsNoLock` |

**Real keyboard (Cornix LP, USB, Entropy not running), this change's final build:**
- Locked at launch → the app sent `FE 06` itself; hint "Hold A + S / Keep holding… n" in the centre gap; no other dialog.
- Unlock keys not held → flow timed out, keyboard stayed locked, ghost returned to the layer name quietly.
- User held A + S → keyboard reported unlocked (`FE 05` byte 0 = `01`).
- **Lock Keyboard on Quit** (added after PR #20): off (default) → quit leaves `FE 05` = `01`; on → quit leaves `FE 05` = `00`. 394 tests pass at the later commit.
- **Quit** (`osascript … quit`) → `FE 05` still `01` (not locked). **Relaunch** → `FE 05` still `01`, no hint, no hold; ghost live (screenshot: "Layer 2", `MO(2)` highlighted).
- Footprint 19 MB (< 30 MiB).
- **CPU while live: not verified.** Samples taken while the user was typing (live polling + redraw) read 2–8 % for both this build and the pre-change baseline `e8ffa69` (3–4 %), so they say nothing about the idle budget and show no regression. My own `FE 05` probe may also have disturbed the app (every reply goes to every reader). Idle CPU with hands off the keyboard still needs a clean measurement.
- Not verified: Bluetooth; HUD-mode hint on screen.

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code (auto start in `enterIfUnlocked`, three-way result, hint via `UnlockPromptState` subview, cancel removed, `quitNow` leaves the keyboard unlocked)
- [x] Contracts match the code: `EntryResult`, `recoverIfUnlocked`, removed cancel APIs, `UnlockHintView`, `GhostView.init(…unlock:)`

**Drift warnings** (non-blocking):

- Recorded in `apply.md` (internal): `@discardableResult` kept; `recoverIfUnlocked` returns `Bool`; extra `UnlockHintOr`; `unlock` parameter on `LayerBadge`/`HUDView`/`OverlayController.init`; renames `lockNow` → `quitNow`, `stopAndLock` → `stopForQuit`.
- Hint size/colour changed after the first receipt (visual only).

---

## 6. Clean Tree and Commit Range

- [x] Working tree clean before this file was written (`git status --porcelain` empty at `ecaec30`; `apply.md` range then corrected)

**Commit range**: `e8ffa69..ecaec30` (10 commits)

---

## Overall Decision

- [ ] PASS
- [x] PASS_WITH_WARNINGS
- [ ] FAIL

**Next step**: run `/opsx-continue` (worktree as working directory) to create the finalize artifact, then `/opsx-archive`.

## Issues

- **WARNING**: idle CPU under the ~0 % budget was not measured cleanly (see section 4). Recommendation: hands off the keyboard for 15 s while live and sample `ps -o %cpu` only, without running any HID probe; if it is still clearly above ~1 %, open a follow-up change for the 60 Hz USB poll loop (present before this change too).
- **WARNING**: Bluetooth auto unlock and the HUD-mode hint were not exercised on hardware.
- **WARNING**: security trade-off by user decision (default; **Lock Keyboard on Quit** turns it off): after a normal quit the keyboard stays unlocked, so other programs can write the keymap and read key presses until it is power-cycled. Documented in README and `docs/design.md`.
- **WARNING**: view-level scenarios "No separate window" and "Hint ends with the flow" have no SwiftUI test (state level only).
- **SUGGESTION**: main `live-keys` spec still describes quit locking and the opt-in purpose until `/opsx-archive` syncs the delta; hand-edit the Purpose line and the "Failure and reset handling" / "Polling suspension" wording then.
- **SUGGESTION**: the hint shows only ~25 s per attempt (firmware limit).
