# Verification Report

**Change**: `entropy-yield`
**Verified at**: `2026-12-10 20:54`
**Iteration**: `1`
**Verifier**: `parent agent (inline checks, no delegated verifier)`

---

## 1. Structural Validation (`openspec validate <change>`)

- [x] The command passes for this change

**Result**:

```text
openspec validate entropy-yield --strict -> Change 'entropy-yield' is valid
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked, or each open box has a recorded reason

7 boxes ticked, 0 open (`grep -c '\[x\]'` = 7, `grep -c '\[ \]'` = 0; apply progress 7/7).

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
| keyboard-session: Manual pause | ADDED | Pass | `KeyboardSession.swift:49` (`setPaused`), `:112` (`manualPause`), `:151-152` (set), `:169-171` (paused branch: yield, then state) |
| keyboard-session: Pause state and menu item | ADDED | Pass (state), Not verified (menu) | State: `KeyboardSession.swift:171` (Entropy wins); menu: `AppDelegate.swift:141,265-267` read in code, no run of the menu |
| keyboard-session: Yield hook | ADDED | Pass | `KeyboardSession.swift:25,28,107,215-218`; `closeConnection()` is called directly by unplug, device switch and `shutdown`, so the hook is only reachable from `yield()` |
| keyboard-session: Connection status | MODIFIED | Pass | `GhostVisibility.swift:35` ("Paused") |
| keyboard-session: Hide When Unplugged | MODIFIED | Pass | `GhostVisibility.effective` unchanged: only `.notConnected` hides; test `effectiveVisibilityManualPauseStaysVisible` |
| keyboard-session: Entropy gate | MODIFIED | Pass | `KeyboardSession.swift:169-171`, `:221`; Entropy quit while manually paused stays paused (`entropyQuitWhileManualPaused`) |
| keyboard-session: Reload Layout | MODIFIED | Pass | `KeyboardSession.swift:221` guard, `GhostVisibility.reloadEnabled` is false for both paused states |
| overlay-app-shell: Paused badge | ADDED | Pass (text), Not verified (placement) | Text: `GhostVisibility.swift:21-27`; drawn at `GhostView.swift:110,124`. Placement was checked only by the implementer's `ImageRenderer` snapshot, which I did not repeat |
| overlay-app-shell: Keyboard-dependent features deferred | MODIFIED | Pass | menu order at `AppDelegate.swift:133-142`: status, date, Reload Layout, Pause/Resume, Hide When Unplugged; no other keyboard items added |

---

## 4. Scenario Coverage

- [x] Every scenario maps to a test, or is recorded as by-hand
- [x] The project test command was run fresh in this step

**Test command**: `swift test` (in the worktree; also `swift build`, 0 warnings)
**Result**: exit 0, `Test run with 172 tests passed`, no failures

| Scenario | Test |
|---|---|
| Pause while connected | `manualPauseWhileConnected` |
| Pause before the keyboard is attached | `manualPauseBeforeAttach` |
| Resume reconnects | `resumeReconnects` |
| Entropy wins | `entropyWinsOverManual` |
| Resume while Entropy runs | `resumeWhileEntropyRuns` |
| Entropy quits while manually paused | `entropyQuitWhileManualPaused` |
| Not remembered | `startsUnpaused` |
| Pause item always enabled | **Not verified** (no UI test; by hand) |
| Hook before close / no device open / unplug / shutdown | `hookCalledBeforeClose`, `hookNotCalledWhenNoDevice`, `hookNotCalledOnUnplug`, `hookNotCalledOnShutdown` |
| Manual pause status | `statusTextManualPause` |
| Status follows plug events, Layout date | existing `statusFollowsPlug` and layout-date tests |
| Hidden when unplugged, Paused stays visible, Manually hidden stays hidden, Toggle off | existing visibility tests |
| Manual pause stays visible | `effectiveVisibilityManualPauseStaysVisible` |
| Entropy running at launch / launches while connected / quits | `entropyAtLaunch`, `entropyLaunchWhileConnected`, `entropyQuitRefreshes` |
| Reload disabled when paused manually / not connected / paused | `reloadDisabledWhenManuallyPaused`, `reloadDisabledWhenNotConnected`, `reloadDisabledWhenPaused` |
| Reload shows an edit | existing reload test |
| Badge while paused for Entropy / manually, No badge otherwise | `pausedBadgeText` |
| No device UI | **Not verified** (by hand: menu items read in code only) |

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code
- [x] Contracts in plan.md, with the Contract deviations recorded in apply.md, match the code, with one warning

**Design:** decision 1 (`pausedManually`, Entropy wins), 2 (`SessionEvent.pause`, flag in the actor, not persisted), 3 (flag in `AppDelegate`), 4 (`beforeYield` only in the paused branch) match the code. Decision 5 differs in layout only: the badge is a capsule overlay under the layer name (apply.md records why); not a Contract.

**Contracts:**

| Entry | Result |
|---|---|
| `ConnectionState.pausedManually` | Matches (`KeyboardSession.swift:4`) |
| `KeyboardSession.setPaused(_:)` | Matches (`:49`) |
| `SessionEvent.pause` | Matches (`:86`) |
| `KeyboardSession.init` | **Warning**: the plan says `beforeYield` goes "before the trailing `deliver` closure"; in the code it is the last parameter, after `deliver` (`:23-25`). Trailing-closure call sites still compile (and `AppDelegate` is unchanged). `apply.md` records no deviation for it. |
| `SessionCore.init` | Matches (`:121-126`, same parameter) |
| `SessionCore.yield()` | Matches (`:215-218`) |
| `GhostVisibility.pausedBadgeText(_:)` | Matches (`GhostVisibility.swift:21`) |
| `GhostVisibility.statusText` | Matches (`:35`) |

**Drift warnings** (non-blocking):

- `KeyboardSession.init` parameter order differs from the plan Contract (see above); update the plan entry or record it in `apply.md` "Contract deviations".

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --short` printed nothing before this file was written)

**Commit range**: `e432bac..8e33fc2` (8 commits, including the apply receipt)

---

## Overall Decision

- [ ] PASS: proceed with `/opsx-continue` to finalize
- [x] PASS_WITH_WARNINGS: proceed, noting: three checks are not verified, because nothing here can run the menu or the overlay (Pause item enabled and menu item set, badge placement in the real overlay); the issue's by-hand acceptance (start and quit Entropy with the real Cornix) was not run; one Contract order mismatch.
- [ ] FAIL: fix the cause, then re-apply (iteration N+1)

**Issues**

- CRITICAL: none.
- WARNING: `beforeYield` position in `KeyboardSession.init` differs from plan Contracts. Recommendation: edit the `KeyboardSession.init` row in `plan.md` to "last parameter" and list it under apply.md "Contract deviations".
- WARNING: by-hand acceptance from issue #4 is outstanding. Recommendation: with the real Cornix, start Entropy while the app runs (status "Paused — Entropy is open", badge visible, Entropy edits work), quit Entropy (edited keymap within a few seconds), and use Pause / Resume.
- SUGGESTION: the awaited hook can overlap an in-flight read (design Risk, accepted); add a gated-device race test when the lock command is implemented.

**Next step**:

Run `/opsx-continue` with the worktree as working directory to create the finalize artifact, then `/opsx-archive`. Do the by-hand check before or during the code review gate.
