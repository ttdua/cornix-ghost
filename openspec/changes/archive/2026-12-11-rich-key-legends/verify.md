# Verification Report

**Change**: `rich-key-legends`
**Verified at**: `2026-12-11 11:11`
**Iteration**: `1`
**Verifier**: parent (fresh run) + `superspec.verifier` (independent evidence)

---

## 1. Structural Validation (`openspec validate rich-key-legends`)

- [x] The command passes for this change

```text
Change 'rich-key-legends' is valid   (exit 0)
```

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked: 18 of 18 (`openspec instructions apply`: complete 18, remaining 0)

| Open task | Reason | Blocks archive? |
|---|---|---|
| none | | |

## 3. Requirement Evidence

| Requirement | Operation | Status | Evidence (file:line) or reason |
|---|---|---|---|
| QMK v6 keycode legends | MODIFIED | Pass | Sources/CornixGhost/KeycodeLegends.swift:52-71 (Legend), :93-96,155-161 (layer keys), :112-113,171-175 (macro, QK_KB), :118-120 (fallback), :128-133 (R caption), :136-144 (shifted and wrapper), :147-153 (mod-tap, LT), :164-169 (one-shot); KeycodeTables.swift:7,10 (shifted, icon); LayerResolver.swift:32 (layer-name caption); KeyView.swift:64-65 (small dimmed fallback) |
| Fixture legends | MODIFIED | Pass | Tests/CornixGhostTests/KeycodeGoldenTests.swift:103-134 (137 distinct fixture keycodes, none unused, none fallback, tint equals target) |

## 4. Scenario Coverage

- [x] Every scenario maps to a test
- [x] The project test command was run fresh in this step

**Test command**: `swift test` (cwd: worktree)
**Result**: exit 0, "Test run with 389 tests passed"; `swift build`: 0 warnings

| Scenario | Test |
|---|---|
| Basic and modified keys | KeycodeLegendsTests.basicAndModifiedKeysShowLegends |
| Shifted symbols | KeycodeLegendsTests.shiftedSymbols |
| Shift with another modifier or without a shifted form | KeycodeLegendsTests.shiftWithOtherModifierOrNoShiftedForm |
| Layer keys carry a target | KeycodeLegendsTests.layerKeysCarryTargetAndOperation |
| Layer key shows the layer name | LayerResolverTests.layerKeyCaptionUsesLayerName |
| Custom keycode | KeycodeLegendsTests.customKeycodeShowsShortName |
| Multi-line short name | KeycodeLegendsTests.multiLineShortNameKeepsBothLines |
| Transparent and none | KeycodeLegendsTests.transparentAndNoneKeys |
| Custom keycode out of range | KeycodeLegendsTests.customKeycodeOutOfRangeFallsBackToHex |
| Tap and hold keys | KeycodeLegendsTests.tapAndHoldKeys |
| Wrapped icon keys and right-hand modifiers | KeycodeLegendsTests.wrappedIconKeysAndRightHandModifiers |
| Icon keys | KeycodeLegendsTests.iconKeys |
| Media and system keys | KeycodeLegendsTests.mediaAndSystemKeys |
| Unknown keycode | KeycodeLegendsTests.unknownKeycodeIsFlaggedHex |
| Layer 0 positions | KeycodeLegendsTests.fixtureLayerZeroPositions |
| Custom key on layer 3 | KeycodeLegendsTests.fixtureCustomKeyOnLayerThree |
| Golden list covers the fixture | KeycodeGoldenTests (everyFixtureKeycodeHasGoldenEntry, everyFixtureKeycodeMapsToItsGoldenLegend) |
| Layer key tint | KeycodeGoldenTests.resolvedFixtureHasNoFallbackAndLayerKeysTintTheirTarget, LayerResolverTests.layerKeyTintEqualsTarget |

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code (layer names injected via closure, shifted US table, icons only for unwrapped keys, rename re-resolve in GhostModel, KeyIcon.label in UnlockPrompt)
- [x] Plan Contracts match the code with apply.md deviations: Legend, Legend.Face, KeyIcon (+label), LayerOp, KeycodeTables.shifted/icon, ResolvedKey, LayerResolver.resolve, LayerLegends.resolve, GhostModel.layerName(for:)

**Drift warnings** (non-blocking):

- `ResolvedKey.text` computed property is not in the plan Contracts (recorded in apply.md).
- The `R` caption is dropped for right-hand modifiers inside LT or mod-tap wrappers (KeycodeLegends.swift:147-153); recorded in apply.md, outside the spec scenarios.

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --porcelain` empty before this receipt)

**Commit range**: `4157da6..0a0f513`

---

## Issues

**CRITICAL**: none.

**WARNING**
- Not verified: icon and caption rendering on screen, and SF Symbol availability on macOS 14 (tests run on the host macOS only; `square.3.layers.3d.down.forward` is the least certain). Recommendation: look at the overlay on the real keyboard and confirm the symbols on a macOS 14 machine or VM before release.
- Idle CPU reads about 4.5-5 % by `ps` on both this branch and `main`, above the ~0 % budget in CLAUDE.md. Not caused by this change; investigate separately.

**SUGGESTION**
- Add `accessibilityLabel` from `KeyIcon.label` for icon faces.
- Keep the `R` caption through LT and mod-tap wrappers.

## Overall Decision

- [x] PASS_WITH_WARNINGS: no CRITICAL issues, fresh tests green; rendering and macOS 14 symbols are not verified.

**Next step**: run `/opsx-continue` with the worktree as working directory to create the finalize artifact, then `/opsx-archive`.
