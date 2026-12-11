## Context

`KeyView` draws one flat cap per key; `PressHighlight` observes a per-position `KeyPressState` (a `Bool`) so a press re-evaluates only that key. `ResolvedKey` already carries `dimmed` (transparent fall-through) and `tintLayer` (layer-switch target). Voyager Ghost renders lights in one board-wide `Canvas` driven by a 60 fps `TimelineView`; that redraws the whole board per frame, which the project's performance rule forbids.

## Goals / Non-Goals

**Goals:**
- Real-cap look, hold-time bloom and shadow, fade, ripple, tint and transparent handling, with pure, unit-tested timing maths.
- Zero work when no key is lit, fading or rippling.

**Non-Goals:**
- Display modes, legends, settings window, trackball, LED colours from the keyboard.

## Decisions

- **Per-key overlay, not a board Canvas.** Each key's `PressHighlight` becomes `KeyGlowView`, observing its `KeyPressState` and drawing inside a `TimelineView(.animation)` that is `paused` unless that key is lit, fading or rippling. Alternative: one Canvas (Voyager Ghost) → rejected, redraws everything per frame.
- **Pure maths in `KeyGlow`.** `level(held:)` rises from 0.55 to 1.0 over 0.6 s (ease-out); `fade(from:since:)` is `level * (1 - t/0.9)^1.6`, zero at 0.9 s; `ripple(distance:)` gives start delay `d/7` s, peak `0.55*(1-d/4*0.5)`, lifetime 1.2 s with a linear decay; reach is 4 key units inclusive. A re-press restarts at the base level; a release fades from the level reached. Exact formulas are in the specs. All take explicit times, no clock, so tests need no sleeping.
- **`KeyPressState` stores times, not frames.** It keeps `pressedAt`, `releasedAt`, `releaseLevel` and up to 4 `Pulse` values (start, strength); the plan's Contracts names (`Pulse`, `pulseDelay`, `pulseStrength`, `fade(from:age:)`) are authoritative. `GhostModel.setPressed` sets them with its injected clock; no timer is added. The overlay derives the current frame from `now - times`.
- **Ripple reach is bounded.** On a press the model computes pulses only for keys within 4 key units (centre distance, key units from `KLEKey`); other keys are never notified. With Ripples off, no pulses are created.
- **Tint source.** `ResolvedKey` gains `ownLayer: Int?` = the shown layer when the key has its own non-transparent assignment and the shown layer is above 0. Cap tint = `tintLayer` (layer key) else `ownLayer`; transparent keys get none.
- **Colour mode.** `KeyColorMode { layerColors, rainbow }` stored in `Settings` (`keyColorMode`, default `layerColors`); `ripples` Bool default true. Rainbow hue = key centre x / board width × 0.85, static (no drift, no timer).
- **Layer pill and centre layer name dropped.** The user decided the layer is told apart by legends and tints, so the "LAYER n" pill is not built and the compact `LayerBadge` no longer draws the layer name (edit hints, paused badge, placeholder name and HUD stay).
- **Equatable keys.** `KeyView ==` additionally compares the colour mode and ripple-free inputs it renders; press state stays compared by identity.

## Risks / Trade-offs

- [Many overlays animating during fast typing] → each only while lit, at most ~10 keys at once; verify with `footprint` and Instruments.
- [`TimelineView` keeps ticking after the fade ends] → `paused` is computed from the pure `isActive(now:)`; a final schedule update is requested at the fade end.
- [Hold-time constants may not feel right] → constants live in one `KeyGlow` enum and are fixed by the specs; a mismatch found by hand against both reference images becomes a spec change.
- [Shadow and blur cost at large scale] → blur radius scales with the unit, drawn only for lit keys.

## Migration Plan

None: no stored data changes beyond two new defaults keys with defaults. Rollback is reverting the commit.
