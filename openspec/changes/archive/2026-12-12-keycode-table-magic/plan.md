# Data-driven keycode table and magic legends Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Replace the special-code `switch` cases with a row table and give the 35 magic keycodes `0x7000-0x7022` readable legends.

**Architecture:** `LegendTable` holds `(range, builder)` rows and a lookup; `KeycodeLegends.legend(for:custom:)` consults it in its `default` branch before the hex fallback. Magic rows come from family helpers.

**Tech Stack:** Swift 5, Swift Testing, SwiftPM, no dependencies.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `LegendTable` | new | `enum LegendTable { static func legend(for code: UInt16) -> Legend? ; static let rows: [Row] }` with `struct Row { let range: ClosedRange<UInt16>; let make: (UInt16) -> Legend }`; internal | no |
| `KeycodeLegends.legend(for:custom:)` | modified | same signature; `default` branch returns `LegendTable.legend(for:)` for codes in `0x7000-0x7FFF`, else `hex(code)` | no |
| `spike/fixtures/entropy-keycodes.csv` | new | test fixture loaded by `Fixtures.swift`, lines `0xCODE,QMK_NAME`, 310 distinct codes, header-free | no |

---

## Task 1: Legend table and delegation — implements 1

**Covers:** 1.1, 1.2, 1.3
**Difficulty:** Normal
**Blocked by:** none

Files: create `Sources/CornixGhost/LegendTable.swift`, `Tests/CornixGhostTests/LegendTableTests.swift`; modify `Sources/CornixGhost/KeycodeLegends.swift`.

- [ ] **Step 1:** Write `LegendTableTests` (also: rows do not overlap, `Boot`/`EEPR` are not fallback, no table text contains `Win`, `0x52A0` is not claimed by the table): `0x7C00` gives `Boot` destructive, `0x7C03` gives `EEPR` destructive, `0x7F00` gives hex fallback, `0x7700` gives `M0`, `0x7E08` gives hex with the fixture customs. Run `swift test --filter LegendTableTests`; expect failure to compile.
- [ ] **Step 2:** Create `LegendTable` with `Row`, `rows` holding the `Boot` and `EEPR` rows, and `legend(for:)` (first row whose range contains the code).
- [ ] **Step 3:** In `KeycodeLegends`, delete the `0x7C00` and `0x7C03` cases and make `default` return the table legend for codes in `0x7000-0x7FFF` and hex otherwise.
- [ ] **Step 4:** Run `swift test`; the existing legend and golden tests must still pass.
- [ ] **Step 5:** Commit `refactor(keycode-legends): data-driven special keycode table (#31)`.

---

## Task 2: Magic keycode rows — implements 2

**Covers:** 2.1, 2.2
**Difficulty:** Normal
**Blocked by:** Task 1

Files: modify `Sources/CornixGhost/LegendTable.swift`; create `Tests/CornixGhostTests/MagicLegendTests.swift`.

- [ ] **Step 1:** Write `MagicLegendTests` with a golden array of 35 `(code, face, caption)` entries copied from the spec (QMK order: `0x7005` swap L, `0x7006` unswap L, `0x7007` swap R, `0x7008` unswap R; `0x7003` off, `0x7004` on; `0x7009` on, `0x700A` off), asserting each is non-fallback and non-destructive and that `0x7023` is a fallback. Run; expect failures.
- [ ] **Step 2:** Add helper `family(base:face:captions:)` producing one row per caption at consecutive codes, and add the 14 families of the spec.
- [ ] **Step 3:** Run `swift test --filter MagicLegendTests`; expect pass.
- [ ] **Step 4:** Commit `feat(keycode-legends): legends for QMK magic keycodes (#31)`.

---

## Task 3: Entropy coverage and fit — implements 3

**Covers:** 3.1, 3.2, 3.3
**Difficulty:** Normal
**Blocked by:** Task 2

Files: create `Tests/CornixGhostTests/EntropyKeycodeCoverageTests.swift`, `spike/fixtures/entropy-keycodes.csv`; modify `Tests/CornixGhostTests/ComposedLegendFitTests.swift` (or add `LegendTableFitTests.swift`), `Tests/CornixGhostTests/Fixtures.swift` (CSV loader).

- [ ] **Step 1:** Build the CSV of 310 `code,QMK name` lines from the QMK keycode list (`vial-kb/vial-qmk` `quantum/keycodes.h`), counting ranges from the issue; facts only, no Entropy labels or code. Extend `Fixtures.swift` with a loader that reads `spike/fixtures` like the existing fixtures. If the count is not 310, stop and report to the user; do not change the number silently.
- [ ] **Step 2:** Write the coverage test: 310 distinct codes; every code resolves non-fallback unless in `pendingRanges` (lighting `0x7800-0x784C`, specials `0x7C01-0x7C7B` except `0x7C03` (every special code not yet in the table), dynamic `TD` `0x5700-0x57FF`, `PDF` `0x52E0-0x52FF`, `LM` `0x5000-0x51FF`, one-shot `0x52A0-0x52BF` as they resolve today); also fail if a pending code already resolves non-fallback. Declare `pendingCodes` as a literal set computed from the fixture codes that actually resolve to hex after Task 2 (note that `0x52A0-0x52BF` operands are claimed today by the layer-key resolver, so only the operands that really fall back, such as `0x52B0`, belong in the list).
- [ ] **Step 3:** Add `LegendTableFitTests` that enumerates `LegendTable.rows` (each range's codes) and checks every legend (face at `0.26 * unit`, caption at `0.15 * unit`, at most 4 characters per line, width at most `0.82 * unit`) at scales 0.6 and 1.0.
- [ ] **Step 4:** Run `swift build` (zero warnings) and `swift test`; confirm the fixture goldens did not change. Render the 35 magic legends as a synthetic row at scales 0.6 and 1.0 (the fixture keymap has no magic codes) and the fixture layers for the unchanged goldens, as in earlier legend changes.
- [ ] **Step 5:** Commit `test(keycode-legends): Entropy keycode coverage and fit (#31)`.

---

## Scenario → test

- One row per code → `LegendTableTests.rowGivesLegend`
- Code without a row → `LegendTableTests.noRowFallsBackToHex`
- Existing special codes unchanged → `LegendTableTests.bootAndEepromUnchanged`
- Macro and custom ranges not shadowed → `LegendTableTests.macroAndCustomNotShadowed`
- Entropy keycode coverage → `EntropyKeycodeCoverageTests.noFallbackOutsidePending`
- Special legends fit the cap → fit test over table legends at 0.6 and 1.0
- Swap, undo and toggle captions → `MagicLegendTests.golden`
- On and off captions → `MagicLegendTests.golden`
- Left and right variants → `MagicLegendTests.golden`
- EE_HANDS → `MagicLegendTests.golden`
- Every magic code has its legend → `MagicLegendTests.allThirtyFive`
- First code after the magic range → `MagicLegendTests.afterRangeIsFallback`
