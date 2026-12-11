# Destructive Key Outline Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Mark `Boot`, `Clear EEPROM`, `CLR_BT` and `CLR_PEER` with a static red outline on the ghost.

**Architecture:** `Legend.isDestructive` is set in `KeycodeLegends`, copied into `ResolvedKey` by `LayerResolver`, and drawn by `KeyView` through two static border helpers. No view, layer, timer or animation is added.

**Tech Stack:** Swift 5, SwiftUI, Swift Testing, SwiftPM.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `Legend.isDestructive` | new | `var isDestructive = false` (last stored property of `Legend`) | no |
| `ResolvedKey.isDestructive` | new | `var isDestructive = false` (last property, after `badge`); memberwise init keeps working with the argument omitted | no |
| `KeyView.destructiveRed` | new | `static let destructiveRed = Color(red: 1.0, green: 0.12, blue: 0.10)` | no |
| `KeyView.borderColor(for:)` | new | `static func borderColor(for: ResolvedKey) -> Color`: `destructiveRed` if destructive, else `capTint(for:)` at 0.85 opacity, else white at 0.08 (dimmed) or 0.18 | no |
| `KeyView.borderWidth(for:)` | new | `static func borderWidth(for: ResolvedKey) -> CGFloat`: `2` if destructive, else `1` | no |

---

## Task 1: Legend flag and QMK faces — implements 1

**Covers:** 1.1, 1.2, 1.3, 1.4
**Difficulty:** Easy
**Blocked by:** none

Files: `Sources/CornixGhost/KeycodeLegends.swift`, `Tests/CornixGhostTests/KeycodeLegendsTests.swift`, `Tests/CornixGhostTests/KeycodeGoldenTests.swift`.

- [ ] **Step 1:** Verify `0x7C00` = `QK_BOOT` and `0x7C03` = `QK_CLEAR_EEPROM` in the QMK v6 keycode map (design risk); note the source in the commit message.
- [ ] **Step 2:** Write failing tests in `KeycodeLegendsTests.swift`: `0x7C00` is `Legend(face: .text("Boot"), isDestructive: true)`, `0x7C03` is `.text("EEPR")` destructive, neither fallback; `CLR_BT` and `CLR_PEER` flagged (also at a shifted index); `Q`, `BT1`, `NEXT_BT`, `SWITCH`, `0x7C01`, custom `FOO` not flagged. Run `swift test --filter KeycodeLegendsTests`, expect failure.
- [ ] **Step 3:** Add `var isDestructive = false` to `Legend` (after `badge`). Add cases `0x7C00` and `0x7C03` to `legend(for:custom:)`. Add `isDestructive: true` to the `CLR_BT` and `CLR_PEER` entries of `cornixLegends`.
- [ ] **Step 4:** Update the existing assertions at `KeycodeLegendsTests.swift` lines 68 and 70 (`0x7E05`, `0x7E07`) to `isDestructive: true`. Add `isDestructive` (default false) to `Expected` in `KeycodeGoldenTests.swift`, a matching parameter to its `bluetooth(...)` and `text(...)` helpers, copy it in `expected(of:)`, and set it for `0x7E05` and `0x7E07`. Run `swift test --filter Keycode`, expect pass.
- [ ] **Step 5:** Commit `feat(legends): flag destructive keys and add Boot and EEPR faces`.

---

## Task 2: Resolver propagation — implements 2

**Covers:** 2.1, 2.2
**Difficulty:** Easy
**Blocked by:** Task 1 (carries the tasks.md dependency of group 2 on group 1)

Files: `Sources/CornixGhost/LayerResolver.swift`, `Tests/CornixGhostTests/LayerResolverTests.swift`.

- [ ] **Step 1:** Write failing tests: layer 1 holding `0x7C00` resolves with `isDestructive` true; layer 1 `KC_TRNS` over layer 0 `0x7C03` resolves dimmed and destructive; two `ResolvedKey` values differing only in `isDestructive` are not equal. Run `swift test --filter LayerResolverTests`, expect failure.
- [ ] **Step 2:** Add `var isDestructive = false` after `badge` in `ResolvedKey`. In `resolve`, pass `isDestructive: legend.isDestructive`. Existing initialiser calls in tests and `empty` compile unchanged.
- [ ] **Step 3:** Run `swift test --filter LayerResolverTests`, expect pass.
- [ ] **Step 4:** Commit `feat(resolver): carry the destructive flag into ResolvedKey`.

---

## Task 3: Red outline in KeyView — implements 3

**Covers:** 3.1, 3.2, 3.3
**Difficulty:** Normal
**Blocked by:** Task 2

Files: `Sources/CornixGhost/KeyView.swift`, `Tests/CornixGhostTests/KeyRenderTests.swift`.

- [ ] **Step 1:** Write failing tests in `KeyRenderTests.swift`. Compare colours by converting to `NSColor` sRGB components with a 0.001 tolerance, not with `Color ==`. Cases: `borderWidth` is 2 for a destructive key and 1 otherwise; `borderColor` of a destructive key is `destructiveRed` with alpha 1, also when dimmed; an ordinary tinted key keeps its tint at alpha 0.85; an untinted key keeps white at 0.18, dimmed 0.08; `destructiveRed` is at least 0.15 away (max component difference) from every `LayerPalette.color(for: 0...9)` and from `KeyView.color(for:)` of `.green`, `.red`, `.blue`; `KeyView`s differing only in `isDestructive` are `!=`. Expect failure.
- [ ] **Step 2:** Add `destructiveRed`, `borderColor(for:)` and `borderWidth(for:)` beside `capTint`. In `body`, replace the border `strokeBorder` colour and `lineWidth` with the helpers; keep fill, tint and face untouched.
- [ ] **Step 3:** Run `swift build` (zero warnings) and `swift test`, expect all pass.
- [ ] **Step 4:** Build the app with `./scripts/build-app.sh` and look at layers 0 to 3 of the real keymap (`CLR_BT` and `CLR_PEER` are on layer 3) at scales 0.6 and 1.0. Check the 2 pt border does not crowd the face at 0.6; if it does, change the width in the helper, `design.md`, the `layout-view` delta spec and the tests together.
- [ ] **Step 5:** Commit `feat(view): draw a static red outline on destructive keys`.

---

## Scenario → test

- QMK destructive codes → `KeycodeLegendsTests` (Task 1 step 2)
- Cornix destructive keys → `KeycodeLegendsTests` and the golden entries for `0x7E05`, `0x7E07`
- Destructive lookup by name → `KeycodeLegendsTests` (`CLR_PEER` at a shifted index)
- CLR_BT lookup by name → `KeycodeLegendsTests` (`CLR_BT` at a shifted index)
- Other keys are not flagged → `KeycodeLegendsTests`
- Flag reaches the resolved key → `LayerResolverTests`
- Flag survives fall-through → `LayerResolverTests`
- Red border → `KeyRenderTests` (`borderColor`, `borderWidth`)
- Outline on a dimmed key → `KeyRenderTests`
- Outline red is outside the palettes → `KeyRenderTests`
- Flag takes part in equality → `LayerResolverTests` and `KeyRenderTests`
- Fixture imported, No cache, Cap style → existing layout-view tests plus the Task 3 step 4 visual check
