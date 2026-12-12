# Verification Report

**Change**: `keycode-table-specials`
**Verified at**: `2026-12-12 17:40`
**Iteration**: `1`
**Verifier**: parent session (checks 1, 2, 6 and the fresh test run) plus agent `superspec.verifier` (checks 3, 4, 5, read-only; its evidence was inspected and spot-checked by the parent)

---

## 1. Structural Validation (`openspec validate keycode-table-specials`)

- [x] The command passes for this change

**Result**:

```text
Change 'keycode-table-specials' is valid   (exit 0)
⚠ [WARNING] keycode-legends/spec.md: ADDED "Special and dynamic keycode legends": Requirement text is very long (>500 characters).
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked (10 of 10; `grep -c '^- \[x\]'` = 10, open = 0; `openspec instructions apply` reports total 10, complete 10, remaining 0)

| Open task | Reason | Blocks archive? |
|---|---|---|
| none | n/a | no |

---

## 3. Requirement Evidence

- [x] ADDED / MODIFIED: implementation evidence (file / line)
- [x] REMOVED: not applicable (no removed requirement)
- [x] RENAMED: not applicable (no renamed requirement)

| Requirement | Operation | Status | Evidence (file:line) |
|---|---|---|---|
| Table-driven special keycode legends (gate `0x5000-0x7FFF`, `TD`/`PDF`/`LM` served by the table, earlier resolvers first, pending list without `0x7C02-0x7C7B`) | MODIFIED | Pass | `Sources/CornixGhost/KeycodeLegends.swift:101` (`Range.special`), `:125-134` (earlier cases then `default: special`), `:157-160`; `Tests/CornixGhostTests/EntropyKeycodeCoverageTests.swift:7-16` (lighting only) |
| Special and dynamic keycode legends: 22 codes | ADDED | Pass | `Sources/CornixGhost/LegendTable.swift:33-54` (faces and captions as specified; no `isDestructive`) |
| Same: `TD(n)` | ADDED | Pass | `LegendTable.swift:18-21` (`TDn` below 10, bare number from 10) |
| Same: `PDF(n)` | ADDED | Pass | `LegendTable.swift:22-24` (pin icon, `.df`, target `code - 0x52E0`); resolver caption `LayerResolver.swift:38` |
| Same: `LM(layer,mods)`, mods 0 without caption, modifier caption kept, layer tint | ADDED | Pass | `LegendTable.swift:25-27`; `KeycodeTables.swift:29-34`; `LayerResolver.swift:38-40` |
| Same: one-shot `0x52A1-0x52BF` kept, `0x52A0` hex, `Boot`/`EEPR` unchanged | ADDED | Pass | `KeycodeLegends.swift:130` (layer-key case first); `LegendTable.swift:63-64` |

---

## 4. Scenario Coverage

- [x] Every scenario maps to a test (17 of 17)
- [x] The project test command was run fresh in this step

**Test command**: `swift test` in the worktree (also `swift build`: exit 0, 0 warnings)
**Result**: exit 0, `Test run with 584 tests passed`, 0 issues recorded. The verifier's focused run (`--filter "SpecialLegendTests|DynamicLegendTests|LegendTableTests|LegendTableFitTests|EntropyKeycodeCoverageTests|LayerResolverTests"`): exit 0, 51 tests passed.

| Scenario | Test |
|---|---|
| One row per code | `LegendTableTests.rowGivesLegend` |
| Code without a row | `LegendTableTests.noRowFallsBackToHex` |
| Existing special codes unchanged | `LegendTableTests.bootAndEepromUnchangedThroughKeycodeLegends`, `SpecialLegendTests.existingSpecialsUnchanged` |
| Macro and custom ranges not shadowed | `LegendTableTests.macroAndCustomNotShadowed` |
| Entropy keycode coverage | `EntropyKeycodeCoverageTests` (count and `noFallbackOutsidePending`) |
| Special legends fit the cap | `LegendTableFitTests.tableLegendsFitTheCap` |
| Gate widened without shadowing | `DynamicLegendTests.gateWidened` |
| Debug, build and toggle keys; Space-cadet keys; Dynamic macro keys; Caps Word, repeat and layer lock | `SpecialLegendTests.golden` |
| Tap dance slots | `DynamicLegendTests` (tap dance test, line 7) |
| Persistent default layer | `DynamicLegendTests` (line 16) |
| Layer with modifiers | `DynamicLegendTests` (line 22), `LayerResolverTests.lmKeepsModifierCaption` |
| One-shot mods unchanged | `DynamicLegendTests.gateWidened` |
| No fixture code of the specials falls back | `EntropyKeycodeCoverageTests.noFallbackOutsidePending`, `SpecialLegendTests.golden` |
| New legends fit the cap | `LegendTableFitTests` (not-truncated, `makeCaptionBorderline`, LM truncation over 32 modifier values, single modifier fits, widest truncates) and the manual PNG dump `dumpSpecialRow` |

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code (gate widening, generated rows, `LayerOp.lm`, icons, `LayerResolver` rule)
- [x] Contracts in plan.md, with the Contract deviations recorded in apply.md, match the code

Contracts compared: `KeyIcon` (14 cases) and `KeyIconSymbol` (14 symbols, existence tested), `LayerOp.lm`, `LayerResolver` rule, `Range.special`, `LegendTable.rows`, `pendingCodes`: all match. Deviations compared with the code and matching: `Cap` for `0x7C73`, the `TD` caption rule, the accepted `LM` truncation, `Make` borderline, `pendingCodes` removal in Task 2, the `LM` fit-test skip.

**Drift warnings** (non-blocking):

- `plan.md` line 97 named `SpecialLegendTests.bootAndEepromUnchanged`; the test is `existingSpecialsUnchanged` (fixed in this commit).
- The SF Symbol availability on macOS 14 (design.md says present since SF Symbols 4 or earlier) was tested only on the build host (macOS 15.7); not verified on macOS 14.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --porcelain` printed nothing, before this receipt)

