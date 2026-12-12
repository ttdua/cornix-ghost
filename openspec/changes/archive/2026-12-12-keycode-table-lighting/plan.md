# Lighting Keycode Legends Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** The 40 QMK lighting keycodes resolve to `BL`/`RGB`/`RM` legends drawn whole at scale 0.6 and 1.0.

**Architecture:** Four `family(base:face:captions:)` calls in `LegendTable` form `lightingRows`, appended to `rows`. Tests pin the 40 goldens, shrink the Entropy pending list, and check the real view fit through `KeyView.legendFits`.

**Tech Stack:** Swift 5, SwiftPM, Swift Testing, SwiftUI `ImageRenderer` for the manual PNG dump.

## Global Constraints

- Swift 5 language mode, macOS 14, no third-party dependencies; `swift build` with zero warnings.
- Every legend text line at most 4 characters; no truncation at scale 0.6 and 1.0.
- The 137 fixture goldens (`KeycodeGoldenTests`) and 35 magic goldens (`MagicLegendTests`) must not change.
- Lighting keys are not destructive.

## Review Focus

- Off-by-one in a family base: `0x782B` presets must start right after `RGB_SPD` (`0x782A`); the golden list catches any shift.
- Codes between families (`0x7807`, `0x781F`, `0x7834`, `0x783F`, `0x784D`) must stay hex; tested in Task 1.
- A pending lighting code left in `pendingCodes` must fail `noFallbackOutsidePending`; the existing test already does this once rows exist.
- `NSFont` vs SwiftUI width drift: the fit test uses the view's own `legendFits`; the PNG dump in Task 2 is the visual check.
- Unicode minus vs ASCII hyphen: captions use ASCII `-` and `+` exactly as in the spec table.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `LegendTable.lightingRows` | new | `private static let lightingRows: [Row]` (four `family` calls); `rows = specialRows + magicRows + lightingRows` | no |
| `LegendTableFitTests.dumpRow` | new | `@MainActor private static func dumpRow(codes: [UInt16], folder: String, name: String) throws` (body moved from `dumpMagicRow`) | no |

---

## Task 1: Lighting rows and goldens — implements 1

**Covers:** 1.1, 1.2, 1.3
**Difficulty:** Easy
**Blocked by:** none

**Files:**
- Create: `Tests/CornixGhostTests/LightingLegendTests.swift`
- Modify: `Sources/CornixGhost/LegendTable.swift`
- Modify: `Tests/CornixGhostTests/EntropyKeycodeCoverageTests.swift`

**Interfaces:**
- Consumes: `LegendTable.family(base:face:captions:)`, `KeycodeLegends.legend(for:custom:)`, `Legend(face:caption:)`.
- Produces: `LightingLegendTests.golden: [(code: UInt16, face: String, caption: String)]` (40 entries), used by Task 2.

- [ ] **Step 1: Write the failing tests** in `LightingLegendTests` (pattern of `MagicLegendTests`):
  - `golden` static list = the 40 rows of the spec table, in code order.
  - `allForty()`: `#expect(Self.golden.count == 40)`.
  - `golden()`: for each entry, `legend == Legend(face: .text(face), caption: caption)`, `!isFallback`, `!isDestructive`.
  - `backlight()`: `0x7800...0x7806` captions `["On","Off","Tog","-","+","Step","Brth"]`, face `BL`.
  - `underglowControls()`: `0x7820, 0x7821, 0x7822, 0x7829, 0x782A` → face `RGB`, captions `Tog, Next, Prev, Sp+, Sp-`.
  - `underglowPresets()`: `0x782B...0x7833` → face `RGB`, captions `Pln, Brth, Rain, Swrl, Snak, Knit, Xms, Grad, Test`.
  - `rgbMatrix()`: `0x7840, 0x7843, 0x7845, 0x784C` → face `RM`, captions `On, Next, H+, Sp-`.
  - `betweenFamiliesAreFallback()`: `0x7807, 0x781F, 0x7834, 0x783F, 0x784D` each equal `Legend(face: .text(hex), isFallback: true)` with `hex = String(format: "0x%04X", code)`.
