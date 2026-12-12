# Verification Report

**Change**: `icon-first-legends`
**Verified at**: `2026-12-12 18:20`
**Iteration**: `1`
**Verifier**: parent (fresh commands) plus `superspec.verifier` (independent evidence)

---

## 1. Structural Validation (`openspec validate icon-first-legends`)

- [x] The command passes for this change

**Result**:

```text
Change 'icon-first-legends' is valid
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked, or each open box has a recorded reason

11 of 11 boxes ticked (`grep -c '^- \[x\]'` = 11, `'^- \[ \]'` = 0).

| Open task | Reason | Blocks archive? |
|---|---|---|
| none | n/a | n/a |

---

## 3. Requirement Evidence

| Requirement | Operation | Status | Evidence (file:line) |
|---|---|---|---|
| QMK v6 keycode legends (`keycode-legends`): Home house icon | MODIFIED | Pass | `KeycodeTables.swift:124`, `KeyIconSymbol.swift:30` |
| same: `Pg\nUp`, `Pg\nDn`, `Del`/`End` text | MODIFIED | Pass | `KeycodeTables.swift:61` |
| same: system chord table and `KC_F11` | MODIFIED | Pass | `KeycodeLegends.swift:208`, `KeycodeTables.swift:124` |
| same: arrow-chord rule, right-hand bit ignored | MODIFIED | Pass | `KeycodeLegends.swift:223`, called at `:242` |
| same: other chords keep face plus modifier caption | MODIFIED | Pass | `KeycodeLegends.swift:246` |
| same: macro icon with index caption | MODIFIED | Pass | `KeycodeLegends.swift:164` |
| same: Bar and Block arrows code-drawn | MODIFIED | Pass | `KeyIconSymbol.swift:57`, `Icon.swift:234`, `KeyView.swift:114,146` |
| Table-driven special keycode legends (`keycode-legends`): macro keeps its own resolver, icon plus caption | MODIFIED | Pass | `KeycodeLegends.swift:164`, `LegendTable` returns nil for `0x7700` |
| Legend legibility (`layout-view`): 98 % margin | MODIFIED | Pass | `LegendFit.swift:16,27` |
| same: code-drawn arrow icons, no timer or animation | MODIFIED | Pass | `KeyView.swift:146-153` |

---

## 4. Scenario Coverage

- [x] Every scenario maps to a test
- [x] The project test command was run fresh in this step

**Test command**: `swift test` (cwd: the worktree)
**Result**: exit 0, 610 passed, 0 failed. `swift build`: 0 warnings.

| Scenario | Test |
|---|---|
| Basic and modified keys; Shifted symbols; Shift with another modifier... | `KeycodeLegendsTests` (`basicAndModifiedKeysShowLegends`, `shiftedSymbols`, `shiftWithOtherModifierOrNoShiftedForm`) |
| Composed legend for modifier-wrapped keys | `KeycodeLegendsTests`, `KeycodeGoldenTests.everyFixtureKeycodeMapsToItsGoldenLegend` |
| Fixture chords have an icon-first legend | `KeycodeLegendsTests.fixtureChordsHaveIconFirstLegend` |
| Navigation chord rule ignores the right-hand bit | `navigationChordRuleIgnoresRightHandBit`, `arrowChordMaskEdgeCases` |
| F11 and the system chord table | `f11AndSystemChordTable` |
| Bar and Block arrows are code-drawn | `KeyIconSymbolTests.drawnCasesHaveNoSymbol` |
| Home and paging keys; Navigation and delete keys are text | `homeIsHouseIconAndPagingKeysAreTwoLines`, `navigationAndDeleteAreText` |
| Right-hand modifier marker in a composed legend | `rightHandModifierShowsRightMarker` |
| Composed legends fit the cap | `ComposedLegendFitTests.composedLegendsFitTheCap`, `iconFirstLegendsAreWholeAtBothScales` |
| Macro and custom ranges not shadowed | `LegendTableTests.macroAndCustomNotShadowed` |
| Width margin | `LegendFitTests.widthMarginIsNinetyEightPercent`, `wordFitsAtScaleSixWithoutTruncation` |
| Icon-first fixture legibility | `KeyRenderTests.fixtureLegibility`, `ComposedLegendFitTests.fixtureHasNoFallbackKeys` |
| Code-drawn arrow icons | `KeyIconSymbolTests` (`glyphPathIsNonEmptyAndInsideRect`, `glyphMirrors`, `markClearsArrowTip`); the view branch itself is only checked in the rendered PNGs |
| All other scenarios of the three requirements (layer keys, mouse, Cornix table, special, fit, floor, truncation) | existing tests, unchanged and passing |

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code
- [x] Contracts in plan.md, with the Contract deviations recorded in apply.md, match the code

Compared: `KeyIcon` (16 new cases, `KeycodeLegends.swift:8-13`), `KeyIconSymbol` names and nil for the six drawn cases, `ArrowCursorGlyph` (`Style`, `style`, `pointsLeft`), `modified()` order (table, arrow rule, shifted symbol, generic), `widthMargin` 0.98. Deviations in apply.md (`KeyIcon.cursorArrow`, tip at x 0.40) match `KeycodeLegends.swift:79` and `Icon.swift:250`.

**Drift warnings** (non-blocking):

- `KeyView.cursorArrowFace` has no direct test; only the shape and the symbol lookup are tested.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --porcelain` empty)

**Commit range**: `3906096..9f8dddd` (11 commits; apply.md records `3906096..539e009` for the code, the receipt `9f8dddd` follows it)

---

## Overall Decision

- [ ] PASS
- [x] PASS_WITH_WARNINGS: see Issues
- [ ] FAIL

### Issues

**WARNING**
- No direct test for `KeyView.cursorArrowFace` (`KeyView.swift:146`). Recommendation: accept for now; the layer 2 and 4 renders at scales 0.6 and 1.0 were checked by eye. Add a snapshot-style test only if the view is changed again.

**SUGGESTION**
- `.lineRight` shares `arrow.right.to.line` with Tab, and `.shot` shares `camera.viewfinder` with Print Screen. Both symbols are named in the spec; revisit if users confuse the keys.
- The 0-warning build count came from an incremental build, not a clean rebuild. Run `swift build` from clean in CI if in doubt.
- The living `keycode-legends` spec still describes `Home` as text and `M0`; run `/opsx-sync` before `/opsx-archive`.

**Next step**:

Run `/opsx-continue` with the worktree as working directory to create the finalize artifact, then `/opsx-archive`.
