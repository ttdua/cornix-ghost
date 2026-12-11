# Verification Report

**Change**: `destructive-key-outline`
**Verified at**: `2026-12-11 21:00`
**Iteration**: `1`
**Verifier**: parent agent, inline (no delegated verifier; checks and test run done in this invocation)

---

## 1. Structural Validation

- [x] The command passes for this change

`openspec validate destructive-key-outline` → "Change 'destructive-key-outline' is valid". Two warnings: requirement text over 500 characters (`keycode-legends` "Destructive key flag", `layout-view` "Destructive key outline").

---

## 2. Task Completion

- [x] Every box is ticked: `openspec instructions apply` reports progress 9/9, state `all_done`.

| Open task | Reason | Blocks archive? |
|---|---|---|
| — | — | — |

---

## 3. Requirement Evidence

| Requirement | Operation | Status | Evidence |
|---|---|---|---|
| Destructive key flag | ADDED | Pass | `KeycodeLegends.swift:74` (flag), `:124-125` (0x7C00 Boot, 0x7C03 EEPR), `:139,141` (CLR_BT, CLR_PEER by name) |
| Destructive key outline | ADDED | Pass | `LayerResolver.swift:17,43` (flag carried), `KeyView.swift:123-132` (red, helpers), `:155` (border uses helpers; face opacity group separate) |
| Layout drawing | MODIFIED | Pass | `KeyView.swift:155`: ordinary keys keep 1 pt tint/white border via `borderColor`/`borderWidth` |
| Meaning of codes 0x7C00 / 0x7C03 | ADDED (premise) | Not verified | No QMK header on this machine; code values rest on the reviewer's knowledge of QMK v6 |

---

## 4. Scenario Coverage

**Test command**: `swift build && swift test` (worktree, fresh run)
**Result**: build complete; "Test run with 514 tests passed", exit 0

| Scenario | Test |
|---|---|
| QMK destructive codes | `KeycodeLegendsTests.qmkDestructiveCodesShowTextFacesAndAreFlagged` |
| Cornix destructive keys | `KeycodeLegendsTests` 0x7E05/0x7E07 assertions; golden entries `KeycodeGoldenTests.swift:93-94` |
| Destructive lookup by name; CLR_BT lookup by name | `destructiveCornixKeysAreFlaggedByNameAtAnyIndex` |
| Other keys are not flagged | `otherKeysAreNotFlagged` |
| Flag reaches the resolved key | `LayerResolverTests.destructiveKeyResolvesFlagged` |
| Flag survives fall-through | `destructiveFlagSurvivesFallThrough` |
| Red border | `KeyRenderTests.destructiveBorderIsTwoPointRed`, `ordinaryBordersKeepTheirValues` |
| Outline on a dimmed key | `destructiveBorderIsTwoPointRed` (dimmed colour, alpha 1) |
| Outline red is outside the palettes | `destructiveRedIsOutsideThePalettes` |
| Flag takes part in equality | `isDestructiveTakesPartInEquality`, `destructiveFlagTakesPartInViewEquality` |
| Fixture imported / No cache | Not verified for this change: unchanged baseline scenarios, no new test; the full suite passes |
| Cap style (non-destructive) | `ordinaryBordersKeepTheirValues` (border values only; no pixel test) |

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code (flag by code and by name, border replacement, full-opacity red, no extra layer).
- [x] Contracts match: `Legend.isDestructive`, `ResolvedKey.isDestructive` (last, default false), `KeyView.destructiveRed` (1.0, 0.12, 0.10), `borderColor(for:)`, `borderWidth(for:)`. Contract deviations in apply.md: none.

**Drift warnings** (non-blocking):

- design.md risk "0x7C03 is QK_CLEAR_EEPROM in the firmware's QMK version" is still open: Not verified (no QMK header available).
- The 2 pt width at scale 0.6 was judged from a rendered dump of layer 3 only; layers 0–2, the dimmed sample and the live overlay were not looked at.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --short` empty before this receipt)

**Commit range**: `517a9c5..4cd1098`

---

## Overall Decision

- [x] PASS_WITH_WARNINGS: proceed, noting: QMK code values and the visual check at scales 0.6 and 1.0 are only partly verified.

**Issues**

- WARNING: confirm `0x7C00` = `QK_BOOT` and `0x7C03` = `QK_CLEAR_EEPROM` against the QMK v6 keycode map before merge (a wrong code would flag a debug key).
- WARNING: look at `CLR_BT`/`CLR_PEER` and a dimmed destructive key on the live overlay at scales 0.6 and 1.0; if 2 pt crowds the face, change width in code, design.md, the layout-view spec and tests together.
- SUGGESTION: name `0x7C00` and `0x7C03` in `KeycodeLegends.Range` like the other codes (`KeycodeLegends.swift:124-125`).
- SUGGESTION: the receipt's worktree is also the feature branch, so finalize has no separate branch to merge into; decide the merge path at finalize.

**Next step**:

Run `/opsx-continue` with this worktree as working directory to create the finalize artifact, then `/opsx-archive`.
