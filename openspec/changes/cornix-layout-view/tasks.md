## 1. Layout data model and KLE geometry

Blocked by: none

- [x] 1.1 `VialLayout` (`Codable`, `Equatable`) and its builder from definition JSON plus raw keymap buffer, with the size-mismatch error
- [x] 1.2 `KLEGeometry`: KLE JSON to positioned keys (rotation, halves), skipping encoders and non-default options
- [x] 1.3 Make `spike/fixtures/` readable from the tests and cover the fixture scenarios

## 2. Keycode legends

Blocked by: 1

- [x] 2.1 `KeycodeLegends` for QMK v6 ranges (basic, mods, mod-tap, layer keys, one-shot, media/system, macros, `QK_KB_n`, hex fallback) returning text, transparency and target layer
- [x] 2.2 Tests: fixture positions, `0x7E00` to `BT0`, multi-line names, out-of-range custom key, unknown keycode

## 3. Layout cache and debug import

Blocked by: 1

- [x] 3.1 `LayoutCache` (layouts dir, `last-used` file, atomic write, tolerant read)
- [x] 3.2 Debug-only `--import-fixture <dir>` in `main.swift`, with failure exit
- [x] 3.3 Tests: round trip, last used, corrupt/missing file, import success and failure (temp directories)

## 4. Layer resolution and model state

Blocked by: 2, 3

- [x] 4.1 Resolver: per key legend, `dimmed` flag and tint layer for the shown layer, with `KC_TRNS` fall-through
- [x] 4.2 `GhostModel`: `layout`, `layerIndex`, wrapping `step`/`reset`, derived `layerName`; layer-name storage in `Settings`; palette
- [x] 4.3 Load the last-used layout at launch off the main thread
- [x] 4.4 Tests: fall-through, wrap, no-layout no-op, names

## 5. Drawing the layout

Blocked by: 4

- [x] 5.1 Metrics from geometry bounds replace the placeholder canvas when a layout exists; placeholder kept otherwise
- [x] 5.2 Per-key SwiftUI view (position, rotation, legend, dim, tint) so unchanged keys do not re-render
- [x] 5.3 Window size follows the content; HUD mode unchanged

## 6. Hotkeys, menu and layer names UI

Blocked by: 4

- [x] 6.1 `HotkeyAction` cases next, previous and base layer with default hyper shortcuts; handler in `AppDelegate`
- [x] 6.2 Menu items for the three actions; a "Layer Names…" window to set optional names
- [x] 6.3 Tests: new actions have unique IDs and shortcuts; Shortcuts window lists them

## 7. Verification

Blocked by: 5, 6

- [x] 7.1 Debug import then launch: user's real layout shows; stepping 0–9 and back works; screenshot or note
- [x] 7.2 `swift build` with zero warnings, `swift test`, no `Timer`/`TimelineView` added, `footprint` under 30 MiB idle, `rg` credit/ZSA grep still clean
- [x] 7.3 Update README (debug import) and `CLAUDE.md` only if build/run notes change
