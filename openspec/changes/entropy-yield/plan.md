# Entropy yield Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Add a manual Pause / Resume, a paused badge and a `beforeYield` hook on top of the existing Entropy gate.

**Architecture:** `SessionCore` gets a `manualPause` flag next to `entropyRunning`; `evaluate()` yields (hook, then close) when either is set and reports the state for the reason (Entropy wins). `GhostVisibility` holds the pure text and rules, `GhostView` draws the badge, `AppDelegate` owns the menu item.

**Tech Stack:** Swift 5, SwiftPM, AppKit + SwiftUI, Swift Testing.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `ConnectionState.pausedManually` | new | enum case added to `ConnectionState` (`notConnected, usb, bluetooth, pausedForEntropy, pausedManually`) | no |
| `KeyboardSession.setPaused(_:)` | new | `func setPaused(_ paused: Bool)`, any thread, sends `SessionEvent.pause(paused)` | no |
| `SessionEvent.pause` | new | `case pause(Bool)` (private) | no |
| `KeyboardSession.init` | modified | adds last parameter `beforeYield: @escaping @Sendable (VialDevice) async -> Void = { _ in }` (before the trailing `deliver` closure) | no |
| `SessionCore.init` | modified | same `beforeYield` parameter, passed through from `KeyboardSession` | no |
| `SessionCore.yield()` | new | `private func yield() async`: awaits the hook with the open device (if any), then `closeConnection()` | no |
| `GhostVisibility.pausedBadgeText(_:)` | new | `static func pausedBadgeText(_ connection: ConnectionState) -> String?`: "Paused — Entropy is open" / "Paused" / nil | no |
| `GhostVisibility.statusText` | modified | `.pausedManually` → "Paused" | no |

---

## Task 1: Session pause and yield hook — implements 1

**Covers:** 1.1, 1.2, 1.3
**Difficulty:** Normal
**Blocked by:** none

Files: modify `Sources/CornixGhost/KeyboardSession.swift`; modify `Tests/CornixGhostTests/KeyboardSessionTests.swift`; modify `Tests/CornixGhostTests/FakeDeviceSource.swift` only if a close-order probe is needed.

- [ ] **Step 1 (test first):** In `KeyboardSessionTests` add failing tests: `manualPauseWhileConnected` (plug, settle, `setPaused(true)`, settle → `source.closeCount == 1`, last state `.pausedManually`, `sentCount` unchanged after), `manualPauseBeforeAttach` (setPaused(true), plug → `openCount == 0`, state `.pausedManually`), `resumeReconnects` (resume → `.usb`, `openCount == 1`, layout refreshed), `entropyWinsOverManual`, `resumeWhileEntropyRuns` (state stays `.pausedForEntropy`, `openCount == 0`), `entropyQuitWhileManualPaused` (state `.pausedManually`, `openCount == 0`), `reloadIgnoredWhenManuallyPaused` and `startsUnpaused` (a fresh session after a paused one starts unpaused: `openCount == 1` after plug).
- [ ] **Step 2:** Add `case pausedManually` to `ConnectionState`; add `SessionEvent.pause(Bool)`; `KeyboardSession.setPaused(_:)` → `send(.pause(paused))`; in `SessionCore` add `private var manualPause = false`, handle `.pause` (guard changed, set, `await evaluate()`), make `reload()` guard `!entropyRunning && !manualPause`.
- [ ] **Step 3:** In `evaluate()` replace the `entropyRunning` branch with `if entropyRunning || manualPause { await yield(); await setState(entropyRunning ? .pausedForEntropy : .pausedManually); return }`. Run the new tests; the Step 1 tests pass.
- [ ] **Step 4 (test first):** Add tests `hookCalledBeforeClose` (hook records `source.closeCount` at call time → 0, then device closed → 1, hook called once with the opened device), `hookNotCalledWhenNoDevice` (pause with nothing open), `hookNotCalledOnUnplug`, `hookNotCalledOnDeviceSwitch` (two boards, the chosen one changes), `hookNotCalledOnShutdown` (`session.stop()`). `makeSession` gets an optional `beforeYield` argument.
- [ ] **Step 5:** Add the `beforeYield` init parameter on `KeyboardSession` and `SessionCore`; add `private func yield() async { if let device = connection?.device { await beforeYield(device) }; await closeConnection() }`. Run `swift test --filter KeyboardSessionTests`.
- [ ] **Step 6:** Commit `feat: pause the session manually and add a yield hook`.

---

