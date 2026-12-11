# Layer Tracking Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** In live mode the ghost shows the layer inferred from pressed layer keys, following QMK press-time resolution, with Reset Layer as the escape hatch.

**Architecture:** A pure `LayerTracker` value type (no clock, no I/O) is fed matrix diffs and an instant by `GhostModel` on the main actor. `LayerAction` decodes layer keycodes. One `Task.sleep` exists only while an `LT` key awaits its 200 ms threshold.

**Tech Stack:** Swift 5 mode, SwiftPM, Swift Testing, SwiftUI/AppKit; no new dependencies.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `LayerAction` | new | `enum LayerAction: Equatable { case momentary(Int), toggle(Int), to(Int), defaultLayer(Int), oneShot(Int), layerTap(Int), tapToggle(Int); static func decode(_ code: UInt16) -> LayerAction? }`; `static func isModifier(_ code: UInt16) -> Bool` (plain `0xE0…0xE7` and `OSM`; wrapped codes such as `LGUI(C)` are false); `decode` returns nil for `OSM` and non-layer keys | no |
| `LayerStack` | new | `struct LayerStack { func resolve(_:in:) -> UInt16?; var onLayers: [Int]; var defaultLayer: Int; var momentary: [MatrixPosition: Int]; var toggled: Set<Int>; var oneShot: Int?; var activeLayer: Int { get }; var layerCount: Int }` (layers `>= layerCount` ignored) | no |
| `LayerTapTiming` | new | `struct LayerTapTiming { static let threshold = Duration.milliseconds(200); static let toggleTaps = 5; mutating func pressLT, settle, pressTT, releaseTT(…) -> Bool; var pending: [MatrixPosition]; var deadline: ContinuousClock.Instant? { get }; func due(at:) -> [MatrixPosition] }` | no |
| `LayerTracker` | new | `struct LayerTracker { init(); var activeLayer: Int { get }; var deadline: ContinuousClock.Instant? { get }; func pressLayer(of: MatrixPosition) -> Int?; mutating func apply(pressed: Set<MatrixPosition>, at: ContinuousClock.Instant, keymap: [[[UInt16]]]); mutating func expire(at: ContinuousClock.Instant); mutating func resetLayers() /* keeps baseline */; mutating func resetAll() /* clears baseline too */ }` | no |
| `LayerHoldTimer` | new | `@MainActor final class LayerHoldTimer { init(now: @escaping () -> ContinuousClock.Instant, sleep: @escaping (Duration) async throws -> Void, fire: @escaping (ContinuousClock.Instant) -> Void); func schedule(deadline: ContinuousClock.Instant?); var isPending: Bool { get } }` — on wake calls `fire(deadline)` | no |
| `KeycodeLegends.Range` | modified | `private` → `internal`, no value change | no |
| `KeyboardMenu`-adjacent constant `MenuTitles.resetLayer` | new | `static let resetLayer = "Reset Layer"` used by `AppDelegate` | no |
| `GhostModel.init` | modified | `init(settings:now:sleep:)` with defaults (`.now`, `Task.sleep`); `GhostModel` is now `@MainActor` (reason: owns `LayerHoldTimer`; `ShortcutActions`, `AppDelegate`, `OverlayController`, `SuspensionObserver` annotated too) | no |
| `LayerLegends` | new | `enum LayerLegends { static func resolve(layout:keys:layer:tracker:) -> [ResolvedKey] }` — held keys at their press layer | no |
| `GhostModel.step(by:)` | modified | no-op while `liveMode == .live` | no |
| `GhostModel.resetLayer()` | modified | `tracker.resetLayers()`, layer 0, both modes; `.cached`, pause and layout change use `resetAll()` | no |
| `HotkeyAction.baseLayer` title/detail | modified | title "Reset layer", ID unchanged | no |

---

## Task 1: Layer action decoding — implements 1

**Covers:** 1.1, 1.2
**Difficulty:** Easy
**Blocked by:** none

Files: create `Sources/CornixGhost/LayerAction.swift`, `Tests/CornixGhostTests/LayerActionTests.swift`; modify `Sources/CornixGhost/KeycodeLegends.swift`.

- [ ] **Step 0:** Make `KeycodeLegends.Range` internal.
- [ ] **Step 1:** Write failing tests: `0x5221` → `.momentary(1)`, TO/DF/TG/OSL/TT bases from `KeycodeLegends.Range.layerKeys` layout (TO 0x5200, MO 0x5220, DF 0x5240, TG 0x5260, OSL 0x5280, OSM 0x52A0, TT 0x52C0), `0x4204` → `.layerTap(2)`, plain keys → nil, `isModifier` true only for plain `0x00E0…0x00E7` and `OSM`, false for wrapped codes such as `LGUI(C)`.
- [ ] **Step 2:** Implement `LayerAction.decode` and `isModifier`; run `swift test --filter LayerActionTests`.
- [ ] **Step 3:** Fixture test: decode `(3,4)` layer 0 of `Fixtures.keymap()` → `.momentary(1)`, `(3,3)` → `.momentary(3)`; assert layer 1 `(0,1)` is `0x21F` and `(3,0)` is `0x0001` on layer 1, `0xE0` on layer 0 (fixed positions for later tests).
- [ ] **Step 4:** Commit `feat: decode layer actions`.

