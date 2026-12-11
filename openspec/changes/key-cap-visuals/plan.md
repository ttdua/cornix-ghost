# Key Cap Visuals Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Draw Voyager-Ghost-style key caps with hold-time bloom and shadow, fade, ripple, layer tint and dimmed transparent keys, with zero idle cost.

**Architecture:** Pure time maths in `KeyGlow`; `KeyPressState` stores press/release times and pulses; `GhostModel.setPressed` fills them with its injected clock and routes ripple pulses to keys in reach; a per-key `KeyGlowView` draws inside a `TimelineView` paused unless the key is held, fading or rippling.

**Tech Stack:** Swift 5 mode, SwiftUI, Combine, Swift Testing, macOS 14.

**Global Constraints:** no third-party dependencies; idle under 30 MiB and about 0 % CPU; no timers or polling at idle; a press changes only the affected positions; never write the keymap; `swift build` has zero warnings.

**Review Focus:** re-press during a fade; release before full intensity; layout change or live stop while a glow is running; very large scale blur cost; Ripples toggled while pulses are in flight.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `KeyGlow` | new | `enum KeyGlow` with `static func level(held: TimeInterval) -> Double` (`0.55 + 0.45*easeOut(min(held/0.6,1))`), `static func fade(from level: Double, age: TimeInterval) -> Double` (`level*(1-age/0.9)^1.6`, 0 at age >= 0.9), `static func pulseDelay(distance: Double) -> TimeInterval` (`d/7`), `static func pulseStrength(distance: Double) -> Double` (`0.55*(1-d/4*0.5)`), `static func pulse(_ p: Pulse, now: TimeInterval) -> Double` (0 before start, linear decay over 1.2 s), `static let reach = 4.0`, `static let maxPulses = 4`, `static func isActive(pressed: Bool, releasedAt: TimeInterval?, pulses: [Pulse], now: TimeInterval) -> Bool` (plain values; deviation recorded in apply.md: KeyPressState does not exist at Task 1; Task 3 passes `state.pressed`, `state.releasedAt`, `state.pulses`) | no |
| `Pulse` | new | `struct Pulse: Equatable { var start: TimeInterval; var strength: Double }` | no |
| `KeyPressState` | modified | adds `pressedAt: TimeInterval?`, `releasedAt: TimeInterval?`, `releaseLevel: Double`, `pulses: [Pulse]`; `pressed` stays; `func reset()` clears all | no |
| `KeyColorMode` | new | `enum KeyColorMode: String, CaseIterable { case layerColors, rainbow }` | no |
| `Settings.ripples` | new | `@Published var ripples: Bool`, key `"ripples"`, default `true` | no |
| `Settings.keyColorMode` | new | `@Published var keyColorMode: KeyColorMode`, key `"keyColorMode"`, default `.layerColors` | no |
| `ResolvedKey.ownLayer` | modified | `var ownLayer: Int?`: shown layer when the key has its own non-transparent assignment and layer > 0, else nil | no |
| `GhostModel` clock for glow | modified | press times use the existing injected `now: () -> ContinuousClock.Instant`, stored as seconds since `GhostModel.glowOrigin` (fixed at init). The model exposes `var glowNow: TimeInterval` only; the view reads `model.glowNow` inside the `TimelineView` closure and ignores `context.date` (one clock for stamping and drawing; a wall-clock `glowSeconds` was dropped after review); tests inject `now`. Also `KeyGlow.isInReach(distance:)` (`<= reach + 1e-9`) | no |
| `KeyGlow.endTime` / `KeyGlowSchedule` / `GlowStyle` / `KeyBounds.centre(of:)` | new | `KeyGlow.endTime(pressed:pressedAt:releasedAt:pulses:) -> TimeInterval?` (nil at rest; held: `max(pressedAt+0.6, last pulse end)`), a self-ending `TimelineSchedule`, `GlowStyle { colorMode, shownLayer, boardWidth }` (Equatable), shared rotated centre helper; `KeyView` no longer carries press state or colour inputs, glows are drawn in a second layer of `KeyBoardView` above all caps (deviation from the single-overlay wording, after review) | no |
| `KeyGlowColor` | new | `enum KeyGlowColor` with `static func hue(centerX: Double, boardWidth: Double) -> Double` (`x/width*0.85`) and `static func layer(held target: Int?, shown: Int) -> Int` (target layer if the key is a held layer key, else shown layer) | no |
| `LayerPill.label` | new | `static func label(layer: Int) -> String` returns `"LAYER \(layer)"` | no |
| Ripple centre | new rule | centre of a key = `(x + w/2, y + h/2)` rotated by `angle` about `(originX, originY)`; the pressed key gets no pulse; when several keys share a matrix position the first in `keys` order sets the distance | no |
| Pulse publishing | new rule | the new `KeyPressState` fields are plain stored properties; one `objectWillChange.send()` per state update, so only that position's observers refresh | no |
| In-flight pulses on setting change | new rule | turning Ripples off drops pulses already in flight at the next press; pulses never created while off | no |

---

## Task 1: Pure effect maths and settings — implements 1

