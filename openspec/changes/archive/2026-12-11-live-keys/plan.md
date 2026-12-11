# Live keys Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Opt-in Vial unlock and live key highlighting over USB and Bluetooth, never nagging when locked, always locking on exit/yield.

**Architecture:** Pure protocol functions (`VialProtocol`) → `VialClient` methods → a `LiveKeys` actor (unlock flow, paced poll loop, diffs) owned by `SessionCore`, which adds lifecycle wiring, lock-before-yield and suspension. `GhostModel` holds per-position press state; `KeyView` observes only its own position.

**Tech Stack:** Swift 5 mode, macOS 14, Swift Testing, AppKit/SwiftUI, IOKit. No new dependencies.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `VialProtocol.unlockStatusCommand/unlockStartCommand/unlockPollCommand/lockCommand/matrixCommand` | new | `static func …() -> [UInt8]` (32 bytes: `FE 05`, `FE 06`, `FE 07`, `FE 08`, `02 03`) | no |
| `VialProtocol.UnlockStatus` | new | `struct { unlocked: Bool; inProgress: Bool; keys: [MatrixPosition] }`, `Equatable, Sendable` | no |
| `VialProtocol.UnlockPoll` | new | `struct { unlocked: Bool; inProgress: Bool; remaining: Int }` | no |
| `MatrixPosition` | new | `struct { row: Int; col: Int }`, `Hashable, Comparable, Sendable` | no |
| `VialProtocol.parseUnlockStatus/parseUnlockPoll/decodeMatrix` | new | `static func parseUnlockStatus(_ [UInt8]) throws -> UnlockStatus`; `parseUnlockPoll(_:) throws -> UnlockPoll`; `decodeMatrix(_:rows:cols:) throws -> Set<MatrixPosition>` | no |
| `VialClient.unlockStatus/startUnlock/pollUnlock/lock/matrixState` | new | `async throws` methods; `matrixState(rows:cols:) -> Set<MatrixPosition>` | no |
| `VialClient` live methods | new | `unlockStatus() async throws -> UnlockStatus`; `startUnlock() async throws`; `pollUnlock() async throws -> UnlockPoll`; `lock() async throws`; `matrixState(rows:cols:) async throws -> Set<MatrixPosition>` | no |
| `VialReplyMatch.isReply` | modified | `02 xx` requests accept only replies starting with the same two bytes | no |
| `UnlockFlow`, `PollLoop` | new | internal helpers of `LiveKeys`; both stop through a flag and let the request in flight finish | no |
| `LiveCoordinator` | new | `actor`; owns `LiveKeys?`, `mayBeUnlocked`, suspension reasons; `connected(client:rows:cols:transport:)`, `beginUnlock()`, `cancelUnlock()`, `setSuspended(_:_:)`, `lockForYield() async`, `lockNow() async`, `disconnected()`; `events: AsyncStream<LiveEvent>` | no |
| `UnlockPromptState` | new | `ObservableObject { @Published keys: [MatrixPosition]; @Published remaining: Int? }`, separate from `GhostModel` | no |
| `UnlockPrompt.text` / `GhostVisibility.liveMenuTitle` | new | `static func text(keys: [MatrixPosition], layout: VialLayout?) -> String`; `static func liveMenuTitle(mode: LiveMode, connection: ConnectionState) -> (title: String, enabled: Bool)` | no |
| `ShortcutActions.perform` | new | action dispatch moved out of `AppDelegate` so `unlockLive` is testable | no |
| `KeyView` / `KeyBoardView` | modified | add `pressStates` parameter; `KeyView.==` hand-written, comparing state objects by identity | no |
| `LiveKeys` timing injection | new | `statusInterval` and the poll clock are init parameters (`any Clock<Duration>`, default `ContinuousClock`) | no |
| `LiveEvent` | new | `enum { unlocking(keys: [MatrixPosition], remaining: Int?), live, cached, keys(pressed: Set<MatrixPosition>) }`, `Equatable, Sendable` | no |
| `LiveKeys` | new | `actor LiveKeys { init(client: VialClient, rows: Int, cols: Int, transport: ConnectionKind, statusInterval: Duration, emit: @escaping @Sendable (LiveEvent) -> Void); func enterIfUnlocked() async; func beginUnlock() /* spawns the flow, returns at once */; func cancelUnlock() async; func suspend() async; func resume() async; func lock() async; func stop() async }` | no |
| `LivePacing.minInterval(_:)`, `PressedDiff.changes(old:new:)` | new | `static func minInterval(_ ConnectionKind) -> Duration` (USB 1/60 s, BLE zero); `changes` returns `(pressed: Set, released: Set)` | no |
| `SessionUpdate` | modified | adds `.live(LiveEvent)` | no |
| `KeyboardSession` | modified | adds `beginUnlock()`, `cancelUnlock()`, `setSuspended(_ reason: SuspendReason, _ on: Bool)`, `stopAndLock(timeout: Duration)`; `SuspendReason { hidden, sleeping, screenLocked }` | no |
| `KeyPressState` | new | `final class ObservableObject { @Published var pressed: Bool }`, one per matrix position held by `GhostModel.pressStates: [MatrixPosition: KeyPressState]` | no |
| `GhostModel.liveMode` | new | `enum LiveMode { cached, unlocking(keys:[MatrixPosition], remaining:Int?), live }` published | no |
| `HotkeyAction.unlockLive` | new | appended last; `defaultShortcut == nil` | no |

