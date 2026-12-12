# Verification Report

**Change**: `composed-modifier-legends`
**Verified at**: `2026-12-12 09:47`
**Iteration**: `1`
**Verifier**: `parent session (inline checks; no delegated verifier)`

---

## 1. Structural Validation (`openspec validate <change>`)

- [x] The command passes for this change

**Result**:

```text
$ openspec validate composed-modifier-legends
Change 'composed-modifier-legends' is valid
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked, or each open box has a recorded reason

`grep -c "^- \[x\]"` = 6, `grep -c "^- \[ \]"` = 0; `openspec instructions apply` reports progress 6/6.

| Open task | Reason | Blocks archive? |
|---|---|---|
| — | — | — |

---

## 3. Requirement Evidence

- [x] ADDED / MODIFIED: implementation evidence (file / line)
- [x] REMOVED: not applicable (none)
- [x] RENAMED: not applicable (none)

| Requirement | Operation | Status | Evidence (file:line) or reason |
|---|---|---|---|
| QMK v6 keycode legends | MODIFIED | Pass | `Sources/CornixGhost/KeycodeLegends.swift:155-163`: `modified(_:)` keeps the lone-Shift symbol branch (158-160, no caption), then returns `Legend(face: face(key), caption: modifiers)` (161-162) and the hex fallback for an unknown base key or empty modifier set. `face(_:)` gives the icon-if-any rule; `KeycodeTables.modifiers` keeps the `R` marker. |

---

## 4. Scenario Coverage

- [x] Every scenario maps to a test
- [x] The project test command was run fresh in this step

**Test command**: `swift test` (cwd: the worktree); `swift build` for warnings
**Result**: `Test run with 544 tests passed`, no failures; `swift build` output contains 0 warnings.

| Scenario | Test |
|---|---|
| Basic and modified keys | `KeycodeLegendsTests.basicAndModifiedKeysShowLegends` (`:18`) |
| Shifted symbols (symbols, no caption) | `KeycodeLegendsTests.shiftedSymbols` (`:29`) |
| Shift with another modifier or without a shifted form | `KeycodeLegendsTests.shiftWithOtherModifierOrNoShiftedForm` (`:41`) |
| Composed legend for modifier-wrapped keys (14 codes) | `KeycodeGoldenTests` entries (`:72`, `:81-87`) |
| Right-hand modifier marker in a composed legend | `KeycodeLegendsTests.rightHandModifierShowsRightMarker` (`:24`) |
| Composed legends fit the cap | `ComposedLegendFitTests.composedLegendsFitTheCap` (`:39`, limit `0.92u - 0.1u` at `:49`) |
| Wrapped power and mouse keys | `KeycodeLegendsTests.wrappedPowerAndMouseKeysAreNotHex` (`:144`) |
| Modified key with an unknown base key | `KeycodeLegendsTests.wrapperAroundUnknownBaseKeyIsFallback` (`:150`) |
| All other scenarios of the requirement (unchanged) | existing tests named in `plan.md` "Scenario → test"; all in the passing run |

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code
- [x] Contracts in plan.md, with the Contract deviations recorded in apply.md, match the code

`plan.md` Contracts is `None` (no new or modified type or signature); `Legend` is unchanged and `apply.md` records no deviation. Design decisions hold: `face(_:)` and `KeycodeTables.modifiers` reused, lone-Shift check first, hex fallback kept, fit check as a unit test (`ComposedLegendFitTests`), `KeyView` unchanged.

**Drift warnings** (non-blocking):

- None

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --short` empty before this receipt)

**Commit range**: `c253160..5628d3a` (6 commits; this receipt adds one more)

---

## Overall Decision

- [ ] PASS
- [x] PASS_WITH_WARNINGS: proceed, noting the SUGGESTIONs below
- [ ] FAIL

### Issues

**CRITICAL**: none

**WARNING**: none

**SUGGESTION**
1. The fit test measures width with `NSFont`, an approximation of SwiftUI's rounded font, and checks width only (`ComposedLegendFitTests.swift:39-70`). Recommendation: keep the render check as the backstop when font sizes change.
2. The render check covered the keys on layers 2 and 4 (about 10 of the 14 distinct codes); the rest rely on the width test. Recommendation: acceptable; re-inspect by screenshot if `KeyView` sizes change.
3. `dumpComposedLayers` counts as a passing test in the default run while doing nothing without `CORNIX_DUMP_KEYS=1`, so the 544 count slightly overstates coverage. Recommendation: leave as a manual aid.
4. The living spec scenario "Power and mouse keys" names `KC_PWR`, while the icon table maps `KC_SYSTEM_POWER` (`0xA5`). Present before this change and out of its scope. Recommendation: raise a separate issue.

**Next step**:

Run `/opsx-continue` with the worktree as working directory to create the finalize artifact, then `/opsx-archive`.