**Covers:** 1.1, 1.2, 1.3
**Difficulty:** Normal
**Blocked by:** none

Files: create `Sources/CornixGhost/KeyGlow.swift`, `Tests/CornixGhostTests/KeyGlowTests.swift`; modify `Sources/CornixGhost/Settings.swift`, `Sources/CornixGhost/LayerResolver.swift`, `Tests/CornixGhostTests/SettingsTests.swift`, `Tests/CornixGhostTests/LayerResolverTests.swift`.

- [ ] **Step 1:** Write failing `KeyGlowTests`: level at 0/0.3/0.6/2 s, fade at 0/0.45/0.9 s from 1.0 and from 0.8, pulse delay `2.1 → 0.3`, strength at 1 and 4 (<= 0.55, nearer larger), pulse value before start/mid/after 1.2 s, `isActive` false at rest and false at age >= 0.9 s after release, true while held, while fading and while holding a pulse whose start is in the future; doubles compared with a tolerance.
- [ ] **Step 2:** Run `swift test --filter KeyGlowTests`; expect failure (type missing).
- [ ] **Step 3:** Implement `KeyGlow` and `Pulse` to the Contracts shapes; run the tests until green.
- [ ] **Step 4:** Failing `SettingsTests` for defaults (`ripples` true, `keyColorMode` `.layerColors`) and persistence; add the keys, register defaults, load them; green.
- [ ] **Step 5:** Update the `ResolvedKey` initialiser call sites (`LayerResolver.empty` and tests that build a `ResolvedKey`). Failing `LayerResolverTests`: own assignment on layer 1 gives `ownLayer 1` and not dimmed; `KC_TRNS` gives dimmed, `ownLayer nil`, `tintLayer nil`; `MO(2)` on layer 1 keeps `tintLayer 2`; layer 0 gives nil. Add `ownLayer` to `ResolvedKey` and `LayerResolver`; green.
- [ ] **Step 6:** `swift build` zero warnings; commit `feat(key-cap-visuals): effect maths, settings, own-layer resolution`.

---

## Task 2: Press state and ripple routing — implements 2

**Covers:** 2.1, 2.2, 2.3
**Difficulty:** Hard
**Blocked by:** Task 1

Files: modify `Sources/CornixGhost/KeyPressState.swift`, `Sources/CornixGhost/GhostModel.swift`, `Tests/CornixGhostTests/GhostModelLiveTests.swift`; create `Tests/CornixGhostTests/KeyPressStateTests.swift`.

- [ ] **Step 1:** Failing tests: press records `pressedAt`; release records `releasedAt` and `releaseLevel = KeyGlow.level(held:)`; re-press clears `releasedAt` and restarts at base; `reset()` clears everything.
- [ ] **Step 2:** Implement the `KeyPressState` fields and `reset()`; green.
- [ ] **Step 3:** Failing `GhostModelLiveTests` with a fake `now`: with `ripples` off one press changes exactly one state's published values (existing `oneKeyPressChangesExactlyOnePressState` still passes); with it on, a neighbour 2.1 units away gets a pulse starting 0.3 s later, a key exactly 4 away gets one, a key 5 away none; five presses cap a neighbour at 4 pulses; `.cached` and layout change call `reset()` on all states (no fade).
- [ ] **Step 4:** In `GhostModel.setPressed`, stamp times from `now()`; compute neighbour pulses from key centres (cached per layout in `rebuildPressStates`, per the Ripple centre rule) only when `settings.ripples`; keep the 4 most recent by press order. Call `reset()` on every state AFTER `setPressed([])` in `.cached`, after `setMode` leaving live, and in `rebuildPressStates`, so no fade is stamped. Add `glowOrigin`, `glowSeconds` and `glowNow`. Green; the existing one-key test must still pass.
- [ ] **Step 5:** `swift test`; commit `feat(key-cap-visuals): press times and ripple routing`.

---

## Task 3: Key cap and glow drawing — implements 3

**Covers:** 3.1, 3.2, 3.3
**Difficulty:** Hard
**Blocked by:** Task 1, Task 2

Files: modify `Sources/CornixGhost/KeyView.swift`, `Sources/CornixGhost/GhostView.swift` (only the `KeyBoardView` call site; Task 4 edits `LayerBadge` in the same file, so run Tasks 3 and 4 serially); create `Sources/CornixGhost/KeyGlowView.swift`, `Sources/CornixGhost/KeyGlowColor.swift`, `Tests/CornixGhostTests/KeyGlowColorTests.swift`.

- [ ] **Step 1:** Failing tests for a pure `KeyGlowColor.hue(centerX:boardWidth:)` (`x/width*0.85`, equal for equal x) and `KeyGlowColor.layer(held:shown:)` (held layer key target wins in both modes; a non-layer key uses the shown layer).
- [ ] **Step 2:** Implement `KeyGlowColor`; green.
- [ ] **Step 3:** Redraw `KeyView` cap: dark fill, thin border, tint from `tintLayer ?? ownLayer` (none when dimmed), keep face and caption; pass colour mode and board width through `KeyBoardView`; include them in `KeyView ==`.
- [ ] **Step 4:** Create `KeyGlowView` replacing `PressHighlight`: observes `KeyPressState`, `TimelineView(.animation(paused: !KeyGlow.isActive(...)))` with `now = model.glowNow` read inside the closure, draws bloom (blurred fill), soft shadow and ripple pulse from `KeyGlow` values; nothing drawn at rest.
- [ ] **Step 5:** `swift build` zero warnings, `swift test` green; run the app (`swift run`) and check press, hold, release and idle by eye; commit `feat(key-cap-visuals): key caps and press glow`.

