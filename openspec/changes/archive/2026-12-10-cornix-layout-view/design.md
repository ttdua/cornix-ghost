## Context

`GhostView` draws a `LayerBadge` on a 14×5 placeholder canvas; `GhostModel.layerName` is a constant. `HotkeyAction` has eight actions. Units and data rules are in `docs/design.md`; this document records only what that file leaves to the builder.

## Goals / Non-Goals

**Goals:**
- Pure, testable units for geometry, legends and cache.
- Per-key views so a layer step re-renders only keys whose content changed.
- No timers, polling or animation added.

**Non-Goals:**
- Any HID or keyboard code, `LayerTracker`, live keys, layout refresh.

## Decisions

- **Geometry fidelity**: `KLEGeometry` follows KLE state rules (`x`/`y` advance, `r/rx/ry` rotation about `(rx, ry)`, `w/h`). It keeps only entries whose first label line is `row,col` and drops entries whose label index 9 is `e` (encoders) and entries whose label index 3 is `idx,choice` with `choice != 0` (non-default layout options). The extra label at index 4 on (0,0) is not an option marker and the key stays.
- **Rendering**: SwiftUI key views positioned by offset and `rotationEffect`; each key observes a small per-key value (legend, tint, dimmed flag) computed when the layer changes, so unchanged keys do not re-render. A `Canvas` was rejected because it invalidates the whole board.
- **Cache holds raw data**: the cache stores keycodes, not legends, so legend rule changes never leave stale files. Written atomically; read once at launch off the main thread.
- **Legend rule shape**: `KeycodeLegends` is a pure function `(keycode, customKeycodes) -> Legend` with `text` and optional `targetLayer`. The view derives tint from `targetLayer`; no second parser.
- **Layer stepping** lives in `GhostModel` (`layerIndex`, `step(by:)`, `reset()`), wrapping modulo the layer count; `layerName` is derived from `layerIndex` and the optional user names.
- **Palette**: ten fixed colors indexed `layer % 10`.
- **Debug import**: `--import-fixture <dir>` handled in `main.swift` before the app starts, compiled only under `#if DEBUG`; it writes the cache and exits. This is not a public CLI.
- **Fixtures in tests**: the test target reads `spike/fixtures/` via `#filePath`-relative paths rather than copying files, keeping one copy.

## Risks / Trade-offs

- [Rotated key geometry looks wrong] → test known rotated keys' computed centers against hand-calculated values from the fixture; confirm visually through the debug import.
- [Legend table incomplete for unusual keycodes] → unknown keycodes fall back to hex, never crash.
- [Existing spec forbids keys on the ghost] → resolved by the `overlay-app-shell` delta.
- [Hotkey default collisions] → defaults reuse the hyper combo, chosen from keys not yet used.