- [ ] **Step 2: Run** `swift test --filter LightingLegendTests` → FAIL (codes fall back to hex).
- [ ] **Step 3: Add `lightingRows`** in `LegendTable.swift`, doc comment "Lighting keycodes `0x7800-0x784C`: face is the light, caption the action.":
  - `family(base: 0x7800, face: "BL", captions: ["On", "Off", "Tog", "-", "+", "Step", "Brth"])`
  - `family(base: 0x7820, face: "RGB", captions: ["Tog", "Next", "Prev", "H+", "H-", "S+", "S-", "V+", "V-", "Sp+", "Sp-"])`
  - `family(base: 0x782B, face: "RGB", captions: ["Pln", "Brth", "Rain", "Swrl", "Snak", "Knit", "Xms", "Grad", "Test"])`
  - `family(base: 0x7840, face: "RM", captions: ["On", "Off", "Tog", "Next", "Prev", "H+", "H-", "S+", "S-", "V+", "V-", "Sp+", "Sp-"])`
  - `rows = specialRows + magicRows + lightingRows`.
- [ ] **Step 4: Run** `swift test --filter LightingLegendTests` → PASS; `swift test --filter EntropyKeycodeCoverageTests` → FAIL on the 40 lighting codes ("is pending but already resolves").
- [ ] **Step 5: Remove** the three lighting blocks (backlight, RGB lighting, RGB matrix with their comments) from `pendingCodes`; only the specials block remains.
- [ ] **Step 6: Run** `swift test` → all PASS, `KeycodeGoldenTests` and `MagicLegendTests` unchanged.
- [ ] **Step 7: Commit** `feat(keycode-legends): lighting legends for 0x7800-0x784C`.

---

## Task 2: Real fit check and PNG dump — implements 2

**Covers:** 2.1, 2.2, 2.3
**Difficulty:** Normal
**Blocked by:** Task 1

**Files:**
- Modify: `Tests/CornixGhostTests/LegendTableFitTests.swift`

**Interfaces:**
- Consumes: `LightingLegendTests.golden` (Task 1), `KeyView.legendFits(for:key:unit:) -> KeyView.LegendFits`, `LegendFit.Result.truncated`, `KLEKey`, `ResolvedKey`.
- Produces: `dumpRow` (Contracts).

- [ ] **Step 1: Write** `lightingLegendsDrawnWhole()` in `LegendTableFitTests`: for each code in `LightingLegendTests.golden` and each scale in `[0.6, 1.0]`, `unit = CGFloat((34 * scale).rounded())`, build a 1u `KLEKey` and a `ResolvedKey` from the legend (as `dumpMagicRow` does), call `KeyView.legendFits`; expect every `fits.face` result and `fits.caption` to have `truncated == false`, `text` equal to the legend's own line or caption, and `text.count <= 4`; messages name the code and scale. Expect `fits.caption != nil`.
- [ ] **Step 2: Run** `swift test --filter lightingLegendsDrawnWhole` → PASS (deliberately not red: it characterises Task 1's rows, note it in apply.md; widest lighting line `Next` 14.2 pt against 15.7 pt at 0.6). A FAIL here means a legend must be shortened in the spec table first; stop and report.
- [ ] **Step 3: Refactor** `dumpMagicRow` into `dumpRow(codes:folder:name:)` (unchanged rendering, writes `<folder>/<name>-<scale>.png`); `dumpMagicRow` calls it with `0x7000...0x7022`, `/tmp/magic-legends`, `magic`; add `dumpLightingRow` calling it with the 40 golden codes, `/tmp/lighting-legends`, `lighting`. Both keep the `CORNIX_DUMP_KEYS` guard.
- [ ] **Step 4: Run** `swift build 2>&1 | grep -c warning` → `0`; `swift test` → all PASS.
- [ ] **Step 5: Render** `CORNIX_DUMP_KEYS=1 swift test --filter "dumpLightingRow|dumpMagicRow"`; open `/tmp/lighting-legends/lighting-0.6.png` and `lighting-1.0.png` and confirm every face and caption is whole (no `…`). Record the result in apply.md.
- [ ] **Step 6: Commit** `test(keycode-legends): real fit check and PNG dump for lighting legends`.

---

## Scenario → test

- Backlight legends → `LightingLegendTests.backlight`
- Underglow controls → `LightingLegendTests.underglowControls`
- Underglow presets → `LightingLegendTests.underglowPresets`
- RGB Matrix legends → `LightingLegendTests.rgbMatrix`
- Every lighting code has its legend → `LightingLegendTests.allForty`, `LightingLegendTests.golden`
- Codes between the families → `LightingLegendTests.betweenFamiliesAreFallback`
- Lighting legends drawn whole → `LegendTableFitTests.lightingLegendsDrawnWhole` (plus manual `dumpLightingRow` PNG)
- Lighting codes leave the pending list → `EntropyKeycodeCoverageTests.noFallbackOutsidePending`