---

## Task 4: Layer pill and menu — implements 4

**Covers:** 4.1, 4.2
**Difficulty:** Easy
**Blocked by:** Task 1

Files: modify `Sources/CornixGhost/GhostView.swift` (`LayerBadge`), `Sources/CornixGhost/AppDelegate.swift`, create `Sources/CornixGhost/LayerPill.swift`, `Sources/CornixGhost/KeyEffectMenu.swift`, `Tests/CornixGhostTests/LayerPillTests.swift`, `Tests/CornixGhostTests/KeyEffectMenuTests.swift` (the menu helper replaces a LiveMenuTests change).

- [ ] **Step 1:** Failing test for the pill label text `"LAYER \(n)"` (pure helper) and for Ripples and Colour Mode menu items reflecting and changing `Settings`.
- [ ] **Step 2:** Compact `LayerBadge`: dark capsule with name, a dot in `LayerPalette.color(for:)` and the label; the large placeholder branch unchanged.
- [ ] **Step 3:** Add "Ripples" (checkmark) and "Colour Mode" (Layer Colours, Rainbow) to `appearanceMenu()`; green; commit `feat(key-cap-visuals): layer pill and effect menu`.

---

## Task 5: Verification — implements 5

**Covers:** 5.1, 5.2
**Difficulty:** Normal
**Blocked by:** Task 3, Task 4

Files: none in product code; evidence goes into `openspec/changes/key-cap-visuals/apply.md`.

- [ ] **Step 1:** `swift build` zero warnings; `swift test` green.
- [ ] **Step 2:** `./scripts/build-app.sh`; with the Cornix, compare the ghost to `light-show-layers.png` and `layer-hold.png` (press glow, shadow, `MO` tint, unassigned keys); report any mismatch as a spec change; constants stay as in the specs.
- [ ] **Step 3:** Record `footprint <pid>` and `top`/Instruments CPU at idle and during a burst of fast typing (idle ~0 %, under 30 MiB) in the receipt.

---

## Scenario → test

- One key redraws → `GhostModelLiveTests.oneKeyPressChangesExactlyOnePressState`
- Release → `KeyPressStateTests.releaseStartsFade` and `KeyGlowTests.inactiveAfterFade`
- Intensity grows with hold time → `KeyGlowTests.levelRisesWithHold`
- Fade after release → `KeyGlowTests.fadeFallsToZero`
- Release before full intensity → `KeyPressStateTests.releaseLevelIsReachedLevel`
- Re-press during fade → `KeyPressStateTests.rePressRestartsAtBase`
- Idle does nothing → `KeyGlowTests.restIsInactive`
- Held layer key colour → `KeyGlowColorTests.heldLayerKeyUsesTarget`
- Highlight reset scenarios (Highlights cleared on pause, Resume baseline, Tracker reset on pause) → existing `GhostModelLiveTests.cachedClearsHighlights` and live tests, unchanged
- No fade after reset → `GhostModelLiveTests.resetDropsGlowAndPulses`
- Neighbour pulse timing → `GhostModelLiveTests.pulseStartsAfterDistanceDelay`
- Pulse strength falls with distance → `KeyGlowTests.pulseStrengthFallsWithDistance`
- Reach boundary → `GhostModelLiveTests.reachBoundaryInclusive`
- Ripples off → `GhostModelLiveTests.ripplesOffSendsNoPulse`
- Pulse cap → `GhostModelLiveTests.pulsesCappedAtFour` (most recent by press order)
- Ripples toggled in flight (Review Focus) → `GhostModelLiveTests.ripplesOffDropsInFlightPulses`
- Layer colours mode for a non-layer key → `KeyGlowColorTests.nonLayerKeyUsesShownLayer`
- Cap style → by hand against the reference images (Task 5), view code not unit-testable
- Layer key tint precedence → `LayerResolverTests.layerKeyKeepsTargetTint`
- Own assignment tinted → `LayerResolverTests.ownAssignmentHasOwnLayer`
- Falls through / Multiple transparent layers → existing `LayerResolverTests` plus `transparentHasNoTint`
- Layer key tint, Custom name → existing tests, unchanged
- Layer pill label / Pill without a cache → `LayerPillTests.labelText`, placeholder branch unchanged (by hand)
- Fixture imported / No cache → existing tests, unchanged
- Defaults / Setting persists → `SettingsTests.keyEffectDefaults`, `SettingsTests.keyEffectPersist`
- Rainbow hue is static / follows position → `KeyGlowColorTests.hueStaticAndByPosition`
- Held layer key in Rainbow → `KeyGlowColorTests.heldLayerKeyUsesTarget`
