## 1. Session pause and yield hook

Blocked by: none

- [x] 1.1 Add `ConnectionState.pausedManually`, `SessionEvent.pause`, `KeyboardSession.setPaused(_:)` and the paused-state selection in `SessionCore.evaluate()` (Entropy wins); reload ignored while paused
- [x] 1.2 Add the `beforeYield` hook to `KeyboardSession.init` and call it in the paused branch of `evaluate()` before the device closes
- [x] 1.3 Session tests with the fake workspace and fake device: launch, quit, already running, manual pause and resume, Entropy wins, hook calls

## 2. Visibility rules and UI

Blocked by: 1

- [x] 2.1 `GhostVisibility`: status text "Paused", `pausedBadgeText(_:)`, reload and placeholder rules for `pausedManually`; tests
- [x] 2.2 `GhostView`: paused badge under the layer name
- [x] 2.3 `AppDelegate`: Pause / Resume menu item (always enabled) and `isManuallyPaused` toggling `session.setPaused`

## 3. Docs

Blocked by: 2

- [x] 3.1 Update `docs/design.md` and README mentions of the Entropy gate only where they contradict the new menu item or badge; run `swift build` and `swift test`
