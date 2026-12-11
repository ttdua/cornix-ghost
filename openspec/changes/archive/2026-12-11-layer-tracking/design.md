## Context

`PollLoop` publishes `Set<MatrixPosition>` diffs; `GhostModel.apply(_:)` turns them into per-position `KeyPressState`. `GhostModel.layerIndex` drives `resolvedKeys` via `LayerResolver`. `KeycodeLegends` exposes a `targetLayer` but not what kind of layer key it is. The agreed approach is in `brainstorm.md`; this document records the technical decisions.

## Goals / Non-Goals

**Goals:**
- Follow QMK press-time resolution for `MO/TG/TO/DF/OSL/LT/TT` with `KC_TRNS` fall-through.
- Redraw only keys whose legend changes; no idle cost.

**Non-Goals:**
- Real tapping term; macros, combos, tri-layer; any firmware or protocol change.

## Decisions

- **`LayerTracker` is a value type with no clock and no I/O.** `apply(pressed:at:layout:)` takes a monotonic `ContinuousClock.Instant`, and `expire(at:)` applies due hold deadlines. It exposes `activeLayer`, `pressLayer(of:)` and `deadline` (the next `LT` threshold or nil). Why: scenarios become plain unit tests with injected instants.
- **Layer actions are decoded in a small `LayerAction` enum** (`momentary`, `toggle`, `to`, `defaultLayer`, `oneShot`, `layerTap`, `tapToggle`) from QMK v6 ranges, in its own file next to `KeycodeLegends`. Why: `Legend` only carries a display target; behaviour needs the kind. Alternative of widening `Legend` rejected to keep display and behaviour separate.
- **State model:** a default layer, a set of momentary holds keyed by matrix position, a toggled-on set, and a one-shot layer. Active layer = highest layer among them, else default. A key's action is resolved at press through the active stack (first non-`KC_TRNS` from the top), stored with its position, and the release undoes exactly that action. `TO(n)` clears momentary-independent state (toggles and one-shot) and turns on `n`; `DF(n)` sets the default.
- **Held-key legend:** the tracker records the top layer at press per position; `GhostModel` resolves a held key's legend from that layer, others from the active layer. Why: a held `MO` keeps its own legend after the stack changed.
- **Hold timer (LT only):** `GhostModel` owns one `Task.sleep` until `tracker.deadline`, started only when the tracker reports a deadline, cancelled when it clears or live stops. Why: the only way `LT` "held past 200 ms" can show without another input; no timer exists otherwise. Alternatives (lazy evaluation; poll heartbeats) rejected in `brainstorm.md`.
- **`OSL` and one-shot rule:** a one-shot layer ends when the next non-modifier key is released (modifier keycodes `0xE0…0xE7` and `OSM` do not consume it). A tap of `OSL` keeps the layer on; holding it behaves as `MO` until its release.
- **`LT` threshold:** layer on at press + 200 ms, or immediately when another key is pressed while it is held; release before either is a tap with no change. `TT`: momentary while held; the fifth tap (press within 200 ms of the previous release, QMK `TAPPING_TOGGLE` 5) toggles the layer.
- **Units (each one responsibility):** `LayerAction` (decode), `LayerStack` (default/momentary/toggled/one-shot sets, `activeLayer`), `LayerTapTiming` (LT threshold, TT tap counting, `deadline`), `LayerTracker` (diff ordering, press records, composes the three), `LayerHoldTimer` (the single main-actor one-shot task, injectable sleep and clock). `GhostModel` only wires them.
- **Reset keeps the diff baseline:** Reset Layer clears layer state but not the press baseline, so a held key does not re-fire; live stop and layout change clear both.
- **Layers outside the layout** are ignored; `LayerAction` reuses the ranges of `KeycodeLegends` (made internal) rather than copying them.
- **Wiring:** `GhostModel.apply(.keys)` feeds the tracker in live mode only and sets `layerIndex` from `tracker.activeLayer`; `.cached` and any live stop reset the tracker. `step(by:)` is a no-op while `liveMode == .live`; `resetLayer()` clears the tracker and sets layer 0 in both modes. Press states and per-key rendering are untouched.

## Risks / Trade-offs

- [Tracker drifts after a macro, combo or tri-layer, or a tap shorter than one poll] → Reset Layer, documented in the README.
- [`LT`/`TT` timing differs from firmware] → defaults only (200 ms, 5 taps); real tapping term deferred.
- [One-shot timer on the main actor] → at most one task, alive only while an `LT` is held; verified in the performance check.
- [Poll collapses a press and release into one diff] → the press is never seen; accepted blind spot.
- **Accepted deviations from QMK:** `LT` also turns on when another key is pressed while held (the issue's rule; QMK needs `HOLD_ON_OTHER_KEY_PRESS`). `TO(n)` clears toggled and one-shot layers but leaves a still-held `MO` to its own release. Press-time resolution walks the active layers; the display fall-through for `KC_TRNS` walks lower layer indexes (`LayerResolver`); they differ only for non-contiguous stacks.
- **Ordering inside one diff:** releases first, then presses in matrix order. Only `LT` has a hold deadline; `TT` is momentary at press and counts taps.
- **Timer exception:** the main-thread timer modifies `keyboard-session` "No main-thread HID" and `overlay-app-shell` "Idle performance budget" (deltas included); it exists only while an `LT` key awaits its threshold.
