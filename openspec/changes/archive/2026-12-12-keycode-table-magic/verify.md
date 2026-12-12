# Verification Report

**Change**: `keycode-table-magic`
**Verified at**: `2026-12-12 13:41`
**Iteration**: `1`
**Verifier**: parent session (fresh `swift build`/`swift test`) plus `superspec.verifier` (independent evidence, agent cca07939)

---

## 1. Structural Validation (`openspec validate keycode-table-magic`)

- [x] The command passes for this change

**Result**: exit 0, "Change 'keycode-table-magic' is valid". Two warnings: the ADDED requirements "Table-driven special keycode legends" and "Magic keycode legends" are over 500 characters.

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked (8 of 8)

| Open task | Reason | Blocks archive? |
|---|---|---|
| — | — | — |

---

## 3. Requirement Evidence

| Requirement | Operation | Status | Evidence (file:line) or reason |
|---|---|---|---|
| Table-driven special keycode legends | ADDED | Pass | `LegendTable.swift:11` (rows), `:13-15` (Boot/EEPR), `:44` (`legend(for:)`); `KeycodeLegends.swift:85` (`Range.special`), `:118`, `:141-143` (delegation, then hex); fixture `spike/fixtures/entropy-keycodes.csv` (310 distinct lines); `EntropyKeycodeCoverageTests.swift:7,31` |
| Magic keycode legends | ADDED | Pass | `LegendTable.swift:19-33`: 14 families, 35 codes, equal row by row to the golden table of the spec and `MagicLegendTests.golden`; none destructive |

---

## 4. Scenario Coverage

- [x] Every scenario maps to a test (12 of 12)
- [x] The project test command was run fresh in this step

**Test command**: `swift build` then `swift test` in the worktree (run by parent and by the verifier)
**Result**: build 0 warnings; 567 passed, 0 failed, exit 0

| Scenario | Test |
|---|---|
| One row per code | `LegendTableTests.rowGivesLegend` |
| Code without a row | `LegendTableTests.noRowFallsBackToHex` |
| Existing special codes unchanged | `LegendTableTests.bootAndEepromAreRows`, `bootAndEepromUnchangedThroughKeycodeLegends` |
| Macro and custom ranges not shadowed | `LegendTableTests.macroAndCustomNotShadowed` |
| Entropy keycode coverage | `EntropyKeycodeCoverageTests.noFallbackOutsidePending`, `fixtureHasThreeHundredTenDistinctCodes` |
| Special legends fit the cap | `LegendTableFitTests.tableLegendsFitTheCap` |
| Swap, undo and toggle captions; On and off captions; Left and right variants; EE_HANDS; Every magic code has its legend | `MagicLegendTests.golden`, `allThirtyFive` |
| First code after the magic range | `MagicLegendTests.afterRangeIsFallback` |

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code
- [x] Contracts in plan.md, with the deviations of apply.md, match the code

Contracts: `LegendTable` (matches: internal `Row{range, make}`, `rows`, `legend(for:)`), `KeycodeLegends.legend(for:custom:)` (same signature, `default` delegates in `0x7000-0x7FFF`), `entropy-keycodes.csv` (310 header-free `code,NAME` lines). Deviations recorded in apply.md (`Range.special`, magic legend text, fallback count 62) match the code and the spec.

**Drift warnings** (non-blocking):

- design.md still said 99 fallbacks; fixed in this run (now 62, with the breakdown).

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (before this receipt)

**Commit range**: `bbec47d..99de82d`

---

## Overall Decision

- [x] PASS_WITH_WARNINGS: proceed, noting: the fit test measures width with `NSFont` and cannot see SwiftUI truncation (the 0.6 render check found and fixed it, so keep that render check for PR 2 and 3); both ADDED requirements exceed the 500-character validator warning; `plan.md` step boxes are not ticked (`tasks.md` is the status source).

**Next step**: run `/opsx-continue` with the worktree as working directory to create the finalize artifact, then `/opsx-archive`.