## Task 2: Visibility rules and UI — implements 2

**Covers:** 2.1, 2.2, 2.3
**Difficulty:** Easy
**Blocked by:** Task 1

Files: modify `Sources/CornixGhost/GhostVisibility.swift`, `Sources/CornixGhost/GhostView.swift`, `Sources/CornixGhost/AppDelegate.swift`; modify `Tests/CornixGhostTests/GhostModelTests.swift`.

- [ ] **Step 1 (test first):** In `GhostModelTests` add: status text for `.pausedManually` is "Paused"; `pausedBadgeText` returns "Paused — Entropy is open", "Paused" and nil for `.usb`, `.bluetooth`, `.notConnected`; `effectiveVisibilityManualPauseStaysVisible`; `reloadDisabledWhenManuallyPaused`; add `.pausedManually` to the `effectiveVisibilityManualHide` state list.
- [ ] **Step 2:** `GhostVisibility`: `statusText` case, `pausedBadgeText(_:)`. `reloadEnabled` and `showsPlaceholder` need no change. Run the tests.
- [ ] **Step 3:** `GhostView.panelContent`: below `LayerBadge` (in both branches) draw `Text(badge)` when `GhostVisibility.pausedBadgeText(model.connection)` is non-nil: small rounded font, `.white.opacity(0.8)`, `minimumScaleFactor(0.5)`, `lineLimit(2)`; in the keys branch wrap `LayerBadge` and the text in a `VStack` inside the existing centre-gap frame (same offset), and check by hand that the "Paused — Entropy is open" text stays readable; no animation modifiers.
- [ ] **Step 4:** `AppDelegate`: `private var isManuallyPaused = false`; in `menuNeedsUpdate` after Reload Layout add `item(isManuallyPaused ? "Resume" : "Pause", #selector(togglePause))`, enabled always; `@objc private func togglePause() { isManuallyPaused.toggle(); session?.setPaused(isManuallyPaused) }`.
- [ ] **Step 5:** `swift build` with zero warnings, `swift test`. Commit `feat: add Pause / Resume and a paused badge`.

---

## Task 3: Docs — implements 3

**Covers:** 3.1
**Difficulty:** Easy
**Blocked by:** Task 2

Files: modify `docs/design.md` and `README.md` only where they conflict.

- [ ] **Step 1:** Grep both files for the Entropy gate and menu item lists; align wording with the Pause / Resume item and the paused badge (design already states both). Skip when nothing conflicts.
- [ ] **Step 2:** Run `swift build` and `swift test`; by hand check (issue acceptance): start Entropy while the app runs → paused and Entropy edits work; quit → edited keymap shows within seconds. Commit `docs: describe Pause / Resume` if files changed.

---

## Scenario → test

keyboard-session:
- Pause while connected → `manualPauseWhileConnected`
- Pause before the keyboard is attached → `manualPauseBeforeAttach`
- Resume reconnects → `resumeReconnects`
- Entropy wins → `entropyWinsOverManual`
- Resume while Entropy runs → `resumeWhileEntropyRuns`
- Entropy quits while manually paused → `entropyQuitWhileManualPaused`
- Not remembered → `startsUnpaused` (new session after a paused one: `setPaused` never persisted; first state is `.notConnected`/`.usb`)
- Disabled when paused manually → `reloadDisabledWhenManuallyPaused`
- Shutdown → `hookNotCalledOnShutdown`
- Hook before close → `hookCalledBeforeClose`
- No device open → `hookNotCalledWhenNoDevice`
- Unplug → `hookNotCalledOnUnplug`; device switch → `hookNotCalledOnDeviceSwitch`
- Manual pause status → `statusTextManualPause` (GhostModelTests)
- Status follows plug events, Layout date → existing `statusFollowsPlug` and layout-date tests
- Manual pause stays visible → `effectiveVisibilityManualPauseStaysVisible`
- Hidden when unplugged, Paused stays visible, Manually hidden stays hidden, Toggle off → existing visibility tests
- Entropy quits (manual pause not set) and the other Entropy gate scenarios → existing `entropyAtLaunch`, `entropyLaunchWhileConnected`, `entropyQuitRefreshes`

overlay-app-shell:
- Badge while paused for Entropy / manually, No badge otherwise → `pausedBadgeText` tests (GhostModelTests)
- Pause item always enabled → by hand: title is Pause / Resume and the item is enabled with no keyboard
- No device UI → by hand: open the menu, keyboard items are status, date, Reload Layout, Pause / Resume, Hide When Unplugged
