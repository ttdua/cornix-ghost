# Cornix Layout View Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Draw the Cornix LP layout with QMK v6 legends from a cached Vial layout and step through layers by hotkey or menu, with no keyboard communication.

**Architecture:** Pure units (`VialLayout`, `KLEGeometry`, `KeycodeLegends`, `LayoutCache`, a resolver) feed `GhostModel`; `GhostView` draws one SwiftUI view per key. The cache stores raw keycodes; legends are derived. Debug-only `--import-fixture` seeds the cache.

**Tech Stack:** Swift 5 mode, SwiftPM, SwiftUI/AppKit, Swift Testing (`import Testing`), `Foundation` JSON. No dependencies.

## Global Constraints

- macOS 14 minimum; zero build warnings; tests with `swift test` (Swift Testing).
- No timers, `TimelineView` or new animation; idle under 30 MiB and ~0 % CPU.
- No HID or keyboard code; never write the keymap.
- `rg -i 'oryx|keymapp|voyager|zsa|navigator|trackball' Sources/` stays at the single credit comment.
- Support dir `~/Library/Application Support/CornixGhost/`.
- Masks: layer of TO/MO/DF/TG/OSL/TT `& 0x1F`; LT layer `(kc >> 8) & 0x0F`, tap key `& 0xFF`; mod-tap and OSM mods `& 0x1F` (bit `0x10` = right hand). Ranges not listed (LM `0x5000–0x51FF`, `QK_USER 0x7E40`+, others) fall back to hex.
- QMK v6 ranges: basic `0x0000–0x00FF`; mods `0x0100–0x1FFF` (`0x0100` LCTL, `0x0200` LSFT, `0x0400` LALT, `0x0800` LGUI, `0x1000` right-hand); mod-tap `0x2000–0x3FFF`; layer-tap `0x4000–0x4FFF`; `TO 0x5200`, `MO 0x5220`, `DF 0x5240`, `TG 0x5260`, `OSL 0x5280`, `OSM 0x52A0`, `TT 0x52C0`; macro `0x7700–0x777F`; `QK_KB 0x7E00`.

## Review Focus

- Keymap buffer shorter than expected or empty → decode error, no crash (task 1).
- Definition with zero keys or missing `layouts` → error, not trap (task 1, test `VialLayoutTests.badDefinition`).
- New layout with fewer layers than the shown `layerIndex` → clamp to 0 (task 4).
- `QK_KB_n` beyond `customKeycodes.count` → hex fallback (task 2).
- Corrupt `last-used` or layout JSON → placeholder ghost, no crash (task 3).
- `KC_TRNS` on every layer down to 0 → empty legend, not dimmed garbage (task 4).

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `VialLayout` | new | `struct VialLayout: Codable, Equatable { uid: String; name: String; firmware: String; rows: Int; cols: Int; keymap: [[[UInt16]]]; customKeycodes: [CustomKeycode]; kle: [[KLEItem]] or raw JSON data; var layerCount: Int }`; `static func decode(definition: Data, keymap: Data, uid: String) throws -> VialLayout` | no |
| `CustomKeycode` | new | `struct { name: String; title: String; shortName: String }` | no |
| `KLEKey` / `KLEGeometry` | new | `struct KLEKey { row: Int; col: Int; x, y, w, h: Double; angle: Double; originX, originY: Double; var isLeft: Bool }`; `enum KLEGeometry { static func keys(fromKLE: Data) throws -> [KLEKey] }` | no |
| `Legend` / `KeycodeLegends` | new | `struct Legend: Equatable { text: String; isTransparent: Bool; targetLayer: Int? }`; `enum KeycodeLegends { static func legend(for: UInt16, custom: [CustomKeycode]) -> Legend }` | no |
| `LayoutCache` | new | `struct LayoutCache { init(directory: URL); func save(_: VialLayout) throws /* also marks last used */; func load(uid: String) -> VialLayout?; func lastUsed() -> VialLayout?; static var standard: LayoutCache }`; files `layouts/<uid>.json`, `last-used` text | no |
| `ResolvedKey` / `LayerResolver` | new | `struct ResolvedKey: Equatable { legend: String; dimmed: Bool; tintLayer: Int? }`; `enum LayerResolver { static func resolve(layout: VialLayout, layer: Int, row: Int, col: Int) -> ResolvedKey }` | no |
| `FixtureImport` | new | `#if DEBUG enum FixtureImport { static func run(dir: URL, cache: LayoutCache) -> Result<Void, FixtureImportError> }` (apply: errors `unreadableFile`, `invalidLayout`, `cacheWriteFailed`; `save` also throws `LayoutCacheError.invalidUID` for non-hex UIDs) | no |
| `GhostMetrics` | modified | `init(scale: Double, bounds: KeyBounds?)` (apply: bounds come from `GhostModel.keyBounds`, computed once per layout); board size from geometry bounds incl. rotated corners, else 14×5 | no |
| `KeyView` | new | `KeyView(key:resolved:unit:origin:)`, `Equatable` (apply: extra `origin` avoids a per-key bounds lookup); `KeycodeTables.swift` holds the basic-key table | no |
| `LayerPalette` | new | `enum LayerPalette { static func color(for layer: Int) -> Color }` (10 colors, `layer % 10`) | no |
| `GhostModel` | modified | (apply: also `private(set) layerIndex`, computed non-`@Published` `layerName`, cached `keyBounds`, `resolvedKeys`, `centreGap`) `init(settings: Settings)`; adds `@Published layout: VialLayout?` (setting it recomputes cached `keys: [KLEKey]` and clamps `layerIndex`), `@Published layerIndex: Int`, `func step(by: Int)`, `func resetLayer()`, `layerName` derived; names via `Settings.layerNames: [String: String]` (key = layer number) | no |
| `HotkeyAction` | modified | new cases `nextLayer`, `previousLayer`, `baseLayer` with `hyper` defaults on `L`, `K`, `0` (not `.`: Hyper+`.` is macOS sysdiagnose) | no |
| `--import-fixture <dir>` | new | `#if DEBUG` flag; fixture UID `ea4c379db209bcb9`; exit 0 or non-zero with stderr message | no |
| `layouts/<uid>.json`, `last-used` | new | JSON of `VialLayout`; plain-text UID | no |

