## 1. Protocol: commands, parsing, matrix decode

Blocked by: none

- [x] 1.1 Add `FE 05/06/07/08` and `02 03` command encoders to `VialProtocol` with tests
- [x] 1.2 Parse unlock status (skip `0xFF` slots) and unlock poll replies; reject short replies
- [x] 1.3 Decode the matrix bitmap for rows × cols; reject truncated replies
- [x] 1.4 Add `VialClient` methods `unlockStatus`, `startUnlock`, `pollUnlock`, `lock`, `matrixState`; update the "read commands only" doc comment; extend `FakeVialDevice` with an unlock/matrix script

## 2. LiveKeys unit: unlock flow and poll loop

Blocked by: 1

- [x] 2.1 Pure helpers: pressed-set diff and per-transport pacing interval, with tests
- [x] 2.2 `LiveKeys` actor: unlock flow (status, start, poll, cancel, bounce, failures) reporting through a callback
- [x] 2.3 Poll loop with one request in flight, USB cap, BLE reply pacing, periodic `FE 05` lock check, failure handling
- [x] 2.4 `suspend()` / `resume()` (re-check status, empty baseline) and `lock()` that waits for the loop to end

## 3. Session integration

Blocked by: 2

- [x] 3.1 `SessionUpdate` cases for live mode and key diffs; session API `beginUnlock`, `cancelUnlock`, `setSuspended(reason:)`, `stopAndLock(timeout:)`
- [x] 3.2 `SessionCore`: connect-time status check (silent live, else cached), create/cancel `LiveKeys` with the connection
- [x] 3.3 Lock before `beforeYield` on Entropy and manual pause; no lock on unplug, device switch, suspension
- [x] 3.4 Suspension reasons (hidden, sleep, screen lock) and resume path; state-transition tests (cached ↔ live)

## 4. Model, rendering and app shell

Blocked by: 3

- [x] 4.1 `GhostModel`: live mode, unlock prompt state and per-position `KeyPressState` rebuilt with the layout; clear on live stop
- [x] 4.2 `KeyView` highlight through a per-key observer without invalidating other keys; no animation
- [x] 4.3 Menu item ("Live keys: off — Unlock…" / "Live keys: on" / disabled) and `HotkeyAction.unlockLive` with no default shortcut
- [x] 4.4 `UnlockPromptController` panel ("Hold A + S", countdown, Cancel) with legend lookup and "row,col" fallback
- [x] 4.5 Wire `AppDelegate`: unlock action, suspension notifications (`NSWorkspace` sleep/wake, screen lock/unlock, ghost hidden), quit → `stopAndLock`

## 5. Verification

Blocked by: 4

- [ ] 5.1 `swift build` with zero warnings and `swift test` green
- [ ] 5.2 Update README/docs mention of live keys if any section describes the deferred state
- [ ] 5.3 Hand-check on the Cornix over USB and BLE per the issue (Unlock…, A+S, Q/W/E/Space, quit → locked, sleep/wake) and measure footprint and CPU; record in the verify report
