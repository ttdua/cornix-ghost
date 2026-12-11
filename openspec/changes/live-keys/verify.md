# Verification Report

**Change**: `live-keys`
**Verified at**: `2026-12-11 07:42`
**Iteration**: `1`
**Verifier**: parent session (fresh test run, hand-check relay, probe) plus an independent read-only verifier agent (superspec.verifier) for checks 3, 4 and 5

---

## 1. Structural Validation (`openspec validate live-keys`)

- [x] The command passes for this change

```text
Change 'live-keys' is valid   (exit 0, run in /Users/naicoi/Projects/oss/cornix-ghost.live-keys)
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked, or each open box has a recorded reason (19 of 20 ticked)

| Open task | Reason | Blocks archive? |
|---|---|---|
| 5.3 Hand-check on the Cornix over USB and BLE | Done on USB only (see "Hand check" below). Not done: Bluetooth, and footprint/CPU measured while live with no keys moving (only cached mode was measured: 18 MB, 0 % CPU). | No for the code; the user decides whether to defer BLE and the live footprint check or do them before finalize. |

### Hand check (task 5.3), build of ce96bce, USB, Cornix LP (Vial protocol 6)

| Item | Result | Evidence |
|---|---|---|
| App starts in cached mode | Pass | Observed by the verifier: pid started, footprint 18 MB, 0.0 % CPU after 5 s, no prompt |
| Unlock… prompt "Hold A + S", countdown, no beep | Pass | Reported by the user; not observed by the verifier |
| Q / W / E / Space light the right keys | Pass | Reported by the user; not observed by the verifier |
| Sleep / wake keeps live without unlocking again | Pass | Reported by the user; not observed by the verifier |
| Quit → keyboard locked | Pass | Observed: after quit `spike/vial-probe` (read-only commands) reported `unlocked=false inProgress=false`, 418 polls, 0 failures. The user reported the session had gone live before quitting. |
| Bluetooth: Unlock…, live keys, quit → locked | **Not verified** | Not tried |
| Footprint and CPU while live with no keys moving; polling-thread CPU | **Not verified** | Only the cached-mode numbers above were taken |
| Quit right after a poll timeout still locks within 300 ms | **Not verified** | See W1 |

---

## 3. Requirement Evidence

- [x] ADDED / MODIFIED: implementation evidence (file / line)
- [x] REMOVED: none in this change
- [x] RENAMED: none in this change

| Requirement | Operation | Status | Evidence (file:line) or reason |
|---|---|---|---|
| keyboard-session: No main-thread HID | MODIFIED | Pass | SessionCore.swift:38, LiveKeys.swift:17, PollLoop.swift:41,71 |
| keyboard-session: Yield hook | MODIFIED | Pass | SessionCore.swift:169-175 (lock before hook) |
| live-keys: Opt-in live mode | ADDED | Pass | LiveKeys.swift:68-86, LiveCoordinator.swift:113, UnlockFlow.swift:27 |
| live-keys: Unlock status and poll parsing | ADDED | Pass | VialProtocol.swift:56-68 |
| live-keys: Matrix bitmap decode | ADDED | Pass | VialProtocol.swift:71-83 |
| live-keys: Unlock flow | ADDED | Pass | UnlockFlow.swift:22-48, LiveKeys.swift:90-110 |
| live-keys: Unlock prompt | ADDED | Pass | UnlockPrompt.swift:27-39, UnlockPromptController.swift |
| live-keys: Key polling and diffs | ADDED | Pass | PollLoop.swift:52-87, LivePacing.swift:5-10 |
| live-keys: Failure and reset handling | ADDED | Pass | PollLoop.swift:81-83, LiveCoordinator.swift:225-257 |
| live-keys: Highlight reset | ADDED | Pass | LiveKeys.swift:253-270, GhostModel.swift:78-99 |
| live-keys: Held-key highlight | ADDED | Pass | GhostModel.swift:104-109, KeyView.swift:88-103 |
| live-keys: Return to cached mode | ADDED | Pass | PollLoop.swift:78, LiveKeys.swift:264-272 |
| live-keys: Lock on exit and yield | ADDED | Pass | SessionCore.swift:171, AppDelegate.swift:92, LiveCoordinator.swift:182-196 |
| live-keys: Lock robustness | ADDED | Pass (see W1) | LiveCoordinator.swift:53-55,183,191-195, KeyboardSession.swift:73 |
| live-keys: Polling suspension | ADDED | Pass | SuspensionObserver.swift:18-26, LiveKeys.swift:114-149 |
| live-keys: Live menu item and hotkey | ADDED | Pass | GhostVisibility.swift:30-36, KeyboardMenu.swift:36-38, Hotkey.swift:81,127 |
| vial-protocol: Unlock and matrix command encoding | ADDED | Pass | VialProtocol.swift:37-41 |
| vial-protocol: No writes to the keymap | MODIFIED | Pass | command builders only at VialProtocol.swift:22-41 (FE 00/01/02/05-08, 02 03, 11, 12) |
| overlay-app-shell: Keyboard-dependent features deferred | MODIFIED | Pass | KeyboardMenu.swift:28-40 |
| overlay-app-shell: No ZSA-specific code | MODIFIED | Pass | rg hit only main.swift:3 (credit comment) |
| overlay-app-shell: Idle performance budget | MODIFIED | Not verified (partly) | No new timer/animation in code; cached idle measured 18 MB / 0 %; live idle not measured |

---

## 4. Scenario Coverage

- [x] Every scenario maps to a test, except the manual ones listed below
- [x] The project test command was run fresh in this step

**Test command**: `timeout 300 swift test` in the worktree
**Result**: `Test run with 304 tests passed` (0 warnings from `swift build`); also `swift test --filter deviceSwitchWhileLiveSendsNoLock` passed (1 test).

The verifier mapped about 87 scenarios to tests (names in the verifier report; main ones: LiveKeysTests, KeyboardSessionTests live suite, VialProtocolTests/VialLiveProtocolTests, VialClientTests, GhostModelLiveTests, UnlockPromptTests, LiveMenuTests, ShortcutTests, SuspensionObserverTests, LiveCoordinatorTests). Gaps:

| Scenario | Test | Note |
|---|---|---|
| Idle footprint | manual | Cached: 18 MB, 0 % CPU measured in this run |
| Live idle footprint | manual | Not verified |
| No timers or animation when idle | grep | rg shows no new Timer/TimelineView/animation in new code |
| Source grep, No network or HID | grep / existing | Pass by inspection |
| Responsive during refresh | none | Existing scenario, unchanged by this change |
| Bluetooth pacing | LiveKeysTests.bluetoothNeverSleeps | Weaker than the scenario (instant fake, no 30 ms reply), see W3 |
| Highlights cleared on pause | GhostModelLiveTests.cachedClearsHighlights + suspension tests | Covered in two halves, see W2 |

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code
- [x] Contracts in plan.md, with the Contract deviations recorded in apply.md, match the code

**Drift warnings** (non-blocking):

- plan.md's Contracts table was not updated for the internal changes (events as `AsyncStream`, `lastEnd`, `Bool` returns, `.lockPending`, `LiveCoordinator` additions, `KeyboardMenu`, `UnlockPromptPanel`). Each is recorded in apply.md "Contract deviations" and matches the code.
- design.md says the lock path cancels nothing in flight; the code matches, but see W1 for its latency consequence.

Every Contracts entry could be compared with the code; none is "not verified". Design decisions checked: lock-before-hook, stop by flag, `mayBeUnlocked` semantics, ordered events, matrix size from the cached layout, hotkey last with no default, quit `stopAndLock` 300 ms.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean

**Commit range**: `38bc60c..2c34a0f` (18 commits, branch `live-keys`; the verify receipt commit follows)

---

## Issues

**CRITICAL**: none.

**WARNING**
- **W1: quit can end with the keyboard still unlocked if a poll is hanging.** `LiveKeys.lock()` first waits for the poll in flight (up to the 500 ms request timeout) and `stopAndLock` gives up after 300 ms (KeyboardSession.swift:73), so a Bluetooth timeout right at quit can skip `FE 08`. Tests use 50 ms timeouts and do not cover it. Recommendation: cap the in-flight wait on the quit path at about 100-150 ms before sending `FE 08`, or accept it and re-check on BLE during the hand check.
- **W2: "Highlights cleared on pause" has no end-to-end session test.** Add `#expect(liveEvents.last == .cached)` to the Entropy and manual pause tests in KeyboardSessionTests.
- **W3: "Bluetooth pacing" test uses an instant fake.** Add a 30 ms `replyDelay` variant asserting each request starts after the previous reply.
- **W4: not verified, by design of the evidence:** Bluetooth hand check, live footprint/CPU, and the unobserved items in the hand-check table (reported by the user, not seen by the verifier).