---

## Task 1: Layout data model and KLE geometry — implements 1

**Covers:** 1.1, 1.2, 1.3
**Difficulty:** Normal
**Blocked by:** none

**Files:**
- Create: `Sources/CornixGhost/VialLayout.swift`, `Sources/CornixGhost/KLEGeometry.swift`
- Create: `Tests/CornixGhostTests/Fixtures.swift` (helper loading `spike/fixtures/*` via `#filePath`), `VialLayoutTests.swift`, `KLEGeometryTests.swift`

- [ ] **Step 1:** Write failing tests: a definition with no `layouts` or no keys throws (`badDefinition`); fixture decodes to 8×7, 10 layers, 8 custom keycodes, firmware `V1.12` (firmware = `layouts.labels[0][1]`); empty buffer and 1119-byte buffer throw; `keys(fromKLE:)` returns 50 keys with unique (row,col), no encoder entries; `3,4` has angle 11.93, origin (5, 4.75); computed positions (x,y,angle,origin): `3,4` (4.5,3.7), `3,5` (5.5,3.65,23,(5,4.75)), `7,5` (7.64,5.38,-23,(5,4.75)), `7,4` (9.0,3.75,-11.93,(9.25,4.75)) within 0.01; synthetic entry with label index 3 `0,1` skipped, `0,0` kept; `0,0` keeps its index-4 label; row 2 `isLeft`, row 6 not.
- [ ] **Step 2:** Run `swift test --filter VialLayoutTests` and `KLEGeometryTests`; expect compile failure/FAIL.
- [ ] **Step 3:** Implement `VialLayout.decode` (buffer big-endian, layers = length ÷ (rows×cols×2), throws when 0 or remainder) and keep the KLE JSON as raw `Data` field `kle` (re-encoded array) so the cache is lossless.
- [ ] **Step 4:** Implement `KLEGeometry.keys` as a KLE state machine: as kle-serial: process properties in order `r` (angle only, cursor unchanged), `rx`/`ry` (stored, kept across later entries; set the cursor to `(rx, ry)`), then `x`/`y` added to the cursor; `w`/`h` apply to the next key only, then reset to 1; after each key `x += w`; at each row end `y += 1` and `x = rx`; first row starts at `y = 0`. Label split on `\n`, first line `row,col`.
- [ ] **Step 5:** Run tests; expect PASS. Commit `feat: VialLayout and KLE geometry`.

