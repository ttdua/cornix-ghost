# Legend legibility Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Keep every key legend at or above 6 pt, readable when dimmed, and unclipped at scales 0.6 and 1.0.

**Architecture:** A pure `LegendFit` computes text and size per line; `KeyView` renders its result. Short forms live in a separate table, leaving `Legend` and `ResolvedKey` unchanged.

**Tech Stack:** Swift 5, SwiftUI, AppKit (`NSFont` measurement), Swift Testing.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `LegendFit.Result` | new | `struct { text: String; size: CGFloat; truncated: Bool }` | no |
| `LegendFit.fit(_:width:base:)` | new | `static func fit(_ text: String, width: CGFloat, base: CGFloat) -> Result`; floor 6, lowest `max(6, 0.7*base)`, one line | no |
| `LegendFit.lines(_:width:base:)` | new | `static func lines(_ text: String, width: CGFloat, base: CGFloat) -> [Result]`; fits each `\n` line | no |
| `LegendFit.floor` | new | `static let floor: CGFloat = 6` | no |
| `LegendAbbreviations.short(for:)` | new | `static func short(for text: String) -> String?` | no |
| `KeyView.dimmedFaceOpacity` | new | `static let dimmedFaceOpacity = 0.5` | no |

---

## Task 1: Fitting helper — implements 1

**Covers:** 1.1, 1.2
**Difficulty:** Normal
**Blocked by:** none

Files: create `Sources/CornixGhost/LegendFit.swift`, `Sources/CornixGhost/LegendAbbreviations.swift`, `Tests/CornixGhostTests/LegendFitTests.swift`.

- [ ] **Step 1:** Write failing tests: fits at base; shrink stops at lowest; short form chosen; truncation; per-line; floor 6 at base 5.2.
- [ ] **Step 2:** Implement `LegendFit` with `NSFont.systemFont(ofSize:weight:.medium)` rounded design measurement and a 4 % width margin.
- [ ] **Step 3:** Measure the fixture's text legends at unit 20 (scale 0.6), list those that overflow, add their short forms to `LegendAbbreviations`.
- [ ] **Step 4:** `swift test --filter LegendFitTests`, commit.

---

## Task 2: KeyView integration — implements 2

**Covers:** 2.1, 2.2, 2.3
**Difficulty:** Normal
**Blocked by:** Task 1

Files: modify `Sources/CornixGhost/KeyView.swift`; modify `Tests/CornixGhostTests/KeyRenderTests.swift`.

- [ ] **Step 1:** Write a failing test resolving every key of every fixture layer at scales 0.6 and 1.0 and asserting each fitted size is at least 6 and no result is clipped.
- [ ] **Step 2:** Replace `minimumScaleFactor` in `face` and the caption with `LegendFit` output: available width `key.w*unit - 0.18*unit`, base `max(0.26*unit, 6)` (hex `max(0.17*unit, 6)`, caption `max(0.15*unit, 6)`), one `Text` per line in a zero-spacing VStack, `.lineLimit(1)` and `.truncationMode(.tail)`.
- [ ] **Step 3:** Change the dimmed opacity from 0.4 to `dimmedFaceOpacity` (0.5) and add the opacity test.
- [ ] **Step 4:** Run `CORNIX_DUMP_KEYS=1 swift test --filter dumpKeys`, inspect layer 3 and 4 PNGs at both scales.
- [ ] **Step 5:** `swift build` (zero warnings), `swift test`, commit.

---

## Scenario → test

- Floor at small scale → `LegendFitTests.floorAtSmallScale`
- Fits unchanged → `LegendFitTests.fitsAtBase`
- Short form → `LegendFitTests.shortFormWhenOverflowing`
- Truncation → `LegendFitTests.truncatesWithoutShortForm`
- Per-line sizing → `LegendFitTests.perLineSizing`
- Fallback hex face → `KeyRenderTests.fallbackHexFloor`
- Dimmed opacity → `KeyRenderTests.dimmedOpacity`
- Fixture legibility → `KeyRenderTests.fixtureLegibility`
