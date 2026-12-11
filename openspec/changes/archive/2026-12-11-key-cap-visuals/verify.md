# Verification Report

**Change**: `key-cap-visuals`
**Verified at**: `2026-12-11 13:30`
**Iteration**: `1`
**Verifier**: parent agent (inline checks in the worktree; no delegated verifier)

---

## 1. Structural Validation (`openspec validate <change>`)

- [x] The command passes for this change

`openspec validate key-cap-visuals --strict` → `Change 'key-cap-visuals' is valid`

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked, or each open box has a recorded reason (12 of 13 ticked)

| Open task | Reason | Blocks archive? |
|---|---|---|
| 5.2 | By-hand comparison with `light-show-layers.png` / `layer-hold.png` and the burst-typing footprint check need the real Cornix with live keys; idle footprint was measured (22 MB). | No, by the user's decision to finish the issue first; recorded as a warning |

---

## 3. Requirement Evidence

| Requirement | Operation | Status | Evidence (file:line) or reason |
|---|---|---|---|
| Held-key highlight | MODIFIED | Pass | `KeyGlow.swift` level/fade/riseDuration/fadeDuration/endTime; `KeyPressState.swift` press/release; `KeyGlowView.swift:36` schedule that ends itself |
| Highlight reset | MODIFIED | Pass | `GhostModel.swift` resetGlow (lines 88, 102, 129, 149) |
| Press ripple | ADDED | Pass | `GhostModel.swift:200` ripplePulses; `KeyGlow.swift` pulseDelay/pulseStrength/pulse/reach/maxPulses; `GhostModel.swift:245-249` clears pulses when Ripples turns off |
| Layout drawing (cap style) | MODIFIED | Pass (code) / Not verified (look) | `KeyView.swift:97-121` dark cap, thin border, tint overlay; idle screenshot taken, visual comparison with the references not done |
| Transparent key fall-through | MODIFIED | Pass | `LayerResolver.swift:11,37` ownLayer; `KeyView.swift:97` dimmed keys get no tint |
| Layer colors and names (no layer name over the keys) | MODIFIED | Pass | `GhostView.swift` LayerBadge draws nothing when compact outside edit mode; idle screenshot shows an empty centre gap |
| Key effect settings | ADDED | Pass | `Settings.swift:54-55,140-152`; `AppDelegate.swift:183,190` menu items |

---

## 4. Scenario Coverage

**Test command**: `swift test` (run fresh in the worktree, HEAD 141845b)
**Result**: exit 0, `Test run with 431 tests passed`; `swift build`: 0 warnings

All scenario tests named in plan.md "Scenario → test" exist (checked by name in Tests/CornixGhostTests). Not unit-testable and covered only by hand: "Cap style" and the visual aspect of "Held layer key colour". "Layer pill label", "Pill without a cache" were removed from the spec by the user's decision.

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code
- [x] Contracts in plan.md, with the Contract deviations recorded in apply.md, match the code

**Drift warnings** (non-blocking):

- The issue's scope item "Layer pill" is intentionally not met (user decision, recorded in brainstorm.md, design.md, apply.md); mention it in the PR.
- `design.md` still describes the per-key overlay inside `KeyView`; the code draws glows in a second layer of `KeyBoardView` (recorded in apply.md and in the plan Contracts).
- Idle CPU is about 4 % in this environment; the unchanged `main` build (ef70f60) measured the same, so it is baseline, not from this change, but it does not meet the "~0 %" budget and needs a separate investigation.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (before writing this receipt)

**Commit range**: `b3faa50..141845b`

---

## Overall Decision

- [x] PASS_WITH_WARNINGS: proceed, noting: task 5.2 (by-hand visual comparison and burst-typing measurement on the real Cornix) is not done; the intentional layer-pill drop; idle CPU about 4 % equal to the baseline.

**Next step**:

Run `/opsx-continue` in the worktree to create the finalize artifact, then `/opsx-archive`.