---

## Task 2: Keycode legends — implements 2

**Covers:** 2.1, 2.2
**Difficulty:** Hard
**Blocked by:** Task 1

**Files:**
- Create: `Sources/CornixGhost/KeycodeLegends.swift`, `Tests/CornixGhostTests/KeycodeLegendsTests.swift`

- [ ] **Step 1:** Write failing tests: `legend(for: 0x0014)` (Q) text `Q`; `0x5221` → `MO(1)`, target 1; `0x7E00` with fixture custom → `BT0`; `0x7E03` → `Next\nBT`; `0x7E09` → `0x7E09`; `KC_TRNS (0x0001)` transparent; `KC_NO (0x0000)` empty text; `LGUI(C)` → `⌘C`; `LT(2,KC_A)` → `A` target 2; `LCTL_T(KC_A)` → `A`; `OSM(MOD_LSFT)` → `⇧`; `0xFFFF` → `0xFFFF`. Also a fixture test: layer 0 (0,1)=`Q`, (3,4)=`MO(1)`, (1,1)=`A`, (1,2)=`S`; layer 3 (3,2) legend `BT0`.
- [ ] **Step 2:** Run `swift test --filter KeycodeLegendsTests`; expect FAIL.
- [ ] **Step 3:** Implement `KeycodeLegends.legend(for:custom:)` dispatching on the ranges in Global Constraints; table-driven basic keys (letters, digits, punctuation, F-keys, arrows, media/system); layer keys carry `targetLayer`; hex form `String(format: "0x%04X")`.
- [ ] **Step 4:** Run tests; expect PASS. Commit `feat: QMK v6 keycode legends`.

---

## Task 3: Layout cache and debug import — implements 3

**Covers:** 3.1, 3.2, 3.3
**Difficulty:** Normal
**Blocked by:** Task 1

**Files:**
- Create: `Sources/CornixGhost/LayoutCache.swift`, `Sources/CornixGhost/FixtureImport.swift`, `Tests/CornixGhostTests/LayoutCacheTests.swift`
- Modify: `Sources/CornixGhost/main.swift`

- [ ] **Step 1:** Write failing tests with temp directories: save+load equals; two saves, `lastUsed()` returns the one saved last; invalid JSON in `last-used` target returns nil; missing dir returns nil; `FixtureImport.run(dir:cache:)` writes `ea4c379db209bcb9.json` and returns success; missing files return a failure message and leave the cache empty.
- [ ] **Step 2:** Run `swift test --filter LayoutCacheTests`; expect FAIL.
- [ ] **Step 3:** Implement `LayoutCache` (create dirs, `Data.write(options: .atomic)`, JSON encoder with sorted keys) and `FixtureImport.run`; in `main.swift`, under `#if DEBUG`, handle `--import-fixture <dir>` before `NSApplication` starts: print message to stderr and `exit(1)` on failure, `exit(0)` on success.
- [ ] **Step 4:** Run tests; expect PASS; then `swift build -c release` and run the binary with `--import-fixture /nonexistent`: the app starts normally. Commit `feat: layout cache and debug fixture import`.

---

## Task 4: Layer resolution and model state — implements 4

**Covers:** 4.1, 4.2, 4.3, 4.4
**Difficulty:** Normal
**Blocked by:** Task 2, Task 3

**Files:**
- Create: `Sources/CornixGhost/LayerResolver.swift`, `Sources/CornixGhost/LayerPalette.swift`, `Tests/CornixGhostTests/LayerResolverTests.swift`, `GhostModelTests.swift`
- Modify: `Sources/CornixGhost/GhostModel.swift`, `Sources/CornixGhost/Settings.swift`, `Sources/CornixGhost/AppDelegate.swift` (load at launch)

