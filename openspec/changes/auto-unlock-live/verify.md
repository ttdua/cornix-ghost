# Verification Report

**Change**: `auto-unlock-live`
**Verified at**: `2026-12-11 11:40`
**Iteration**: `1`
**Verifier**: parent session (inline checks) with a real-keyboard run on the user's Cornix LP (USB)

---

## 1. Structural Validation (`openspec validate auto-unlock-live`)

- [x] The command passes for this change

```text
Change 'auto-unlock-live' is valid   (exit 0)
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked (6 of 6; `openspec instructions apply` reports complete 6, remaining 0)

| Open task | Reason | Blocks archive? |
|---|---|---|
| none | | |

---

## 3. Requirement Evidence

| Requirement | Operation | Status | Evidence |
|---|---|---|---|
| Opt-in live mode (auto start on connect, once, not paused/suspended, status failure cached) | MODIFIED | Pass | `LiveKeys.swift:87` `enter(startsFlow:)`; `LiveCoordinator.swift` `connected` (EntryResult switch); `SessionCore` opens no device when paused |
| Unlock flow (no user cancel; session-only stop; pause/quit lock) | MODIFIED | Pass | `LiveKeys.swift` `cancelUnlock` internal; `KeyboardSession`/`SessionCore`/`LiveCoordinator` cancel removed; `lockIfOwed` covers `mode == .unlocking` |
| Unlock prompt (hint in ghost, no window) | MODIFIED | Pass | `UnlockHintView.swift`; `GhostView.swift:154` (centre gap and placeholder), `HUDView.swift:32`; `UnlockPromptController.swift` deleted |

---

## 4. Scenario Coverage

**Test command**: `swift test` (run fresh at `cc2cc16`)
**Result**: exit 0, **388 tests passed**; `swift build` 0 warnings

| Scenario | Test |
|---|---|
| Locked at connect | `KeyboardSessionTests.lockedConnectStartsUnlockWithoutUserAction`, `LiveKeysTests.lockedAtConnectStartsUnlock` |
| Already unlocked at connect | `KeyboardSessionTests.unlockedAtConnectGoesLive` |
| Status read fails | `LiveKeysTests.statusFailureSendsNoUnlockStart` |
| Declined is not retried | `KeyboardSessionTests.declinedAutoFlowIsCachedAndNotRetried`, `LiveKeysTests.declinedAutoFlowNotRetried` |
| Paused keyboard | `KeyboardSessionTests.pausedKeyboardOpensNoDeviceAndSendsNoUnlock` |
| Suspended at connect | `KeyboardSessionTests.suspendedAtConnectSendsNoUnlock`, `LiveCoordinatorTests.suspendedConnectDoesNotAutoUnlock` |
| Declined keeps Unlock… available | `LiveCoordinatorTests.declinedAutoFlowKeepsUnlockAvailable` + `LiveMenuTests.lockedMenuOffersUnlock` |
| Pause during the automatic flow | `KeyboardSessionTests.entropyDuringAutoUnlockSendsLock` |
| Quit during the automatic flow | `LiveCoordinatorTests.quitDuringAutoUnlockSendsLock` |
| Unlock succeeds | `LiveKeysTests.autoUnlockSucceedsThenPolls` |
| Countdown bounces | `LiveKeysTests.countdownBounces` |
| Cancel (unplug / device switch) | `KeyboardSessionTests.unplugWhileUnlockingSendsNoLock`, `LiveKeysTests.stopDuringFlowSendsNoLockForTheFlow` |
| Unlock unavailable | existing `beginUnlockIgnoredWhen…` tests |
| Legends / Missing legend | `UnlockPromptTests` |
| No separate window | structural: no panel type remains (grep clean); verified by eye on the real app |
| Hint ends with the flow | `UnlockPromptTests.stateFollowsTheFlow` |

**Real keyboard (Cornix LP, USB, no Entropy running):**
- Locked at launch → app sent `FE 06` by itself; `FE 05` showed in-progress; the hint "Hold A + S / Keep holding… 2" appeared in the centre gap (screenshot). No other dialog.
- Not held → flow timed out, keyboard stayed locked, ghost returned to "Base" quietly.
- User held the unlock keys → hint disappeared, held keys highlighted (screenshot), keyboard reported unlocked.
- App quit → `FE 05` reported locked (`00`).
- Idle: `footprint` 18 MB (< 30 MiB), CPU 0.0 %.
- Not verified: Bluetooth transport; the HUD-mode hint on screen (placeholder canvas hint was not seen either, unit-level only).

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code (auto start inside `enterIfUnlocked`, three-way result, hint via `UnlockPromptState` subview, cancel removed, `LiveKeys.cancelUnlock` kept internal)
- [x] Contracts: `EntryResult`, `recoverIfUnlocked`, removed cancel APIs, `UnlockHintView`, `GhostView.init(…unlock:)` match the code

**Drift warnings** (non-blocking):

- Contract deviations recorded in `apply.md` (internal): `@discardableResult` kept, `recoverIfUnlocked` returns `Bool`, extra `UnlockHintOr` wrapper and `unlock` parameter on `LayerBadge`, `HUDView`, `OverlayController.init`. Matches the code.
- After the receipt, hint size and colour were raised (centre gap font x1.8, yellow) because it was hard to see; this is visual only and not in the Contracts.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --porcelain` empty before writing this file)

**Commit range**: `e8ffa69..cc2cc16` (apply.md recorded `e8ffa69..33cf501`; one later commit changed hint size/colour)

---

## Overall Decision

- [ ] PASS
- [x] PASS_WITH_WARNINGS: Bluetooth and HUD-mode hint were not exercised on the real keyboard; the hint style changed after the apply receipt.
- [ ] FAIL

**Next step**: run `/opsx-continue` with the worktree as working directory to create the finalize artifact, then `/opsx-archive`.

## Issues

- **WARNING**: Bluetooth connect with auto unlock untested on hardware (unit tests cover pacing via the fake BT device). Recommendation: try once over Bluetooth before release.
- **SUGGESTION**: the hint is visible only about 25 s per attempt (firmware limit); consider a longer-lived indicator in a later change if users miss it.
- **SUGGESTION**: archive step must hand-edit the main `live-keys` spec Purpose line and the "Failure and reset handling" / "Polling suspension" wording (see design.md).