---

## Task 1: Protocol commands, parsing, matrix decode — implements 1

**Covers:** 1.1, 1.2, 1.3, 1.4
**Difficulty:** Normal
**Blocked by:** none

**Files:** modify `Sources/CornixGhost/VialProtocol.swift`, `Sources/CornixGhost/VialClient.swift`, `Sources/CornixGhost/VialDevice.swift`, `Tests/CornixGhostTests/VialProtocolTests.swift`, `Tests/CornixGhostTests/VialClientTests.swift`, `Tests/CornixGhostTests/FakeVialDevice.swift`; create `Sources/CornixGhost/MatrixPosition.swift`.

- [ ] **Step 1:** Write failing tests in `VialProtocolTests`: command bytes for `FE 05/06/07/08` and `02 03` (padded to 32); `parseUnlockStatus` for `00 00 01 01 01 02 FF…` → keys (1,1),(1,2), locked; skip pairs with `0xFF` in either byte; flags true only for byte `== 1`; reply < 2 bytes throws; `parseUnlockPoll([00,01,06…])` → locked, inProgress, remaining 6; `decodeMatrix` of `02 03 00 06 …` for 8×7 → {(1,1),(1,2)}; all zeros → empty; truncated reply throws.
- [ ] **Step 2:** Run `swift test --filter VialProtocolTests`; expect compile failure/FAIL.
- [ ] **Step 3:** Implement the encoders and parsers (row byte index `2 + row * ((cols+7)/8)`; within a row the byte for cols 0–7 is the last; bit `col % 8`; follows spike lines 136–148). Add `MatrixPosition`.
- [ ] **Step 4a:** `VialReplyMatch.isReply`: for requests starting `02` require the reply to start with the same two bytes (test in `ExchangeGateTests`); add a `FE 07` short-reply test.
- [ ] **Step 4:** Add `VialClient.unlockStatus()/startUnlock()/pollUnlock()/lock()/matrixState(rows:cols:)`; change its doc comment (read commands, unlock, lock and matrix reads; never keymap writes).
- [ ] **Step 5:** Extend `FakeVialDevice` with a scripted unlock/matrix mode (`FE 05` reply, queued `FE 07` replies, queued `02 03` replies, `FE 06`/`FE 08` ack) and an option to set per-reply delay. Add `VialClientTests` for each method and the "command set" scenarios (full layout read only sends read commands; live run only sends `FE 05–08`, `02 03`).
- [ ] **Step 6:** `swift test` green, `swift build` zero warnings; commit `feat: Vial unlock and matrix commands`.

---

## Task 2: LiveKeys unit — implements 2

**Covers:** 2.1, 2.2, 2.3, 2.4
**Difficulty:** Hard
**Blocked by:** Task 1