- [ ] **Step 1:** Write failing tests on a small synthetic layout: `KC_TRNS` on layer 1 over `Q` → `ResolvedKey(legend: "Q", dimmed: true, tintLayer: nil)`; two transparent layers fall to layer 0; all-transparent → empty legend; `MO(1)` on layer 0 → `tintLayer: 1`. `GhostModel`: ten `step(by: 1)` visit 1…9, 0; `step(by: -1)` at 0 → 9; `resetLayer()` → 0; no layout → no change and name `Layer 0`; custom name for layer 2 shows in `layerName`, layer 3 stays `Layer 3`.
- [ ] **Step 2:** Run tests; expect FAIL.
- [ ] **Step 3:** Implement `LayerResolver.resolve`, `LayerPalette` (ten fixed colors), `GhostModel` changes, `Settings.layerNames` (JSON in defaults, key `layerNames`). At launch in `applicationDidFinishLaunching`, load `LayoutCache.standard.lastUsed()` in a `Task.detached` and assign to `model.layout` on the main actor.
- [ ] **Step 4:** Run tests; expect PASS. Commit `feat: layer resolution and model stepping`.

---

## Task 5: Drawing the layout — implements 5

**Covers:** 5.1, 5.2, 5.3
**Difficulty:** Hard
**Blocked by:** Task 4

**Files:**
- Create: `Sources/CornixGhost/KeyView.swift`, `Tests/CornixGhostTests/GhostMetricsTests.swift`
- Modify: `Sources/CornixGhost/GhostView.swift`, `Sources/CornixGhost/OverlayController.swift` (resize the panel when `model.$layout` changes; `GhostView.contentSize` passes the layout), `Sources/CornixGhost/HUDView.swift` only if needed

- [ ] **Step 1:** Write failing tests: `GhostMetrics(scale:layout:)` board size equals the geometry bounds (including rotated corners) × unit; without a layout it equals the 14×5 placeholder.
- [ ] **Step 2:** Run `swift test --filter GhostMetricsTests`; expect FAIL.
- [ ] **Step 3:** Compute `[KLEKey]` once per layout (cache in the model, not in `body`). `KeyView(key:resolved:unit:)` is an `Equatable` view (`.equatable()`) placed with `.offset` and `rotationEffect(.degrees(angle), anchor: UnitPoint((rx-x)/w, (ry-y)/h))` (anchor may fall outside 0…1; rotate first, then offset by position minus bounds `minX/minY`); tint from `LayerPalette`, dimmed legends at reduced opacity; multi-line legends scale down. `GhostView.panel` shows keys when `model.layout != nil`, otherwise the existing badge. When keys show, the layer badge stays visible as a small label in the centre gap between the halves; edit-mode hints appear in the same spot.
- [ ] **Step 4:** Run tests and `swift build`; expect PASS and zero warnings. Commit `feat: draw cached layout`.

---

## Task 6: Hotkeys, menu and layer names UI — implements 6

**Covers:** 6.1, 6.2, 6.3
**Difficulty:** Normal
**Blocked by:** Task 4

**Files:**
- Create: `Sources/CornixGhost/LayerNamesWindow.swift`
- Modify: `Sources/CornixGhost/Hotkey.swift`, `Sources/CornixGhost/AppDelegate.swift`, `Sources/CornixGhost/ShortcutsWindow.swift` (only if actions are not derived from `allCases`), `Tests/CornixGhostTests/ShortcutTests.swift`

- [ ] **Step 1:** Write failing tests: `HotkeyAction.allCases` contains the three layer actions; `hotkeyID`s unique; default shortcuts are unique across all actions.
- [ ] **Step 2:** Run `swift test --filter ShortcutTests`; expect FAIL.
- [ ] **Step 3:** Add the three actions with titles, details and default hyper shortcuts (`L`, `K`, `0`; Hyper+`.` is macOS sysdiagnose); in `perform` call `model.step(by: 1 / -1)` and `model.resetLayer()`; add menu items with shortcut labels; add "Layer Names…" opening a SwiftUI window of ten text fields bound to `Settings.layerNames` (empty field removes the name).
- [ ] **Step 4:** Run tests; expect PASS. Commit `feat: layer hotkeys, menu and names`.

---

## Task 7: Verification — implements 7

**Covers:** 7.1, 7.2, 7.3
**Difficulty:** Normal
**Blocked by:** Task 5, Task 6

**Files:**
- Modify: `README.md` (debug import note), `CLAUDE.md` only if needed

