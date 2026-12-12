# Verification Report

**Change**: `keycode-table-lighting`
**Verified at**: `2026-12-12`
**Iteration**: `1`
**Verifier**: parent session (fresh `openspec validate`, `swift build`, `swift test`; no child verifier)

---

## 1. Structural Validation (`openspec validate keycode-table-lighting`)

- [x] The command passes for this change

**Result**: "Change 'keycode-table-lighting' is valid". One warning: the ADDED requirement "Lighting keycode legends" is over 500 characters (same shape as the accepted PR 1 requirements; the normative golden table needs the text).

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked (6 of 6, 0 open; `grep -c '\[ \]'` = 0)

| Open task | Reason | Blocks archive? |
|---|---|---|
| — | — | — |

---

## 3. Requirement Evidence

| Requirement | Operation | Status | Evidence (file:line) or reason |
|---|---|---|---|
| Lighting keycode legends | ADDED | Pass | `Sources/CornixGhost/LegendTable.swift:11` (`rows = specialRows + magicRows + lightingRows`), `:36-40` (four `family` rows: `BL` 7, `RGB` 11, `RGB` presets 9, `RM` 13 = 40 codes); not destructive (`family` builds no destructive legend); codes between families have no row, so they stay hex (`KeycodeLegends.special`); `Tests/CornixGhostTests/LightingLegendTests.swift` golden equals the spec table |

---

## 4. Scenario Coverage

- [x] Every scenario maps to a test (8 of 8)
- [x] The project test command was run fresh in this step

| Scenario | Test |
|---|---|
| Backlight legends | `LightingLegendTests.backlight` (`:40`) |
| Underglow controls | `LightingLegendTests.underglowControls` (`:48`) |
| Underglow presets | `LightingLegendTests.underglowPresets` (`:55`) |
| RGB Matrix legends | `LightingLegendTests.rgbMatrix` (`:63`) |
| Every lighting code has its legend | `LightingLegendTests.allForty` (`:22`), `goldenLegends` (`:30`) |
| Codes between the families | `LightingLegendTests.betweenFamiliesAreFallback` (`:70`) |
| Lighting legends drawn whole | `LegendTableFitTests.lightingLegendsDrawnWhole` (`:46`); PNG dump `dumpLightingRow` (`:77`) viewed at 0.6 and 1.0 |
| Lighting codes leave the pending list | `EntropyKeycodeCoverageTests.noFallbackOutsidePending` (`:23`); `pendingCodes` (`:7-11`) now holds only the 22 specials codes |

**Fresh test run** (cwd `/Users/naicoi/Projects/oss/cornix-ghost.keycode-table-lighting`):
- `swift build`: exit 0, 0 `warning:` lines.
- `swift test`: exit 0, "Test run with 576 tests passed".
- `KeycodeGoldenTests` and `MagicLegendTests` are not in the diff (`git diff --stat aafc1e3 HEAD -- Sources Tests/.../KeycodeGoldenTests.swift Tests/.../MagicLegendTests.swift` lists only `LegendTable.swift`), and they pass.

---

## 5. Design and Contract Coherence (warning only)

| Entry | Result |
|---|---|
| `LegendTable.lightingRows` (new, private) | Matches: `LegendTable.swift:36`, `rows` at `:11` |
| `LegendTableFitTests.dumpRow` (new) | Matches: `LegendTableFitTests.swift:81`, `@MainActor private static func dumpRow(codes:folder:name:) throws` |
| Design: four `family` calls, no new helper | Matches |
| Design: fit test through `KeyView.legendFits`, scoped to the 40 lighting codes | Matches (`LegendTableFitTests.swift:46`) |
| Design: no `LegendFit`/`KeyView` change | Matches (source diff is `LegendTable.swift` only) |
| `apply.md` Contract deviations | none |

---

## 6. Clean Tree and Commit Range

- [x] `git status --porcelain` is empty
- **Commit range**: `aafc1e3..f33b574` (implementation `b79eea0`, `e5621b7`; ticks `cad9476`, `e63184b`; receipt `f33b574`)

---

## Issues

**CRITICAL**: none.

**WARNING**: none.

**SUGGESTION**
- Magic legends `Undo`, `Hand`, `L⌥⌘`, `R⌃⌘` and `EEPR` measure 0.3-0.5 pt over the conservative 96 % fit margin at scale 0.6 although their PNGs show them whole (recorded in design.md). Re-check them with the same fit test in a follow-up and widen the margin or shorten them.
- The worktree is based on `change/issue-31` (PR #45 is open): rebase on `main` after #45 merges, before finalize.

---

## Overall Decision

**PASS**
