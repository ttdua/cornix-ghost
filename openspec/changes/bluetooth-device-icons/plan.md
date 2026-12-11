# Bluetooth, power and mouse key icons Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Show Cornix custom keycodes, `Power` and mouse keys as a drawn Bluetooth glyph with a profile colour, a power icon and a mouse icon with captions.

**Architecture:** The legend layer gains an optional `ProfileDot` badge and three `KeyIcon` cases, resolved by custom keycode `name` and carried to `ResolvedKey`. `KeyView` draws a `BluetoothGlyph` shape with a fixed colour dot, or an SF Symbol for power and mouse.

**Tech Stack:** Swift 5, SwiftUI, Swift Testing, SwiftPM (no new dependency).

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `ProfileDot` | new | `enum ProfileDot: Equatable { case green, red, blue }` | no |
| `KeyIcon` | modified | adds `.bluetooth`, `.power`, `.mouse`; `label` returns `"Bluetooth"`, `"Power"`, `"Mouse"` | no |
| `Legend.badge` | new | `var badge: ProfileDot? = nil` | no |
| `ResolvedKey.badge` | new | `var badge: ProfileDot?` (set by `LayerResolver.resolve`, nil for the empty key); part of `Equatable`, so `KeyView` redraws when it changes | no |
| `KeyIconSymbol.name(for:)` | modified | returns `String?`; nil for `.bluetooth` (drawn) | no |
| `BluetoothGlyph` | new | `struct BluetoothGlyph: Shape` in `Icon.swift` | no |
| `KeycodeLegends.cornixLegend(named:)` | new | `static func cornixLegend(named: String) -> Legend?` | no |
| `KeycodeTables.mouseCaption(_:)` | new | `static func mouseCaption(_ code: UInt16) -> String?` for `0xCD–0xDF` | no |

---

## Task 1: Legend model and tables — implements 1

**Covers:** 1.1, 1.2, 1.3, 1.4, 1.5
**Difficulty:** Normal
**Blocked by:** none

Files: `Sources/CornixGhost/KeycodeLegends.swift`, `KeycodeTables.swift`, `LayerResolver.swift`, `KeyIconSymbol.swift`, `KeyView.swift` (minimal unwrap only; `UnlockPrompt.swift` reads `icon.label` and needs no edit), `Tests/CornixGhostTests/KeycodeLegendsTests.swift`, `KeycodeGoldenTests.swift`, `LayerResolverTests.swift`.

- [ ] **Step 1:** Write failing tests in `KeycodeLegendsTests`: BT0/BT1/BT2 → `.icon(.bluetooth)` with badge green/red/blue and no caption; NEXT_BT/PREV_BT/CLR_BT captions `→ ← ✕` and no badge; SWITCH `USB\nBLE`; CLR_PEER `Peer` + `✕`; lookup by name at a shifted index; unknown name keeps `shortName`; index out of range still hex; `0x00A5` power icon; `0x00D3` mouse icon caption `3`; a loop over all of `0xCD–0xDF` checks the mouse icon and the caption table; `LT(1,KC_BTN1)` shows the mouse icon with the layer caption and no number; wrapped `LCTL(KC_PWR)` and `LCTL(KC_BTN1)` are not hex fallbacks. Replace the old tests `customKeycodeShowsShortName`, `multiLineShortNameKeepsBothLines` (build a `FOO` custom keycode by hand), `fixtureCustomKeyOnLayerThree` and the `Btn3`/`Power` lines of `mediaAndSystemKeys`.
- [ ] **Step 2:** Run `swift test --filter KeycodeLegendsTests`; expect failures.
- [ ] **Step 3:** Add `ProfileDot`, the three `KeyIcon` cases and labels, `Legend.badge`; make `KeyIconSymbol.name(for:)` optional (`power`, `computermouse`, nil for bluetooth), add a minimal unwrap in `KeyView.face` so the build compiles, and update `LayerResolverTests.iconSymbolsExist` to skip `.bluetooth` and cover `.power` and `.mouse`.
- [ ] **Step 4:** Add `cornixLegend(named:)` and use it in `customKey` (`custom[index].name`, fall back to `shortName` text); keep the hex fallback for out-of-range.
- [ ] **Step 5:** Map `0xA5` to `.power` in `iconKeys`, and mouse keys to `.mouse` with `mouseCaption` in `basic()`. Keep the text entries in `basicKeys` so `modified()` (`LCTL(KC_BTN1)`) still resolves; only the face of an unwrapped key changes.
- [ ] **Step 6:** Carry `badge` through `ResolvedKey` in `LayerResolver`; extend the `LayerResolverTests.layout()` helper with a `customKeycodes` parameter and add `profileDotIgnoresLayer` (dot unchanged on layers 0 and 3).
- [ ] **Step 7:** Update the golden list (`0x00A5`, `0x00D3`, `0x7E00–0x7E02`, `0x7E05–0x7E07`) and the fixture-layer-3 test; extend `Expected` with `badge`.
- [ ] **Step 8:** `swift build` (zero warnings) and `swift test`; commit `feat: legends for Bluetooth, power and mouse keys`.

