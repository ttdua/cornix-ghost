# Verification Report

**Change**: `live-keys`
**Verified at**: `2026-12-11`
**Iteration**: `2`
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
| (none) | 5.3 is done and ticked after this verify: hand check on USB and Bluetooth, plus the live-idle measurement (25 MB, main thread idle, polling cost about 2 % of a core) taken afterwards on Bluetooth. | No |

### Hand check (task 5.3), Cornix LP (Vial protocol 6). USB rows: build ce96bce. Bluetooth rows: build bef9b5b (includes the quit-lock fix)

| Item | Result | Evidence |
|---|---|---|
| App starts in cached mode | Pass | Observed by the verifier: pid started, footprint 18 MB, 0.0 % CPU after 5 s, no prompt |
| Unlock… prompt "Hold A + S", countdown, no beep | Pass | Reported by the user; not observed by the verifier |
| Q / W / E / Space light the right keys | Pass | Reported by the user; not observed by the verifier |
| Sleep / wake keeps live without unlocking again | Pass | Reported by the user; not observed by the verifier |
| Quit → keyboard locked | Pass | Observed: after quit `spike/vial-probe` (read-only commands) reported `unlocked=false inProgress=false`, 418 polls, 0 failures. The user reported the session had gone live before quitting. |
| Bluetooth: Mac sees the raw HID device | Pass | Observed: probe listed Cornix over Bluetooth Low Energy, Vial protocol 6, `FE 05` locked |
| Bluetooth: status "Keyboard: Bluetooth", menu "Live keys: off — Unlock…", Unlock… prompt with the countdown (including bounce), no beep, live keys Q/W/E/Space | Pass (reported) | Reported by the user ("đều ổn"); not observed by the verifier, and the user did not report the individual items separately |
| Bluetooth: quit → keyboard locked | Pass | Observed: after quit the probe reported `unlocked=false inProgress=false`, 34 polls, 0 failures, 30.0 ms average latency |
| Footprint while live, no keys moving (Bluetooth, build 14529b3) | Pass | Observed: `phys_footprint` 25 MB (peak 25 MB), under the 30 MiB budget; cached mode 18 MB. An earlier reading of 26 MB was taken while keys may still have been moving and is superseded. |
| Main thread while live, no keys moving | Pass | Observed: a 10 s `sample` showed 8259 of 8259 main-thread samples waiting in `mach_msg` inside the run loop; no SwiftUI, `PressHighlight`, `KeyView` or `GhostView` frame ran (sample saved at /tmp/live-idle-sample.txt, not committed). No per-thread percentage was taken; "about 0 %" rests on the call graph. |
| Polling-thread cost while live, no keys moving | Recorded | Observed: process CPU about 1.5 to 2.4 % (6 samples, mean about 1.9 %); `top` 2.1 to 2.2 %. Almost all `CornixGhost.VialTransport` samples (8106 of 8176) were inside `IOHIDDeviceSetReport` waiting for the device. This is the polling cost the issue asks to note; it is not a main-thread cost. |
| App was live during that measurement | Inferred | The user said they had unlocked and let go; the transport thread was sending requests continuously, which cached mode never does. The agent did not see the menu. |
| Bluetooth: quit after the idle measurement → keyboard locked | Pass | Observed: probe after quit reported `unlocked=false inProgress=false`, 20 polls, 0 failures |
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
**Result**: iteration 2: `Test run with 310 tests passed`, run 3 times (0 warnings from `swift build` after touching every source). Iteration 1 was 304 passed.

The verifier mapped about 87 scenarios to tests (names in the verifier report; main ones: LiveKeysTests, KeyboardSessionTests live suite, VialProtocolTests/VialLiveProtocolTests, VialClientTests, GhostModelLiveTests, UnlockPromptTests, LiveMenuTests, ShortcutTests, SuspensionObserverTests, LiveCoordinatorTests). Gaps:

