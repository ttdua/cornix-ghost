# Verification Report

**Change**: `legend-legibility`
**Verified at**: `2026-12-12 09:45`
**Iteration**: `1`
**Verifier**: parent agent (inline checks in the worktree; per-task and whole-branch reviews were done during apply)

---

## 1. Structural Validation (`openspec validate legend-legibility`)

- [x] The command passes for this change

```text
Change 'legend-legibility' is valid
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked: 5 of 5, 0 open

| Open task | Reason | Blocks archive? |
|---|---|---|
| none | | |

---

## 3. Requirement Evidence

| Requirement | Operation | Status | Evidence |
|---|---|---|---|
| Legend legibility | ADDED | Pass | `LegendFit.swift:13` floor 6, `:25-26` base and lowest, `:24-35` order full, shrink, short form, truncate; `KeyView.swift:89-99` face, fallback hex and caption through `LegendFit`; no `minimumScaleFactor` left in `KeyView.swift`; no timer added |
| Per-line legend sizing | ADDED | Pass | `LegendFit.swift:39` `lines`, `KeyView.swift:94` and `:120` one `Text` per line in `VStack(spacing: 0)` |
| Dimmed legend opacity | ADDED | Pass | `KeyView.swift:76-79` `dimmedFaceOpacity = 0.5`, `:192` applied to face and caption group; cap fill unchanged |

---

## 4. Scenario Coverage

**Test command**: `swift test` (fresh, in the worktree)
**Result**: exit 0, 544 tests passed; `swift build`: 0 warnings

| Scenario | Test |
|---|---|
| Floor at small scale | `LegendFitTests.floorAtSmallScale` |
| Fits unchanged | `LegendFitTests.fitsAtBase` |
| Short form | `LegendFitTests.shortFormWhenOverflowing` |
| Truncation | `LegendFitTests.truncatesWithoutShortForm` |
| Per-line sizing | `LegendFitTests.perLineSizing` |
| Fallback hex face | `KeyRenderTests.fallbackHexFloor` |
| Dimmed opacity | `KeyRenderTests.dimmedOpacity` (asserts the constant and `faceOpacity(for:)`, not rendered pixels) |
| Fixture legibility | `KeyRenderTests.fixtureLegibility` (all layers, scales 0.6 and 1.0) |

---

## 5. Design and Contract Coherence (warning only)

Contracts in `plan.md`, compared read-only with the code:

| Contract | Result |
|---|---|
| `LegendFit.Result`, `fit`, `lines`, `floor` | Matches (`LegendFit.swift:5,24,39,13`); `Result` also conforms to `Equatable` |
| `LegendAbbreviations.short(for:)` | Matches (`LegendAbbreviations.swift:16`) |
| `KeyView.dimmedFaceOpacity` | Matches (`KeyView.swift:76`) |

Contract deviations in `apply.md`: none recorded. Decisions in `design.md` match the code, with one refinement: the shrink uses bisection (design said a measured fit), recorded as a ruling in `apply.md`.

**Drift warnings** (non-blocking):

- `KeyView.legendFits`, `KeyView.LegendFits` and `KeyView.faceOpacity(for:)` are internal helpers added beyond the plan's Contracts (not public).
- Design risk "two lines plus caption may exceed key height" has no height test; no fixture key combines them.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --short` empty before this file)

**Commit range**: `adce15c..fab1db2`

---

## Overall Decision

- [x] PASS_WITH_WARNINGS: proceed, noting: see Issues

### Issues

**CRITICAL**: none.

**WARNING**
- `dimmedOpacity` does not check the rendered pixels, only the helper the body uses. Recommendation: accept; the `dumpKeys` PNGs of layers 3 and 4 were inspected during apply.
- Acceptance asks for screenshots of dimmed legends on layers 3 and 4. They were inspected by the implementer, not re-checked in this run. Recommendation: not verified here; run `CORNIX_DUMP_KEYS=1 swift test --filter dumpKeys` and look at `L3-dimmed-*` and `L4-dimmed-*` if you want a human check.

**SUGGESTION**
- Add a height check for 2 lines plus caption at unit 20 to `fixtureLegibility`.
- The five chord legends (`⇧⌘4`, `⇧⌘5`, `⇧⌥←`, `⇧⌥→`, `⌃⌘␣`) truncate at scale 0.6. `composed-modifier-legends` removes this once merged; `fixtureLegibility` pins the current set and will need to change then (expect an empty set).

**Next step**: run `/opsx-continue` in this worktree to create the finalize artifact, then `/opsx-archive`.

---

## Addendum after merging origin/main

`origin/main` (#41, #42) was merged at `4dff8d6`; `ebff480` updates `fixtureLegibility`. Fresh run in the worktree: `swift build` 0 warnings, `swift test` 552 passed, exit 0. The five chord legends no longer truncate (#42); `Home`, `PgUp` and `PgDn` truncate at scale 0.6 and are pinned by the test. Outcome unchanged: PASS_WITH_WARNINGS. Follow-up: issue #43.