**Commit range**: `89f489f..ea6a2f3` at verification time on base `2f6bc55`; after the rebase onto `main` (`01c25b8`, which adds #48 lighting) the range is `01c25b8..HEAD` and the suite was re-run: 593 passed, exit 0, 0 warnings

---

## Overall Decision

- [ ] PASS
- [x] PASS_WITH_WARNINGS: no CRITICAL issue, fresh tests green (584, exit 0), build without warnings; warnings below.
- [ ] FAIL

**Issues**

CRITICAL: none.

WARNING
1. "Not truncated in the rendered image" (last scenario) is checked automatically only through the `LegendFit` measurement; the PNG check is a manual dump (`CORNIX_DUMP_KEYS=1 swift test --filter dumpSpecialRow`). Recommendation: attach the two PNGs to the PR (done in the session: `/tmp/special-legends/special-0.6.png`, `special-1.0.png`) and look at the keys on a real keyboard walkthrough.
2. Plan test name drift (see section 5). Recommendation: fix the name in `plan.md` line 97.
3. `LM` captions of three or more glyphs truncate at scale 0.6 (`R⇧⌃⌥⌘` also at 1.0) and `Make` is borderline at 0.6; both accepted and recorded in the spec, design and apply.md. Recommendation: revisit with a smaller caption font or symbol forms in a later change if users find them cramped.

SUGGESTION
1. Derive the earlier-resolver range in `DynamicLegendTests.rowsClaimNoEarlierResolverRange` from the resolver cases instead of the literal `0x0000...0x4FFF`.
2. Rebase on `main` and drop the lighting group from `pendingCodes` if #46 merges before finalize.

**Next step**:

Run `/opsx-continue` with this worktree as working directory to create the finalize artifact, then `/opsx-archive`.
