# Special and dynamic keycode legends Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Give the 22 QMK special keycodes `0x7C02-0x7C7B` and the `TD`, `PDF` and `LM` families an icon-plus-caption legend instead of hex.

**Architecture:** New rows and generated rows in `LegendTable`; `KeycodeLegends.Range.special` widens to `0x5000-0x7FFF` (earlier resolvers still run first). 14 new `KeyIcon` cases drawn through `KeyIconSymbol`, a new `LayerOp.lm`, and a one-line change in `LayerResolver` so an `lm` key keeps its modifier caption.

**Tech Stack:** Swift 5, Swift Testing, SwiftUI `ImageRenderer` for PNG checks, SwiftPM, no dependencies.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `KeyIcon` | modified | adds cases `debug, make, autoShift, combo, record, stopCircle, playCircle, capsWord, repeatKey, layerLock, keyLock, tapDance, pin, layerMods`, each with a `label` | no |
| `KeyIconSymbol.name(for:)` | modified | new cases map to `ladybug`, `hammer`, `textformat.size`, `square.on.square`, `record.circle`, `stop.circle`, `play.circle`, `textformat.abc`, `repeat`, `lock`, `lock.fill`, `hand.tap`, `pin`, `square.stack.3d.up` | no |
| `LayerOp` | modified | adds case `lm` | no |
| `LayerResolver.resolve` | modified | same signature; `namesLayer` is false for `.mo` and `.lm` | no |
| `KeycodeLegends.Range.special` | modified | `0x5000...0x7FFF` (was `0x7000...0x7FFF`) | no |
| `LegendTable.rows` | modified | adds 22 single-code rows and three generated rows: `TD` `0x5700...0x57FF`, `PDF` `0x52E0...0x52FF`, `LM` `0x5000...0x51FF`; `Row` and `legend(for:)` unchanged | no |
| `EntropyKeycodeCoverageTests.pendingCodes` | modified | loses `0x7C02…0x7C7B` entries | no |

---

## Task 1: Icons and layer operation — implements 1

**Covers:** 1.1, 1.2
**Difficulty:** Normal
**Blocked by:** none

Files: modify `Sources/CornixGhost/KeycodeLegends.swift` (`KeyIcon`, `LayerOp`), `Sources/CornixGhost/KeyIconSymbol.swift`, `Sources/CornixGhost/LayerResolver.swift`; modify `Tests/CornixGhostTests/LayerResolverTests.swift` (existing icon test at line ~94 shows the pattern).

- [ ] **Step 1:** Write a failing test in `LayerResolverTests`: every new `KeyIcon` case has a non-nil `KeyIconSymbol.name` and `NSImage(systemSymbolName:accessibilityDescription:) != nil`. The `LM` caption test needs the `LM` rows and moves to Task 3, so Task 1 ends green.
- [ ] **Step 2:** Add the 14 `KeyIcon` cases and their `label` strings (`Debug`, `Make`, `Auto-shift`, `Combos`, `Record`, `Stop`, `Play`, `Caps Word`, `Repeat`, `Layer Lock`, `Key Lock`, `Tap Dance`, `Pin`, `Layer Mods`); add `LayerOp.lm`; add the SF Symbol names from Contracts to `KeyIconSymbol`.
- [ ] **Step 3:** In `LayerResolver`, change the rule to `let namesLayer = legend.layerOp != nil && legend.layerOp != .mo && legend.layerOp != .lm`.
- [ ] **Step 4:** Run `swift build` (zero warnings) and `swift test --filter LayerResolverTests`; the symbol test passes, the existing tests still pass.
- [ ] **Step 5:** Commit `feat(keycode-legends): icons and LM layer operation for special keys (#31)`.

---

## Task 2: Special keycode rows — implements 2

**Covers:** 2.1, 2.2
**Difficulty:** Normal
**Blocked by:** Task 1

Files: modify `Sources/CornixGhost/LegendTable.swift`; create `Tests/CornixGhostTests/SpecialLegendTests.swift`.