**SUGGESTION**
- S1: scan every command sent over a full live session at session level (whitelist), like `onlyReadCommands`.
- S2: a test that scans Sources for Timer/TimelineView and banned names. Note `HUDView.swift:49` (value-bound one-shot animation, predates this change) and `DispatchSourceTimer` in ExchangeGate (per-request timeouts on the transport queue, off main); confirm they are not what the idle-budget requirement means.
- S3: update the plan.md Contracts table, or keep apply.md as the record.
- S4: during this session a stale `swiftpm-testing-helper` process for `deviceSwitchWhileLiveSendsNoLock` (pid 61607) was found running and was killed; the test passes alone (0.17 s) and in 5+ full runs. The cause was probably an earlier hang that was fixed, but a rerun on CI is worth watching.
- Minor findings of the whole-branch review not fixed (stale highlight when the layout is replaced with the same matrix size while live; `lockPending` stays true after recovery is exhausted so Unlock… stays disabled until replug or Pause/Resume; owed-lock flag is dropped on reconnect if `FE 05` times out) are accepted for this change.

---

## Overall Decision

- [ ] PASS
- [x] PASS_WITH_WARNINGS: no CRITICAL issue, fresh tests green (304 passed). Capped because the Bluetooth check, the live footprint/CPU check and the quit-after-timeout behaviour are not verified, and W1-W3 remain.
- [ ] FAIL

**Next step**:

Decide on W1 (quick fix, then `/opsx-apply` iteration 2 and verify again) or accept it. Optionally do the BLE and live-footprint checks first. Then run `/opsx-continue` with the worktree as working directory to create the finalize artifact, and `/opsx-archive`.