- [ ] **Step 1:** `swift build 2>&1 | rg -i warning` prints nothing; `swift test` passes.
- [ ] **Step 2:** `swift run CornixGhost --import-fixture spike/fixtures` exits 0; `ls ~/Library/Application\ Support/CornixGhost/layouts/` lists `ea4c379db209bcb9.json`.
- [ ] **Step 3:** Run `./scripts/build-app.sh`, open the app: the real layout shows; next-layer hotkey steps 0–9 and back; capture a note or screenshot.
- [ ] **Step 4:** `footprint <pid>` under 30 MiB and CPU ~0 % after a minute idle; `rg -n 'Timer|TimelineView' Sources/` shows nothing new; ZSA grep unchanged.
- [ ] **Step 5:** Update README with the debug flag; commit `docs: note fixture import`.

---

## Scenario → test

- Fixture decodes to a layout → `VialLayoutTests.fixtureDecodes`
- Keymap buffer size mismatch → `VialLayoutTests.badBuffer`
- Fixture key set → `KLEGeometryTests.fixtureKeys`
- Rotated thumb keys → `KLEGeometryTests.rotatedThumb`
- Non-default layout option → `KLEGeometryTests.optionSkipped`
- Extra label at index 4 → `KLEGeometryTests.extraLabelKept`
- Halves → `KLEGeometryTests.halves`
- Round trip → `LayoutCacheTests.roundTrip`
- Last used UID → `LayoutCacheTests.lastUsed`
- Corrupt or missing file → `LayoutCacheTests.corruptOrMissing`
- Import seeds the cache → `LayoutCacheTests.importSeeds`
- Import failure → `LayoutCacheTests.importFails`
- Release build → Task 3 step 4: `swift build -c release`, then run the binary with `--import-fixture /nonexistent`; it starts normally (manual)
- Basic and modified keys → `KeycodeLegendsTests.basicAndModifiedKeysShowLegends`
- Layer keys carry a target → `KeycodeLegendsTests.layerKeysCarryTargetLayer`
- Custom keycode → `KeycodeLegendsTests.customKeycodeShowsShortName`
- Multi-line short name → `KeycodeLegendsTests.multiLineShortNameKeepsBothLines`
- Transparent and none → `KeycodeLegendsTests.transparentAndNoneKeys`
- Custom keycode out of range → `KeycodeLegendsTests.customKeycodeOutOfRangeFallsBackToHex`
- Tap and hold keys → `KeycodeLegendsTests.tapHoldKeysShowTapKey`
- Unknown keycode → `KeycodeLegendsTests.unknownKeycodeFallsBackToHex`
- Layer 0 positions → `KeycodeLegendsTests.fixtureLayer0Legends`
- Custom key on layer 3 → `KeycodeLegendsTests.fixtureLayer3CustomKey`
- Fixture imported → Task 7 step 3 (manual) plus `GhostMetricsTests`
- No cache → `GhostMetricsTests.placeholder`, `GhostModelTests.noLayoutIsNoOp`
- Falls through → `LayerResolverTests.transparentFallsToLowerLayer`
- Multiple transparent layers → `LayerResolverTests.twoTransparentLayersFallToZero`
- Layer key tint → `LayerResolverTests.layerKeyTints`
- Custom name → `GhostModelTests.customNameOnlyForNamedLayer`
- Step through all layers → `GhostModelTests.stepsThroughTenLayersAndWraps`
- Previous wraps → `GhostModelTests.layoutChangeClampsLayerAndCachesKeys` (and `stepsThroughTenLayersAndWraps`)
- Base layer → `GhostModelTests.resetGoesToZero`
- No layout (stepping) → `GhostModelTests.noLayoutIsNoOp`
- Idle budget → Task 7 steps 4 (manual `footprint`, grep)
- First launch / Click-through / Menu-bar icon → existing behaviour, Task 7 step 3 manual
- Layer actions in the menu and Shortcuts → `ShortcutTests.layerActionsAreAppendedAfterTheExistingOnes` plus Task 7 step 3
- Anchor placement, Dragged frame, Size preset, HUD mode, Hotkey, Shortcuts window → unchanged; existing `PlacementTests`, `ShortcutTests`
- No timers or animation when idle / Idle footprint → Task 7 step 4
