# Text for unclear icons Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/keycode-legends/spec.md` and `design.md`.

**Goal:** Show Del, Home, End, PgUp, PgDn and the non-MO layer ops as text, give `MO` an empty face, and remove the unused icons.

**Architecture:** `KeycodeLegends` and `KeycodeTables` produce text faces; `layerKeyFamilies` holds a text face per layer operation; `LayerResolver` skips the layer-name caption for `MO`. `KeyView` is unchanged.

**Tech Stack:** Swift 5, SwiftPM, Swift Testing.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `KeyIcon` | modified | removes `home, end, pageUp, pageDown, delete, layerMomentary, layerToggle, layerTo, layerDefault, layerOneShot, layerTapToggle`; `label` and `KeyIconSymbol.name(for:)` lose the same cases | no |
| `KeycodeLegends.layerKeyFamilies` | modified | `[(op: LayerOp, face: String)?]`: `TO "To"`, `MO ""`, `DF "Def"`, `TG "Tgl"`, `OSL "1x"`, `nil`, `TT "Tap"` | no |
| `KeycodeTables.systemIcons` | modified | drops `0x4A, 0x4B, 0x4C, 0x4D, 0x4E` | no |
| `KeycodeTables.navigation` | modified | `0x4C` text `"Del"` (was `"⌦"`) | no |

---

## Task 1: Legends and symbols — implements 1

**Covers:** 1.1, 1.2, 1.3
**Difficulty:** Normal
**Blocked by:** none
**Files:** `Sources/CornixGhost/KeycodeLegends.swift`, `Sources/CornixGhost/KeycodeTables.swift`, `Sources/CornixGhost/KeyIconSymbol.swift`, `Tests/CornixGhostTests/KeycodeLegendsTests.swift`, `Tests/CornixGhostTests/KeycodeGoldenTests.swift`, `Tests/CornixGhostTests/LayerResolverTests.swift`

- [ ] **Step 1:** In `KeycodeLegendsTests`, drop `.home/.end/.pageUp/.pageDown` from `iconKeys`; add tests `navigationAndDeleteAreText` (`0x4A→Home`, `0x4D→End`, `0x4B→PgUp`, `0x4E→PgDn`, `0x4C→Del`), `layerOperationsAreText` (`0x5200` is `To`, `0x5262` is `Tgl`, `0x5241` is `Def`, `0x5283` is `1x`, `0x52C3` is `Tap`, each with op and target) and change the `0x5221` expectation to `Legend(face: .text(""), targetLayer: 1, layerOp: .mo)`. Replace the `.layerTo/.layerTapToggle/…` expectations at lines 45-49. Change the `(3,4)` expectation in `fixtureLayerZeroPositions` to the empty-face `MO` legend.
- [ ] **Step 2:** In `KeycodeGoldenTests`, change `momentary(_:)` to `Expected(face: .text(""), …)` and the `0x4A/4B/4C/4D/4E` entries to `text("Home")`, `text("PgUp")`, `text("Del")`, `text("End")`, `text("PgDn")`.
- [ ] **Step 3:** Run `swift test --filter KeycodeLegendsTests` and `--filter KeycodeGoldenTests`; expect failures for exactly those cases.
- [ ] **Step 4:** Implement: delete the five entries from `systemIcons`, set `0x4C` to `"Del"` in `navigation`, switch `layerKeyFamilies` to the shape in Contracts and make `layerKey` build `Legend(face: .text(family.face), …)`.
- [ ] **Step 5:** Remove the eleven cases from `KeyIcon`, its `label` (the merged "Layer" case goes away) and `KeyIconSymbol`; update the `icons` list in `LayerResolverTests.iconSymbolsExist`.
- [ ] **Step 6:** `swift build` with zero warnings, run the two filtered suites, commit: `feat: show unclear keys as text`.

---

## Task 2: Resolver and prompt — implements 2

**Covers:** 2.1, 2.2
**Difficulty:** Easy
**Blocked by:** Task 1
**Files:** `Sources/CornixGhost/LayerResolver.swift`, `Tests/CornixGhostTests/LayerResolverTests.swift`, `Tests/CornixGhostTests/UnlockPromptTests.swift`

- [ ] **Step 1:** In `LayerResolverTests`, add `momentaryKeyHasNoCaption` (an `MO(1)` key on a layout with layer 1 named `Nav` resolves to caption `nil`, tint layer 1) and `toggleKeyKeepsLayerName` (`TG(1)` caption `Nav`); run, expect the first to fail.
- [ ] **Step 2:** In `LayerResolver.resolve`, compute the caption as `legend.layerOp` set and not `.mo` ? layer name : `legend.caption`.
- [ ] **Step 3:** Run `UnlockPromptTests`; if an `MO` unlock key is expected as a layer label, change it to the `row,col` fallback (the empty face gives an empty name); add a test for that fallback if none exists.
- [ ] **Step 4:** `swift test`; commit: `feat: no caption on momentary layer keys`.

---

## Task 3: Verification on the fixture — implements 3

**Covers:** 3.1, 3.2
**Difficulty:** Normal
**Blocked by:** Task 2
**Files:** none (a throwaway render under `/tmp`, nothing committed)

- [ ] **Step 1:** Build the app (`./scripts/build-app.sh`) and render or open the cached fixture layout for layers 0 to 4 at scales 0.6 and 1.0; note whether `PgUp`, `PgDn`, `Home`, `End`, `Del` render without the minimum scale of 0.5. Record findings in `verify.md` later.
- [ ] **Step 2:** `swift build` (zero warnings) and `swift test`; every test passes.
- [ ] **Step 3:** If a face hits the floor, stop and ask the owner (a smaller font changes the spec); otherwise nothing to commit.

---

## Scenario → test

- Layer keys carry a target → `KeycodeLegendsTests.layerKeysCarryTargetAndOperation` (updated `0x5221`)
- Layer key shows the layer name → `LayerResolverTests.toggleKeyKeepsLayerName`
- Momentary layer key has no caption → `LayerResolverTests.momentaryKeyHasNoCaption`
- Layer operations are text → `KeycodeLegendsTests.layerOperationsAreText`
- Icon keys → `KeycodeLegendsTests.iconKeys`
- Navigation and delete keys are text → `KeycodeLegendsTests.navigationAndDeleteAreText`
- Layer 0 positions, Golden list covers the fixture → `KeycodeGoldenTests`
- Layer key tint → existing `KeyTintTests` and `LayerResolverTests`
- Basic and modified keys, Shifted symbols, Shift with another modifier, Custom keycode, Other Cornix custom keycodes, Lookup by name, Multi-line short name, Profile colour replaces layer tint, Power and mouse keys, Mouse key captions, Transparent and none, Custom keycode out of range, Tap and hold keys, Wrapped icon keys, Media and system keys, Unknown keycode, Custom key on layer 3 → unchanged existing tests
