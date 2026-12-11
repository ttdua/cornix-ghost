## Context

`KeyboardSession` (a facade over the `SessionCore` actor) identifies the keyboard, shows the cache, reads the layout in a detached job and closes the device on unplug, Entropy or manual pause. `VialClient` is a read-only value over a `VialDevice` whose transport already serialises requests (`ExchangeGate`, one in flight, quarantine after timeouts). `GhostModel` holds the layout and the cached-mode layer; `KeyBoardView` draws equatable `KeyView`s. docs/design.md fixes the protocol facts: locked matrix is all zeros; unlock is `FE 06` then `FE 07` polls while the user holds the keys from `FE 05`; USB poll 2.2 ms, BLE 31.5 ms.

## Goals / Non-Goals

**Goals:**
- Opt-in live mode on USB and BLE with no prompt unless the user asked.
- HID work and diffing off the main thread; a key change touches one key view.
- Keyboard locked on quit and on yield; sleep/hide/lock-screen only pause polling.

**Non-Goals:**
- Layer following (`LayerTracker`), keymap writes, persistence of live state, automatic unlock retry.

## Decisions

- **`LiveKeys` actor, separate from `SessionCore`.** It takes a `VialClient`, the matrix size and the transport kind, runs the unlock flow and poll loop, and reports through one callback. `SessionCore` only creates, cancels and forwards. Alternative: put the loop in `SessionCore` (rejected: god actor); main-thread timer (rejected: breaks the budget and cannot be reply-paced).
- **Lock-before-close ordering lives in `SessionCore.yield()`:** ask the loop to stop with a flag and let the request in flight finish (cancelling it would trigger the gate's 250 ms quarantine), send `FE 08` with a bounded timeout, call `beforeYield`, close. A failed lock is logged and does not stop the hook or the close. The session tracks `mayBeUnlocked` (set on unlock or silent live entry; cleared only by a status that says locked or a successful lock), so a failed poll never loses a pending lock. Sleep, hide, unplug and device switch skip the lock: the device is gone or must stay unlocked.
- **Pacing:** loop = `exchange(02 03)` → decode → diff → `await sleep(until: start + minInterval)` where `minInterval` is 1/60 s on USB and zero on BLE. `Task.sleep` only runs between requests inside the loop; the main thread has no timer.
- **Lock detection:** the matrix of a locked keyboard is all zeros, so a locked board and idle hands look the same. The loop therefore interleaves `FE 05` about once a second; `unlocked == false` ends live silently. The interval is a builder constant.
- **Event ordering:** `LiveKeys` reports through an `AsyncStream` drained by one consumer in `SessionCore`, so `.keys` can never overtake `.cached`. `beginUnlock` spawns the flow task and returns at once, so `cancelUnlock` is never queued behind it.
- **Matrix size:** `LiveKeys` is built in `identified()` from the cached layout and rebuilt in `finished()` when rows or cols differ from it; with no cache it starts after the first layout read.
- **Failed poll:** the loop ends, emits an empty key set, and the session re-reads `FE 05` a few times; unlocked → live again, locked → cached, unknown → cached with the lock still pending.
- **Units:** `LiveKeys` is split into `UnlockFlow` and `PollLoop` helpers; `LiveCoordinator` owns the live lifecycle, `mayBeUnlocked` and suspension reasons so `SessionCore` (moved to its own file) stays small. The countdown lives in a separate `UnlockPromptState` object so it never invalidates the ghost.
- **Unlock flow:** `FE 05` for the key list (skip `0xFF` slots), `FE 06`, then `FE 07` back-to-back with a ~100 ms minimum interval. Every `remaining` value is shown as-is (bounces allowed). It ends on `unlocked` (→ live), on `inProgress == false` while still locked (→ cached, prompt closes), on cancel, or on errors. Cancel does not send `FE 08`.
- **Suspension:** `SessionCore` holds `SuspendReason` flags (hidden, sleeping, screenLocked). Any set flag stops the loop (device stays open). Clearing the last flag re-checks `FE 05` and resumes polling when still unlocked, or drops to cached when not.
- **Quit:** `applicationWillTerminate` calls `session.stopAndLock(timeout:)`, which calls the core's `lockNow()` directly (not through the event stream, which may be busy) and blocks the main thread at most ~300 ms on a semaphore. The lock path sends `FE 08`, signals, and delivers nothing to the main actor first, so there is no deadlock; failure is logged, not shown. Reason: the process exits right after, so a fire-and-forget task would be killed. Only on this quit path the poll loop, unlock flow and recovery are cancelled (`lockAbandoningRequest`): a poll hung in flight would otherwise hold the gate for its full timeout plus quarantine (about 750 ms), past the 300 ms bound. The gate then abandons the request and, after its 250 ms quarantine, writes `FE 08` (about 252 ms measured against the fake device; none when no request is in flight). Yield and pause keep waiting for the request. Residual: a hung `FE 05` read from `resume()` or the connect-time entry is not cancelled on quit.
- **Press state per key:** `GhostModel` owns a `KeyPressState` (`ObservableObject`, one `@Published pressed`) per matrix position, rebuilt with the layout. `KeyView` stays `Equatable` and embeds a tiny observing subview for the highlight, so a press invalidates one key. No animation.
- **Unlock prompt:** an `NSPanel` (`UnlockPromptController`) driven by `UnlockPromptState`; legends come from cached layer 0 via `KeycodeLegends`, falling back to "row,col".
- **Hotkey:** `HotkeyAction.unlockLive`, appended last, no default shortcut.

## Risks / Trade-offs

- [Lock check cadence leaves up to ~1 s of stale highlight after a re-lock] → acceptable; zeros show nothing anyway.
- [Quit blocks up to 300 ms] → bounded; documented.
- [Polling 60 Hz on USB costs CPU on a background thread] → capped; cost reported in the verify report, main thread stays idle.
- [BLE drop mid-poll] → timeouts end the loop, the existing unplug/attach path reconnects and re-enters live through the connect check.
- [Crash leaves keyboard unlocked] → accepted by docs/design.md.