---

## Task 2: LayerTracker state machine — implements 2

**Covers:** 2.1, 2.2, 2.3, 2.4, 2.5
**Difficulty:** Very Hard
**Blocked by:** Task 1

Files: create `Sources/CornixGhost/LayerStack.swift`, `Sources/CornixGhost/LayerTapTiming.swift`, `Sources/CornixGhost/LayerTracker.swift`, `Tests/CornixGhostTests/LayerStackTests.swift`, `Tests/CornixGhostTests/LayerTrackerTests.swift`.

Units keep one responsibility each (see design.md): stack state, LT/TT timing, tracker composition.

- [ ] **Step 1:** Failing `LayerStackTests`: default 0, highest wins, default above momentary, layers outside layout ignored; implement `LayerStack`.
- [ ] **Step 1b:** Failing tests (core): starts at 0; `MO` hold/release; highest layer; `DF` default wins over lower momentary; press-time resolution with `KC_TRNS` fall-through; release-undo after layer changed; release-before-press order in one diff.
- [ ] **Step 2:** Implement state: `defaultLayer`, `momentary: [MatrixPosition: Int]`, `toggled: Set<Int>`, `oneShot: Int?`, `pressed: [MatrixPosition: Pressed]` (action + press layer); `apply` diffs against the previous set, releases first then presses in `MatrixPosition` order; resolve via the active stack from the top (`activeLayers`), `KC_TRNS` falls through. Run tests.
- [ ] **Step 3:** Failing tests then implementation for `TG` (press toggles, release ignored), `TO` (clears toggled and one-shot, leaves held `MO`), `OSL` (tap keeps layer until next non-modifier release; modifier and `OSM` do not consume; layer key consumes; held OSL acts as `MO`).
- [ ] **Step 4:** Failing tests then `LayerTapTiming` and tracker wiring for `LT`: tap <200 ms no change, hold via `expire(at:)` at +200 ms, interrupt by another press, release after hold turns off; `deadline` is the pending `LT` threshold or nil. `TT`: momentary, 5 taps (each press within 200 ms of previous release, press released within 200 ms) toggles on, single tap while toggled changes nothing, no deadline.
- [ ] **Step 5:** Fixture tests with the real keymap: hold `(3,4)` → 1; `(0,1)` press-time layer 1; release `MO(1)` first keeps the key's press layer 1 until its release; `KC_TRNS` fall-through on layer 1.
- [ ] **Step 6:** `swift build` zero warnings, `swift test`; commit `feat: LayerTracker`.

---

## Task 3: Live wiring in GhostModel — implements 3

**Covers:** 3.1, 3.2, 3.3, 3.4
**Difficulty:** Hard
**Blocked by:** Task 2

Files: create `Sources/CornixGhost/LayerHoldTimer.swift`, `Tests/CornixGhostTests/LayerHoldTimerTests.swift`; modify `Sources/CornixGhost/GhostModel.swift`, `Tests/CornixGhostTests/GhostModelLiveTests.swift`.

Live tests build a multi-layer layout from `Fixtures.keymap()` (the existing one-layer `layout()` helper cannot show layer 1).

- [ ] **Step 1:** Failing tests: live `.keys` with `MO(1)` position sets `layerIndex` 1 and release returns 0; `.cached` and `.live`→stop reset tracker and layer 0; next/previous no-op while live, work when cached; `resetLayer()` clears tracker in both modes.
- [ ] **Step 2:** Implement: `tracker` property, `apply(.keys)` feeds it only when `liveMode == .live`, `layerIndex` follows `activeLayer`; reset in `.cached`, `layout` change and `resetLayer()`; gate `step(by:)`.
- [ ] **Step 3:** Failing test then implementation for held-key legends: a key pressed on layer 1 keeps its layer-1 `ResolvedKey` while held; `resolvedKeys` is recomputed on every press/release that changes a held record, not only on `layerIndex` change; only changed keys' entries differ.
- [ ] **Step 4:** Failing `LayerHoldTimerTests` (injected `sleep` and `now`: wake calls `fire(deadline)`, cancel on `schedule(nil)`, one task at most) then implement `LayerHoldTimer`; wire `fire` to `tracker.expire(at:)` and re-resolve. GhostModel test: no pending task without `LT`; pending after `LT` press; layer applies after fire; release cancels.
- [ ] **Step 5:** `swift test`; commit `feat: live layer tracking in GhostModel`.

---

## Task 4: Reset Layer UI and docs — implements 4

**Covers:** 4.1, 4.2, 4.3
**Difficulty:** Easy
**Blocked by:** Task 3

Files: modify `Sources/CornixGhost/AppDelegate.swift`, `Sources/CornixGhost/Hotkey.swift`, `README.md`; modify `Tests/CornixGhostTests/ShortcutTests.swift`; create `Sources/CornixGhost/MenuTitles.swift`.