**Files:** create `Sources/CornixGhost/LiveKeys.swift`, `Sources/CornixGhost/UnlockFlow.swift`, `Sources/CornixGhost/PollLoop.swift`, `Sources/CornixGhost/LivePacing.swift`, `Tests/CornixGhostTests/LiveKeysTests.swift`, `Tests/CornixGhostTests/LivePacingTests.swift`.

- [ ] **Step 1:** Failing tests for `PressedDiff.changes` and `LivePacing.minInterval` (USB 1/60 s, BLE 0).
- [ ] **Step 2:** Implement them; tests pass.
- [ ] **Step 3:** Failing `LiveKeysTests` against the scripted `FakeVialDevice`: unlock succeeds (emits `.unlocking` then `.live`); countdown bounce 2,1,2 each emitted; cancel emits `.cached`, sends no `FE 08`; `FE 06` failure → `.cached`; `inProgress == false` while locked → `.cached`; second `beginUnlock` while unlocking sends no second `FE 06`.
- [ ] **Step 4:** Implement the unlock flow in `LiveKeys` (status → start → poll back-to-back with a ~100 ms minimum interval, cancellable `Task`).
- [ ] **Step 5:** Failing tests for the poll loop: diffs only (3 equal polls → one `.keys`); USB cap (≤ 60 starts/s with an instant fake, checked with a recorded start-time list and a tolerance); BLE reply-paced (no sleep); `FE 05` status read about every `statusInterval` (test with 50 ms) → locked ⇒ `.cached`; poll timeout ⇒ `.cached` and an empty `.keys` first; resume baseline publishes still-held keys.
- [ ] **Step 6:** Implement `PollLoop`/`UnlockFlow` and the `LiveKeys` facade: sleep only between requests, never on the main actor; stop through a flag so the request in flight finishes (cancel only the sleep, never an in-flight exchange, to avoid the gate's 250 ms quarantine); `beginUnlock()` returns at once; `suspend()`/`resume()` (resume re-reads `FE 05`; unlocked → loop, else `.cached`); `lock()` (stop flag, await loop end, send `FE 08` bounded by a timeout); `stop()`. Events go through an `AsyncStream` with one consumer; emit an empty `.keys` whenever live stops. Extra tests: cancel works while the flow polls; `FE 08` follows a pending poll without quarantine delay; USB cap measured as minimum gap between start times with an injected clock.
- [ ] **Step 7:** `swift test` green; commit `feat: LiveKeys unlock flow and poll loop`.

---

## Task 3: Session integration — implements 3

**Covers:** 3.1, 3.2, 3.3, 3.4
**Difficulty:** Hard
**Blocked by:** Task 2

**Files:** modify `Sources/CornixGhost/KeyboardSession.swift` (move `SessionCore` and `SessionEvent` into new `Sources/CornixGhost/SessionCore.swift`); create `Sources/CornixGhost/LiveCoordinator.swift`, `Tests/CornixGhostTests/LiveCoordinatorTests.swift`; modify `Tests/CornixGhostTests/KeyboardSessionTests.swift`, `Tests/CornixGhostTests/FakeDeviceSource.swift` (record device closes relative to sent reports so tests assert `FE 08` → hook → close).

- [ ] **Step 1:** Failing tests (use `FakeVialDevice` unlock script, `FakeEntropyWatcher`): locked at connect → cached, no `FE 06`, no prompt events; unlocked at connect → `.live`; status failure → cached; `beginUnlock` only when connected, locked, not paused; Entropy launch while live → order `FE 08`, hook, close (record sent reports and hook time); manual pause the same; unplug and device switch → no `FE 08`; suspension (hidden, sleeping, screenLocked) stops requests and sends no `FE 08`; wake unlocked → resumes without `FE 06`; wake locked → cached; `stopAndLock` while live (and while suspended) sends `FE 08`, in cached mode sends none; layout reads still send only read commands.
- [ ] **Step 2:** Run; confirm failures.
- [ ] **Step 3:** Move `SessionCore`/`SessionEvent` to `SessionCore.swift` (no behaviour change, tests green). Add `.live(LiveEvent)` to `SessionUpdate`; session events `beginUnlock`, `cancelUnlock`, `suspend(reason,on)`. `LiveCoordinator` creates `LiveKeys` in `identified()` from the cached layout's rows/cols, recreates it in `finished()` when they differ (no cache → after the first read), then calls `enterIfUnlocked()`. Tests: first run without cache, dimension change.
- [ ] **Step 4:** In `yield()`: if `mayBeUnlocked` (live, suspended, or after a failed poll) `await coordinator.lockForYield()` before `beforeYield`; a failed lock is logged and the hook and close still run; unplug/device switch only `disconnected()` (no lock). After a poll failure the coordinator re-reads `FE 05` a few times (test: read keeps failing → lock stays pending, quit still sends `FE 08`).
- [ ] **Step 5:** Suspension reasons set; `suspend()` when the set becomes non-empty, `resume()` when it empties.
- [ ] **Step 6:** `KeyboardSession.stopAndLock(timeout:)`: calls `core.lockNow()` directly (not through the event stream), blocks on a semaphore bounded by `timeout`; `lockNow` sends `FE 08`, signals, and delivers nothing to the main actor before that. Then finish the stream; keep `stop()` for tests. Test: a main-thread caller finishes under the timeout with `FE 08` sent, also while `beginUnlock` is running.
- [ ] **Step 7:** `swift test` green, zero warnings; commit `feat: session owns live mode, locks on yield and quit`.

---

## Task 4: Model, rendering and app shell — implements 4

**Covers:** 4.1, 4.2, 4.3, 4.4, 4.5
**Difficulty:** Hard
**Blocked by:** Task 3

**Files:** modify `Sources/CornixGhost/GhostModel.swift`, `KeyView.swift`, `GhostView.swift`, `GhostVisibility.swift`, `Hotkey.swift`, `AppDelegate.swift`, `Settings.swift` (only if shortcut defaults need it), `Tests/CornixGhostTests/GhostModelTests.swift`, `ShortcutTests.swift`, `SettingsTests.swift`; create `Sources/CornixGhost/KeyPressState.swift`, `Sources/CornixGhost/UnlockPrompt.swift`, `Sources/CornixGhost/ShortcutActions.swift`, `Sources/CornixGhost/SuspensionObserver.swift`, `Tests/CornixGhostTests/UnlockPromptTests.swift`, `Tests/CornixGhostTests/LiveMenuTests.swift`.

- [ ] **Step 1:** Failing tests: `GhostModel.apply(LiveEvent)` sets `liveMode`, updates only changed `KeyPressState`s (others get no change — count `objectWillChange` per state), clears on `.cached` and on layout replacement; `GhostVisibility.liveMenuTitle(mode:connection:)` → "Live keys: off — Unlock…" enabled / "Live keys: on" disabled / disabled "Live keys: off" when paused or not connected; `UnlockPrompt.text(keys:layout:)` → "Hold A + S", fallback "row,col"; `HotkeyAction.unlockLive.defaultShortcut == nil` and it appears in `allCases` last.
- [ ] **Step 2:** Implement `KeyPressState`, `GhostModel` live fields, `GhostVisibility` menu title helper, `HotkeyAction.unlockLive` (append last).
- [ ] **Step 3:** `KeyView`: add a small `PressHighlight` subview observing its `KeyPressState` (`@ObservedObject`) drawing a brighter fill/border, no animation; hand-write `KeyView.==` (existing fields plus the state object by identity; the synthesized one would not compile); `KeyBoardView` takes the state list.
- [ ] **Step 4:** `UnlockPromptController` (`NSPanel`: label, countdown, Cancel) bound to a separate `UnlockPromptState`, not `GhostModel`, so the countdown never re-evaluates the ghost; shown while unlocking, closed otherwise; no timers.
- [ ] **Step 5:** `AppDelegate`: menu item; move action dispatch into `ShortcutActions.perform` (testable `unlockLive` → `beginUnlock`); cancel → `cancelUnlock()`; deliver `.live` updates to the model; `SuspensionObserver` (own file) watches `GhostVisibility.effective(...)` (hidden = Show Ghost off or hidden by Hide When Unplugged; a peek does not resume polling), `NSWorkspace` `willSleep/didWake` and `com.apple.screenIsLocked/Unlocked` distributed notifications → `session.setSuspended`; `applicationWillTerminate` → `session.stopAndLock(timeout: .milliseconds(300))`. The "No device UI" scenario is tested through a pure `menuItemTitles(...)` helper in `LiveMenuTests`.
- [ ] **Step 6:** `swift build` zero warnings, `swift test` green; commit `feat: live key highlight, Unlock… menu item, prompt and hotkey`.

---

## Task 5: Verification and docs — implements 5

**Covers:** 5.1, 5.2, 5.3
**Difficulty:** Normal
**Blocked by:** Task 4

**Files:** modify `README.md`, `docs/design.md` only if it contradicts the shipped behavior.

- [ ] **Step 1:** `swift build` and `swift test`; fix any warning.
- [ ] **Step 2:** Update the README line that says there is no keyboard communication yet.
- [ ] **Step 3:** `./scripts/build-app.sh`; by hand on the Cornix: USB and BLE → Unlock… + hold A+S → live; Q/W/E/Space light the right keys; quit → `FE 05` locked (spike probe); sleep/wake stays live; `footprint <pid>` under 30 MiB, main-thread CPU ~0 %, polling thread CPU noted. Record results for `/opsx-verify` (hardware steps are manual; report limits if the keyboard is unavailable).
- [ ] **Step 4:** Commit `docs: live keys`.

---

## Scenario → test

- Locked at connect, Already unlocked at connect, Status read fails → `KeyboardSessionTests` (Task 3 step 1)
- Matrix reply matching → `ExchangeGateTests` (Task 1 step 4a)
- Lock failure does not block the yield, Bounded quit → `KeyboardSessionTests` (Task 3 steps 4 and 6)
- Poll timeout leaves lock pending, Quit after a failed poll → `KeyboardSessionTests` / `LiveCoordinatorTests`
- Unlock keys with empty slots, Poll while unlocking, Short reply (FE 05 and FE 07), Cornix matrix, All zeros, Truncated reply → `VialProtocolTests` (Task 1)
- Unlock succeeds, Countdown bounces, Cancel, Unlock start fails, Second Unlock while unlocking → `LiveKeysTests`
- Unlock unavailable → `KeyboardSessionTests`
- Legends, Missing legend → `UnlockPromptTests`
- Diff only, USB cap, Bluetooth pacing, Lock noticed while idle, Poll timeout, Resume baseline → `LiveKeysTests` / `LivePacingTests`
- Highlights cleared on pause → `KeyboardSessionTests` + `GhostModelTests`
- One key redraws, Release → `GhostModelTests` (per-position `objectWillChange` counts)
- Keyboard locks itself → `LiveKeysTests`
- Quit while live, Quit after silent live entry, Quit while suspended, Cached mode quit, Device switch while live, Sleep does not lock → `KeyboardSessionTests`
- Entropy launches while live, Lock precedes the hook → `KeyboardSessionTests`
- Hidden, Wake still unlocked, Wake locked → `KeyboardSessionTests`
- Locked menu, Live menu, Paused menu → `LiveMenuTests`
- Unlock hotkey → `LiveMenuTests` (action invokes `beginUnlock` on a fake); Unlock hotkey default → `ShortcutTests`
- Live with no keys moving (keyboard-session) → `KeyboardSessionTests` (no `.live(.keys)` update across equal polls)
- Idle, Hook before close, No device open, Unplug, Shutdown, Responsive during refresh → existing `KeyboardSessionTests` (unchanged)
- Command set, Live commands, Unlock status start and poll, Lock command, Matrix command → `VialProtocolTests` / `VialClientTests`
- No device UI → `LiveMenuTests`; No timers or animation when idle → source grep in Task 5 step 1; Idle footprint, Live idle footprint → manual (Task 5 step 3)
- Source grep, No network or HID → existing checks, re-run in Task 5 step 1
