## Why

The ghost is an empty placeholder: it shows a layer badge and no keys, so it cannot help the user learn the Cornix LP layers. Drawing the real layout from a cached Vial layout needs no hardware and lets the keyboard-communication change that follows plug into a finished view. It also settles the data model and legend rules first.

## What Changes

- Add a `Codable` `VialLayout` model, `KLEGeometry` (KLE JSON to positioned keys), `KeycodeLegends` (QMK v6 keycode to short legend) and `LayoutCache` (per-UID JSON plus last-used UID, loaded on launch).
- The ghost draws the cached layout: rotated thumb keys, legends for the shown layer, dimmed lower-layer legends for transparent keys, a per-layer palette, layer-switch keys tinted with the target layer color, and "Layer n" names with optional user names in Settings.
- Cached-mode layer stepping: next, previous and base-layer hotkeys and menu items, wrapping from the last layer to layer 0.
- A debug-only `--import-fixture <dir>` flag seeds the cache from `spike/fixtures/`.

**Empty ghost**
- From: the ghost shows only a layer badge on a placeholder canvas and MUST NOT draw keys or legends.
- To: with a cached layout the ghost draws keys and legends; without one it keeps the placeholder with the badge. Combos, trackball widgets and LED colors stay excluded.
- Reason: this is the point of the change.
- Impact: non-breaking. The ban on drawing keys and legends is dropped on purpose.

## Capabilities

### New Capabilities
- `vial-layout-data`: the `VialLayout` model, KLE geometry, the on-disk layout cache and the debug fixture import.
- `keycode-legends`: QMK v6 keycode to legend mapping, including layer-target resolution used for key tinting.
- `layout-view`: drawing the layout, transparent-key fall-through, palette, layer names and cached-mode layer stepping.

### Modified Capabilities
- `overlay-app-shell`: "Empty ghost with layer badge" now allows keys and legends when a layout is cached; "Overlay controls" gains the layer-stepping hotkeys and menu items.

## Impact

- Code: `Sources/CornixGhost/` gains `VialLayout.swift`, `KLEGeometry.swift`, `KeycodeLegends.swift`, `LayoutCache.swift`, a key view, and edits to `GhostModel`, `GhostView`, `Settings`, `Hotkey`, `AppDelegate`, `main.swift`.
- Tests: new unit tests using `spike/fixtures/`; fixtures are made reachable from the test target.
- No new dependency, no DB or public CLI change beyond the debug-only flag, no keyboard communication.