- [ ] **Step 1:** Failing test: `HotkeyAction.baseLayer.title == "Reset layer"`, ID unchanged.
- [ ] **Step 2:** Rename title/detail in `Hotkey.swift`; add `MenuTitles.resetLayer` and use it in `AppDelegate.swift`; test the constant.
- [ ] **Step 3:** README: replace "Following layers … comes later" with the feature; list blind spots (macros, combos, tri-layer, taps shorter than one poll) and name Reset Layer.
- [ ] **Step 4:** `swift build`, `swift test`; commit `feat: Reset Layer and docs`.

---

## Task 5: Whole-app performance check — implements 5

**Covers:** 5.1, 5.2
**Difficulty:** Normal
**Blocked by:** Task 4

Files: none (results go to `verify.md` at verify time).

- [ ] **Step 1:** `./scripts/build-app.sh`; run the app; with `footprint <pid>` and `top -pid` record idle footprint and CPU in cached and live modes over USB and BLE (user's hardware; no Entropy running).
- [ ] **Step 2:** By hand: four thumb `MO` keys switch the shown layer instantly over USB and without noticeable delay over BLE.
- [ ] **Step 3:** Record the figures and findings for `/opsx-verify`; no commit unless a fix is needed.

---

## Scenario → test

- Starts at base → `LayerTrackerTests.startsAtBase`
- DF changes the default → `LayerTrackerTests.dfChangesDefault`
- Highest layer wins → `LayerTrackerTests.highestLayerWins`
- Default layer above a momentary layer → `LayerTrackerTests.defaultAboveMomentary`
- Release before press in one diff → `LayerTrackerTests.releasesBeforePresses`
- Transparent fall-through → `LayerTrackerTests.transparentFallsThrough`
- Release undoes the press → `LayerTrackerTests.releaseUndoesPress`
- MO hold → `LayerTrackerTests.momentaryHold`
- TG toggles → `LayerTrackerTests.toggleOnPress`
- TO clears to base plus n → `LayerTrackerTests.toClears`
- Tap then key (OSL) → `LayerTrackerTests.oneShotUntilKeyReleased`
- Modifier does not consume → `LayerTrackerTests.oneShotIgnoresModifier`
- Held OSL → `LayerTrackerTests.heldOneShotIsMomentary`
- LT tap → `LayerTrackerTests.layerTapTap`
- LT hold → `LayerTrackerTests.layerTapHold`
- LT release after hold → `LayerTrackerTests.layerTapReleaseAfterHold`
- LT interrupted → `LayerTrackerTests.layerTapInterrupted`
- TT toggles after five taps → `LayerTrackerTests.tapToggleFiveTaps`
- TT single tap while toggled → `LayerTrackerTests.tapToggleSingleTapWhenOn`
- TT held → `LayerTrackerTests.tapToggleHeld`
- Layer follows MO → `LayerTrackerTests.fixtureMomentary` and `GhostModelLiveTests.layerFollowsMO`
- Held key keeps its legend → `LayerTrackerTests.fixtureHeldKeyKeepsLayer` and `GhostModelLiveTests.heldKeyKeepsLegend`
- Transparent key in the fixture → `GhostModelLiveTests.fixtureTransparentDimmed`
- No timer at idle → `GhostModelLiveTests.noTimerWithoutLayerTap`
- Timer applies the threshold → `GhostModelLiveTests.holdTimerAppliesLayer`
- Release cancels → `GhostModelLiveTests.releaseCancelsTimer`
- Reset while live → `GhostModelLiveTests.resetWhileLive`
- Reset while a layer key is held → `GhostModelLiveTests.resetWithHeldKey`
- Resume with a layer key held → `GhostModelLiveTests.resumeWithHeldKey`
- Live stops → `GhostModelLiveTests.liveStopResetsTracker`
- Tracker reset on pause → `GhostModelLiveTests.pauseResetsTracker`
- Hotkey keeps its ID → `ShortcutTests.baseLayerIDUnchanged`
- Shortcuts window label → `ShortcutTests.baseLayerTitle`
- Reset Layer label → `ShortcutTests.baseLayerTitle` and `ShortcutTests.resetLayerMenuTitle`
- Stepping ignored while live → `GhostModelLiveTests.stepIgnoredWhileLive`
- Step/previous/base/no layout/idle (existing) → `GhostModelTests` (unchanged)
- Layer-tap hold timer (keyboard-session) → `GhostModelLiveTests.noTimerWithoutLayerTap`
- Reset keeps the diff baseline (design) → `GhostModelLiveTests.resetWithHeldKey` (held key still reported by a later poll)
- Layers outside the layout ignored → `LayerStackTests.ignoresOutOfRangeLayer`
- Existing scenarios kept by the MODIFIED blocks → existing tests unchanged: `GhostModelTests` (step all, previous wraps, base layer, no layout, idle), `GhostModelLiveTests` (highlights cleared on pause, resume baseline), `KeyboardSessionTests` (responsive, idle, live with no keys moving), `GhostMetricsTests`/verify (idle footprint, live idle footprint, no timers when idle)
- README blind spots → manual check in verify
