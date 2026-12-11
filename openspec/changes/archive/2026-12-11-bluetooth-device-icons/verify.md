# Verification Report

**Change**: `bluetooth-device-icons`
**Verified at**: `2026-12-11 19:55`
**Iteration**: `2`
**Verifier**: parent (inline checks) plus `superspec.verifier` agent for independent evidence; the parent re-ran the commands

---

## 1. Structural Validation (`openspec validate bluetooth-device-icons`)

- [x] The command passes for this change

```text
Change 'bluetooth-device-icons' is valid
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked (11 `[x]`, 0 `[ ]`; groups 1 to 4)

| Open task | Reason | Blocks archive? |
|---|---|---|
| none | | |

---

## 3. Requirement Evidence

- [x] MODIFIED requirements have implementation evidence

| Requirement | Operation | Status | Evidence |
|---|---|---|---|
| QMK v6 keycode legends: Cornix name table and lookup by `name` | MODIFIED | Pass | `KeycodeLegends.swift:127-132`, `:195-197` |
| Unknown custom name keeps `shortName`; out-of-range keeps hex | MODIFIED | Pass | `KeycodeLegends.swift:195-197`, `:140` |
| `KC_PWR` power icon | MODIFIED | Pass | `KeycodeTables.swift:129` |
| Mouse keys icon and captions | MODIFIED | Pass | `KeycodeTables.swift:12-24`, `:120`; `KeycodeLegends.swift:154` |
| Profile colour as cap tint, no dot, no number | MODIFIED | Pass | `KeyView.swift:100-113` (`bluetoothFace`, `tint(for:)`), `:126`; `Icon.swift:215` (`BluetoothGlyph`) |
| Fixture legends (layer 3 BT0 glyph and green colour) | MODIFIED | Pass | `KeycodeLegendsTests.swift:192`, `KeycodeGoldenTests.swift` |

---

## 4. Scenario Coverage

- [x] Every scenario maps to a test
- [x] The project test command was run fresh in this step

**Test command**: `swift test` (worktree), exit 0
**Result**: 459 passed, 0 failed; `swift build` 0 warnings

| Scenario | Test |
|---|---|
| Custom keycode | `KeycodeLegendsTests.bluetoothProfilesHaveGlyphAndDot` |
| Other Cornix custom keycodes | `KeycodeLegendsTests.cornixActionKeys` |
| Lookup by name | `KeycodeLegendsTests.lookupIsByNameNotIndex` |
| Multi-line short name | `KeycodeLegendsTests.unknownCustomNameKeepsShortName` |
| Profile colour replaces layer tint | `KeyRenderTests.profileColourReplacesLayerTint`, `LayerResolverTests.profileDotIgnoresLayer` |
| Power and mouse keys; Mouse key captions | `KeycodeLegendsTests.powerAndMouseKeys`, `mouseCaptions` |
| Custom key on layer 3; Golden list covers the fixture | `KeycodeLegendsTests.fixtureCustomKeyOnLayerThree`; `KeycodeGoldenTests.everyFixtureKeycodeHasGoldenEntry`, `everyFixtureKeycodeMapsToItsGoldenLegend` |
| All other existing scenarios (basic, shifted, layer, icon, media, unknown, tap/hold) | existing tests, unchanged, in the same run |

Not verified: the screenshot acceptance (BT0-2 at scales 0.6 and 1.0) and the footprint (under 30 MiB) are manual and were not re-run in this verify. The user viewed the iteration 2 renders at both scales; footprint 26-27 MiB and idle CPU were measured in iteration 1 only.

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code
- [x] Contracts in plan.md, with deviations in apply.md, match the code (two drifts below)

**Drift warnings** (non-blocking):

- `plan.md` still describes the removed dot in the Architecture line, Task 2 Step 2 (`Circle` overlay) and Task 1 Step 6 ("dot unchanged"); Task 4 and design.md record the change. The 12 step checkboxes in Tasks 1 and 2 of plan.md are unticked (tasks.md is the official status).
- `KeyView.tint(for:)` and `KeyView.color(for:)` are not in the Contracts table; both are internal and apply.md records `tint(for:)` as a deviation.
- Spec says a profile key "keeps its colour on every layer", but `KeyView.tint(for:)` leaves a dimmed key (a transparent fall-through from a lower layer) untinted. Behaviour is consistent with other dimmed keys, tested, and the spec wording is ambiguous.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --short` empty before this file)

**Commit range**: `0da0406..9cbd8f5` (12 commits)

---

## Overall Decision

- [x] PASS_WITH_WARNINGS: proceed, noting: two manual acceptance items not re-run in this verify (screenshots viewed by the user in iteration 2; footprint measured in iteration 1), and the plan.md drift above.

Issues:
- CRITICAL: none.
- WARNING: `apply.md` says "12 of 12" tasks; tasks.md has 11. Correct it to 11 of 11.
- WARNING: plan.md still describes the dot in Architecture, Task 2 Step 2 and Task 1 Step 6; add "superseded by Task 4" there.
- SUGGESTION: re-measure `footprint` once on the final build; tighten the spec wording about dimmed profile keys.

**Next step**: run `/opsx-continue` with the worktree as working directory to create the finalize artifact, then `/opsx-archive`.
