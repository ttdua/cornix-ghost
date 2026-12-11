# Apply Receipt

**Change**: `live-keys`
**Iteration**: `2`
**Applied at**: `2026-12-11`
**Executor**: `subagent-driven-development` (superspec.implementer per task, superspec.task-reviewer per task and whole branch; tasks run sequentially, one writer in the worktree)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.live-keys` (note: `wt` created it as `cornix-ghost.live-keys`; the session started in `cornix-ghost.feat-live-keys`, which holds the feature branch)
- **Worktree branch**: `live-keys`
- **Feature branch**: `feat/live-keys`
- **Base branch**: `main`

---

## Commits

- **Range**: `38bc60c..48547fd` (+ one docs commit for design.md and a doc comment; the receipt commit follows). Iteration 1 range was `38bc60c..ce96bce`.
- **Count**: `17` before the receipt

---

## Tasks

- **Completed**: `19 of 20` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: `5.3` (hand check on the real Cornix over USB and Bluetooth, footprint and CPU; cannot be done by an agent, to be done and recorded in the verify report). Include in that check: the unlock prompt does not beep while A/S are held (hardened with a key-swallowing panel, unobserved on hardware), quit right after a poll timeout still locks within the 300 ms bound (quarantine can exceed it), and the polling-thread CPU cost.

---

## Contract deviations

All internal; no `public` contract changed.

- `LiveKeys`: events come from `events: AsyncStream<LiveEvent>` instead of an `emit` closure (ordering); the clock is erased to `LiveClock`; `lastEnd: LiveEnd?` added; `enterIfUnlocked()`/`beginUnlock()` return `Bool`; `lock()` returns `Bool` and concurrent calls share one lock; after `stop()` every API is a no-op.
- `UnlockFlow`, `PollLoop`, `StopSignal`, `LiveEnd`: stop through a flag so the request in flight finishes (no 250 ms gate quarantine).
- `LiveCoordinator`: new `shutdown()`, `entering` flag, serialized teardown, `lockPending` closure, ordered forwarder stage; `LiveTiming` init parameter for tests.
- `SessionUpdate`: new case `.lockPending(Bool)` (menu must disable Unlock… while a lock is owed).
- `GhostVisibility.liveMenuTitle`: extra `lockPending` parameter; `GhostModel.liveMode`/`lockPending` are not `@Published` (read only when the menu opens); `GhostModel.keyPressStates` added; `UnlockPromptState.isUnlocking` added; menu helper is `KeyboardMenu.items`; `UnlockPromptController` lives in its own file; `UnlockPromptPanel` added.
- `mayBeUnlocked` is also set when `beginUnlock` is called, so a quit during the prompt locks.
- Iteration 2 (verify W1): on the quit path only, `LiveKeys.lockAbandoningRequest()` (called by `LiveCoordinator.lockNow()`) cancels the poll loop, unlock flow and recovery so `ExchangeGate` abandons a hung request; `FE 08` is then written after the gate's 250 ms quarantine (about 252 ms, was about 755 ms). `ExchangeGate` and the spec bound are unchanged. Cost: a normal Bluetooth quit with a poll in flight now blocks about 285 ms instead of about 60 ms (still within 300 ms). Yield and pause still wait for the request (`FE 08` → hook → close unchanged). Design.md Quit bullet and the `UnlockFlow` comment were updated. `FakeVialDevice` records send times (`sentAt`).
- Residual risk (review F1): a hung `FE 05` from `resume()` or the connect-time entry is not cancelled on quit, so `FE 08` can still queue behind it (500 ms + 250 ms).
- `plan.md` Contracts table was not updated for these internal changes; this list is the record.

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| Task 1 | sequential | 38bc60c..04013a6 | approved | n/a |
| Task 2 | sequential | 1ff59f3..d6ba6ea | approved with notes (notes fixed) | n/a |
| Task 3 | sequential | dede84a..5d3e262 (+ bc4eebd) | approved on 3rd review | n/a |
| Task 4 | sequential | 06f9d84..4f7d0f9 | approved with notes | n/a |
| Iteration 2 (W1-W3) | sequential | b398835..48547fd | approved (review: F1 residual, F2 docs fixed) | n/a |
| Task 5 | sequential | 78b0ed2..123e315 (docs; hardware step open) | whole-branch review approved | n/a |

Whole-branch review (38bc60c..1cb4ce8): Approve, no Critical or Important findings; Minor #1 fixed in ce96bce, #8 doc comment fixed.

---

## Next step

Run `/opsx-verify` again (iteration 2). Do the remaining hand check (task 5.3) on the Cornix and record the results there.