| Scenario | Test | Note |
|---|---|---|
| Idle footprint | manual | Cached: 18 MB, 0 % CPU measured in this run |
| Live idle footprint | manual | Pass on Bluetooth: 25 MB, main thread idle (see hand-check table); polling-thread CPU about 2 % recorded |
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

**Commit range**: `38bc60c..bef9b5b` (branch `live-keys`; the verify receipt commit follows). Working tree clean at `bef9b5b`.

---

## Issues

**CRITICAL**: none.

**WARNING**
- **W1 (iteration 1) - resolved:** on the quit path only, `LiveKeys.lockAbandoningRequest()` cancels the poll loop, unlock flow and recovery, so a hung poll no longer blocks `FE 08`: written about 252 ms after quit instead of about 755 ms (measured against the fake device, three runs; tests `quitWritesLockWithinBoundWhilePollHangs` on and off the main actor fail without the fix). Yield and pause still wait for the request, test `entropyWhilePollHangsWaitsForThePollBeforeLock`. Trade-off accepted by the user: a normal Bluetooth quit with a poll in flight now blocks about 285 ms instead of about 60 ms, inside the 300 ms bound with about 48 ms of headroom.
- **W2 - resolved:** Entropy and manual-pause tests assert `.cached` is the last live event delivered to main, and a held-key case asserts `.keys([])` then `.cached`.
- **W3 - resolved:** `bluetoothRequestStartsFollowReplies` uses a 30 ms reply delay (gaps at least 28 ms, no pacing sleeps).
- **W5 (new, from the iteration 2 review, F1):** a hung `FE 05` read issued by `resume()` after wake, or by the connect-time entry, is not cancelled on quit; `FE 08` queues behind it (500 ms + 250 ms) and can miss the 300 ms bound. Not reproduced on hardware. Recommendation: store the resume/entry task and cancel it in `lockAbandoningRequest`, as a follow-up change, or accept the residual risk.
- **W4 - mostly resolved:** the Bluetooth hand check and the live-idle measurement were done (see table). Items reported by the user were not observed by the verifier. The 252 ms and 285 ms quit figures come from the fake device, not from a real Bluetooth keyboard, and the quit-with-hung-poll case was not exercised on hardware. The live-idle figures were taken on Bluetooth only, not on USB.

**SUGGESTION**
- S1: scan every command sent over a full live session at session level (whitelist), like `onlyReadCommands`.
- S2: a test that scans Sources for Timer/TimelineView and banned names. Note `HUDView.swift:49` (value-bound one-shot animation, predates this change) and `DispatchSourceTimer` in ExchangeGate (per-request timeouts on the transport queue, off main); confirm they are not what the idle-budget requirement means.
- S3: update the plan.md Contracts table, or keep apply.md as the record.
- S4: during this session a stale `swiftpm-testing-helper` process for `deviceSwitchWhileLiveSendsNoLock` (pid 61607) was found running and was killed; the test passes alone (0.17 s) and in 5+ full runs. The cause was probably an earlier hang that was fixed, but a rerun on CI is worth watching.
- Minor findings of the whole-branch review not fixed (stale highlight when the layout is replaced with the same matrix size while live; `lockPending` stays true after recovery is exhausted so Unlock… stays disabled until replug or Pause/Resume; owed-lock flag is dropped on reconnect if `FE 05` times out) are accepted for this change.

---

## Overall Decision

- [ ] PASS
- [x] PASS_WITH_WARNINGS: no CRITICAL issue, fresh tests green (310 passed, 3 runs). Capped by the remaining warnings: W5 (quit right after a wake with a hung `FE 05`, not tested on hardware), the quit figures measured on the fake device only, and the user-reported hand-check items. The live-idle footprint and main-thread checks are done. W1-W3 are fixed.
- [ ] FAIL

**Next step**:

Finalize is done (PR #11). Run `/opsx-archive` on this feature branch after the PR review.