---

## Task 2: Drawing — implements 2

**Covers:** 2.1, 2.2, 2.3
**Difficulty:** Normal
**Blocked by:** Task 1

Files: `Sources/CornixGhost/Icon.swift`, `KeyView.swift`, `Package.swift` not touched; a render helper test file `Tests/CornixGhostTests/KeyRenderTests.swift` (new).

- [ ] **Step 1:** Add `BluetoothGlyph: Shape` (rune: vertical stem, two diagonal arms each side, in unit space like `GhostShape`).
- [ ] **Step 2:** In `KeyView.face`, for `.bluetooth` draw the glyph stroked white at `0.34 * unit` tall (floor 11 pt), with a `Circle` overlay top-right (0.55 of the glyph height, dark ring, offset into the cap corner) filled by a fixed colour from `resolved.badge`, inside the dimming `.opacity` group so a fall-through key dims the dot too; other icons keep `Image(systemName:)`.
- [ ] **Step 3:** Add `KeyRenderTests` with an `ImageRenderer` helper behind `CORNIX_DUMP_KEYS=1` (like `dumpLegendTable`) that writes PNGs (to the temp directory) of the fixture keys at scales 0.6 and 1.0 (layer 3 for BT0–2, a layer with `Btn3`, layer 0 for `Power`) to a temp folder; view the PNGs; fix legibility and wrapping.
- [ ] **Step 4:** Check `footprint <pid>` under 30 MiB (record in `apply.md`) and no timers or animation were added; `swift build`, `swift test`; commit `feat: draw Bluetooth glyph with profile dot`.

---

## Task 3: Specs — implements 3

**Covers:** 3.1
**Difficulty:** Easy
**Blocked by:** Task 1

Files: `openspec/changes/bluetooth-device-icons/specs/keycode-legends/spec.md` (only if behaviour differs).

- [x] **Step 1:** Compare the delta spec with the shipped behaviour; correct the delta if it differs, then `openspec validate bluetooth-device-icons`.

---

## Task 4: Profile colour on the cap (apply iteration 2) — implements 4

**Covers:** 4.1, 4.2
**Difficulty:** Easy
**Blocked by:** Task 1, Task 2

Files: `Sources/CornixGhost/KeyView.swift`, `Tests/CornixGhostTests/KeyRenderTests.swift`.

- [x] **Step 1:** Update tests first: BT0–2 legends stay glyph + badge with no caption (existing tests); golden entries unchanged; `KeyRenderTests.profileColourReplacesLayerTint` (a `KeyView.tint(for:)` helper returns red for a BT1 key whatever `tintLayer`/`ownLayer`, and the layer colour for a key without badge).
- [x] **Step 2:** `KeyView`: add `static func tint(for: ResolvedKey) -> Color?` (badge colour, else layer tint); use it for cap fill and border; remove the dot overlay and its `Glyph` dot constants; keep the glyph.
- [x] **Step 3:** Render with `CORNIX_DUMP_KEYS=1` at 0.6 and 1.0, view the PNGs; `swift build`, `swift test`; commit `feat: tint Bluetooth keys by profile colour`.

---

## Scenario → test

- Basic and modified keys, Shifted symbols, Shift with another modifier, Layer keys carry a target, Layer key shows the layer name, Transparent and none, Custom keycode out of range, Tap and hold keys, Wrapped icon keys, Icon keys, Media and system keys, Unknown keycode, Layer key tint → existing tests, unchanged
- Custom keycode → `KeycodeLegendsTests.bluetoothProfilesHaveGlyphAndDot`
- Other Cornix custom keycodes → `KeycodeLegendsTests.cornixActionKeys`
- Lookup by name → `KeycodeLegendsTests.lookupIsByNameNotIndex`
- Multi-line short name → `KeycodeLegendsTests.unknownCustomNameKeepsShortName`
- Profile colour replaces layer tint → `LayerResolverTests.profileDotIgnoresLayer` and `KeyRenderTests.profileColourReplacesLayerTint`
- Power and mouse keys → `KeycodeLegendsTests.powerAndMouseKeys`
- Mouse key captions → `KeycodeLegendsTests.mouseCaptions`
- Layer 0 positions, Layer key tint → existing `KeycodeLegendsTests`
- Custom key on layer 3 → `KeycodeLegendsTests.fixtureCustomKeyOnLayerThree` (updated)
- Golden list covers the fixture → `KeycodeGoldenTests.everyFixtureKeycodeHasGoldenEntry` and `everyFixtureKeycodeMapsToItsGoldenLegend`