- [ ] **Step 1:** Write `SpecialLegendTests.golden`: an array of `(code, face, caption)` where face is `Legend.Face`, for all 22 codes of the spec (`0x7C02 .icon(.debug) "Dbg"`, `0x7C14 .icon(.make) "Make"`, `0x7C15 .icon(.autoShift) "Auto"`, `0x7C16 .icon(.escape) "`"`, `0x7C18 .text("(") "⌃"`, `0x7C19 .text(")") "R⌃"`, `0x7C1A "(" "⇧"`, `0x7C1B ")" "R⇧"`, `0x7C1C "(" "⌥"`, `0x7C1D ")" "R⌥"`, `0x7C1E .icon(.enter) "R⇧"`, `0x7C52 .icon(.combo) "Cmb"`, `0x7C53 .icon(.record) "1"`, `0x7C54 .icon(.record) "2"`, `0x7C55 .icon(.stopCircle) "Stop"`, `0x7C56 .icon(.playCircle) "1"`, `0x7C57 .icon(.playCircle) "2"`, `0x7C59 .icon(.keyLock) "Key"`, `0x7C73 .icon(.capsWord) "Cap"`, `0x7C79 .icon(.repeatKey) "Rpt"`, `0x7C7A .icon(.repeatKey) "Alt"`, `0x7C7B .icon(.layerLock) "Lyr"`); assert `legend == Legend(face:, caption:)` through `KeycodeLegends.legend(for:custom: [])`, so non-fallback and non-destructive are implied. Add a test that `0x7C00` and `0x7C03` are unchanged. Run; expect failure.
- [ ] **Step 2:** In `LegendTable`, add `private static let toolRows: [Row]` built with a helper `single(_ code: UInt16, _ legend: Legend) -> Row` (`Row(range: code...code) { _ in legend }`), and set `rows = specialRows + magicRows + toolRows`. Use `.text` for the brackets and `Legend(face: .icon(.record), caption: "1")` style for the rest.
- [ ] **Step 3:** Run `swift test --filter SpecialLegendTests` and `swift test --filter LegendTableTests`; expect pass.
- [ ] **Step 4:** Commit `feat(keycode-legends): legends for QMK special keycodes (#31)`.

---

## Task 3: Dynamic families and gate — implements 3

**Covers:** 3.1, 3.2
**Difficulty:** Hard
**Blocked by:** Task 1

Files: modify `Sources/CornixGhost/LegendTable.swift` and `Sources/CornixGhost/KeycodeLegends.swift` (`Range.special`; update the stale `0x7000-0x7FFF` doc comments on both), `Tests/CornixGhostTests/LayerResolverTests.swift`, `Tests/CornixGhostTests/KeycodeLegendsTests.swift`; create `Tests/CornixGhostTests/DynamicLegendTests.swift`. Tasks 2 and 3 both edit `LegendTable.rows`, so they run in order, not in parallel.

Interfaces: `Range.special`, `LegendTable.rows`, `LayerOp.lm`, `KeyIcon.tapDance/pin/layerMods` as in Contracts.

- [ ] **Step 1:** Add `LayerResolverTests.lmKeepsModifierCaption` (layout via the existing `LayerResolverTests.layout(_:)` helper with `0x5042`, `layerName` returning `Nav`: resolved caption is `⇧`; with `0x52E2` it is `Nav`). In `KeycodeLegendsTests.unknownKeycodeIsFlaggedHex` replace the `0x5000` line by `0x5300` (`0x5000` is now `LM(0)` with no caption); keep `0x52A0` and `0x52B0`. Write `DynamicLegendTests` (it reuses `LayerResolverTests.layout(_:)` for resolver checks): `TD` `0x5700 → .icon(.tapDance) "TD0"`, `0x5763 → "99"`, `0x5764 → "100"`, `0x57FF → "255"`; `PDF` `0x52E2 → .icon(.pin), layerOp .df, targetLayer 2, caption nil`, resolved caption `Nav` through `LayerResolver` with a layer-2 name `Nav`; `LM` `0x5042 → .icon(.layerMods), caption "⇧", targetLayer 2, layerOp .lm`, `0x5031 → "R⌃"` layer 1, `0x5060 → caption nil` layer 3, resolved caption of `0x5042` stays `⇧`; gate: `0x5700`, `0x52E0` and `0x5000` have table legends, `0x5300` and `0x5800` are fallback hex, `0x5221` is still `MO` with target 1, `0x52A2` and `0x52B2` still the Shift icon (`0x52B2` with caption `R`), `0x52A0` still hex; `LM` with mods 0 (`0x5060`) is the layered icon with no caption; rows overlap: no two `LegendTable.rows` ranges intersect, and no row intersects `0x0000...0x4FFF`, `KeycodeLegends.Range.layerKeys`, `macro` or `kb`. Run; expect failure.
- [ ] **Step 2:** Add the three generated rows in a `dynamicRows` array: `TD` with `let n = Int(code - 0x5700)` and caption `n < 10 ? "TD\(n)" : "\(n)"`; `PDF` with `Legend(face: .icon(.pin), targetLayer: Int(code - 0x52E0), layerOp: .df)`; `LM` with `layer = Int((code - 0x5000) >> 5)`, `mods = code & 0x1F`, caption `KeycodeTables.modifiers(mods)`, `layerOp: .lm`, face `.icon(.layerMods)`. Append to `rows`.
- [ ] **Step 3:** Set `Range.special` to `0x5000...0x7FFF`. The `default` branch is the only user, so earlier cases still win.
- [ ] **Step 4:** Run `swift test`; all existing goldens (137) and the new tests pass, `LayerResolverTests.lmKeepsModifierCaption` (added in Step 1) passes.
- [ ] **Step 5:** Commit `feat(keycode-legends): TD, PDF and LM legends and wider gate (#31)`.

---

## Task 4: Coverage, fit and render — implements 4

**Covers:** 4.1, 4.2, 4.3, 4.4
**Difficulty:** Normal
**Blocked by:** Task 2, Task 3

Files: modify `Tests/CornixGhostTests/EntropyKeycodeCoverageTests.swift`, `Tests/CornixGhostTests/LegendTableFitTests.swift`; may adjust `Sources/CornixGhost/LegendTable.swift` or `KeyIconSymbol.swift` after the render check.

- [ ] **Step 1:** In `EntropyKeycodeCoverageTests`, delete the "Remaining specials" group from `pendingCodes` (and the lighting group too if #46 has merged by then; check `git log origin/main` after a rebase). Run `swift test --filter EntropyKeycodeCoverageTests`; expect pass, and the comment above the set names only lighting.
- [ ] **Step 2:** In `LegendTableFitTests`, change `tableLegendsFitTheCap` so a caption of a code in `0x5000...0x51FF` skips the 4-character check but keeps the width check; `codes.count >= 37` stays. Measure every `LM` modifier value through the real `LegendFit` path: one modifier never truncates; three or more glyphs truncate at scale 0.6 and `R⇧⌃⌥⌘` also at 1.0; this is the accepted exception, so the tests assert the measured truth and none claims the widest caption fits. `Make` (`0x7C14`) is borderline at 0.6 (truncated by the real path there, whole at 1.0); it is covered by a narrow guard test.
- [ ] **Step 3:** Add `dumpSpecialRow` beside `dumpMagicRow` (same `CORNIX_DUMP_KEYS=1` gate) that renders all 22 specials, `TD(0)`, `TD(99)`, `TD(100)`, `PDF(2)` and three `LM` keys with `KeyView` at scales 0.6 and 1.0 to `/tmp/special-legends`, using the `ResolvedKey` icon path so the icons draw. Run `CORNIX_DUMP_KEYS=1 swift test --filter dumpSpecialRow`, open both PNGs with `read`, and check each legend for truncation, an icon that reads as another, and `lock` versus `lock.fill` and the three circles at 0.6. Swap a symbol or caption where two keys cannot be told apart; change the golden in `SpecialLegendTests` and the spec scenario in the same commit when you do.
- [ ] **Step 4:** Run `swift build` (zero warnings) and `swift test`; confirm `KeycodeGoldenTests` (137 fixture codes) is unchanged.
- [ ] **Step 5:** Commit `test(keycode-legends): coverage, fit and render for special legends (#31)`.

---

## Scenario → test

- One row per code → `LegendTableTests.rowGivesLegend`
- Code without a row → `LegendTableTests.noRowFallsBackToHex`
- Existing special codes unchanged → `LegendTableTests.bootAndEepromUnchangedThroughKeycodeLegends`, `SpecialLegendTests.existingSpecialsUnchanged`
- Macro and custom ranges not shadowed → `LegendTableTests.macroAndCustomNotShadowed`
- Entropy keycode coverage → `EntropyKeycodeCoverageTests.noFallbackOutsidePending`
- Special legends fit the cap → `LegendTableFitTests.tableLegendsFitTheCap`
- Gate widened without shadowing → `DynamicLegendTests.gateWidened`
- Debug, build and toggle keys → `SpecialLegendTests.golden`
- Space-cadet keys → `SpecialLegendTests.golden`
- Dynamic macro keys → `SpecialLegendTests.golden`
- Caps Word, repeat and layer lock → `SpecialLegendTests.golden`
- Tap dance slots → `DynamicLegendTests.tapDance`
- Persistent default layer → `DynamicLegendTests.persistentDefaultLayer`
- Layer with modifiers → `DynamicLegendTests.layerMods` and `LayerResolverTests.lmKeepsModifierCaption`
- One-shot mods unchanged → `DynamicLegendTests.gateWidened`
- No fixture code of the specials falls back → `EntropyKeycodeCoverageTests.noFallbackOutsidePending` and `SpecialLegendTests.golden`
- New legends fit the cap → `LegendTableFitTests.tableLegendsFitTheCap` plus the PNG check of `dumpSpecialRow`
