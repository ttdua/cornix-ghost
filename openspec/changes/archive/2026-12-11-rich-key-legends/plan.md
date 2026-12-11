# Rich Key Legends Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Every key cap shows what the key sends, with icons, captions and layer-tinted layer keys, verified key by key on the real keymap.

**Architecture:** `KeycodeLegends` stays a pure keycode → `Legend` function; `Legend` gains a face, caption, layer operation and fallback flag. `LayerResolver` fills layer-key captions from an injected layer-name lookup; `KeyView` draws the face.

**Tech Stack:** Swift 5, SwiftUI, SF Symbols (in-app glyphs only), Swift Testing.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `Legend` | modified | `struct Legend: Equatable { var face: Face; var caption: String? = nil; var isTransparent = false; var targetLayer: Int? = nil; var layerOp: LayerOp? = nil; var isFallback = false }`; `var text: String` computed (text face, else `""`) | no |
| `Legend.Face` | new | `enum Face: Equatable { case text(String), icon(KeyIcon) }` | no |
| `KeyIcon` | new | `enum KeyIcon: Equatable` with cases for shift, control, option, command, capsLock, backspace, delete, enter, tab, escape, space, arrowUp/Down/Left/Right, home, end, pageUp, pageDown, playPause, next, previous, stop, volumeUp, volumeDown, mute, brightnessUp, brightnessDown, eject, printScreen, layerMomentary, layerToggle, layerTo, layerDefault, layerOneShot, layerTapToggle | no |
| `LayerOp` | new | `enum LayerOp: Equatable { case mo, tg, to, df, osl, tt, lt }` | no |
| `KeycodeTables.shifted(_:)` | new | `static func shifted(_ code: UInt16) -> String?` | no |
| `KeycodeTables.icon(_:)` | new | `static func icon(_ code: UInt16) -> KeyIcon?` | no |
| `KeyIcon.label` | new | `var label: String` plain-text name ("Shift", "Space"), used by `UnlockPrompt` | no |
| `GhostModel.layerName(for:)` | new | `func layerName(for layer: Int) -> String` (user name else `Layer n`), shared by `layerName` and the resolver closure | no |
| `ResolvedKey` | modified | `struct ResolvedKey: Equatable { var face: Legend.Face; var caption: String?; var dimmed: Bool; var tintLayer: Int?; var isFallback: Bool }` | no |
| `LayerResolver.resolve` | modified | `static func resolve(layout: VialLayout, layer: Int, row: Int, col: Int, layerName: (Int) -> String) -> ResolvedKey` | no |
| `LayerLegends.resolve` | modified | adds `layerName: (Int) -> String` | no |

---

## Task 1: Legend model and tables — implements 1

**Covers:** 1.1, 1.2, 1.3, 1.4, 1.5
**Difficulty:** Hard
**Blocked by:** none

Files: modify `Sources/CornixGhost/KeycodeLegends.swift`, `Sources/CornixGhost/KeycodeTables.swift`; temporary compile fix in `Sources/CornixGhost/LayerResolver.swift` (use `legend.text` only until Task 3).

- [ ] **Step 1:** Write failing tests in `KeycodeLegendsTests` for a shifted symbol (`0x021F` → `@`), a lone arrow (icon), `0x5221` (icon `layerMomentary`, op `mo`, target 1) and `0x7F00` (flagged fallback).
- [ ] **Step 2:** Add `KeyIcon`, `LayerOp` and `Legend.Face`; give `Legend` the Contracts shape with a computed `text`.
- [ ] **Step 3:** Audit `basicKeys` against the Vial QMK v6 map; add the missing mouse, locking, international, language, system and brightness codes (start from `0x00D3` in the real keymap).
- [ ] **Step 4:** Add `shifted` (US ANSI) and `icon`; use `shifted` only when the mod field is exactly `0x02` or `0x12`.
- [ ] **Step 5:** Map layer keys, mod-tap (caption = modifier symbols), `LT`, one-shot mods and the hex fallback.
- [ ] **Step 6:** Handle icon faces for wrapped taps (`LT(1,KC_SPC)` → Space icon), the `R` caption on right-hand modifiers and multi-modifier one-shots as text.
- [ ] **Step 7:** Update the old `KeycodeLegendsTests` expectations (`MO(1)`, `Vol+`, layer 0 `(3,4)`), `swift build` (zero warnings), run the tests, commit `feat: rich legend model and tables`.

---

## Task 2: Per-key golden tests — implements 2

**Covers:** 2.1, 2.2, 2.3, 2.4
**Difficulty:** Normal
**Blocked by:** Task 1, Task 3 (tasks.md says 1, 3; the golden test resolves through the new `ResolvedKey`)

Files: create `Tests/CornixGhostTests/KeycodeGoldenTests.swift`; modify `Tests/CornixGhostTests/KeycodeLegendsTests.swift`.

- [ ] **Step 1:** Dump the distinct keycodes of the fixture keymap (about 130, listed in `brainstorm.md` analysis); for each, write the expected legend by reading the QMK v6 map, not the current output.
- [ ] **Step 2:** Check in the golden table (`[UInt16: ExpectedLegend]`) and the test that decodes the fixture, asserts each keycode equals its entry, no entry is unused, no standard key is a fallback.
- [ ] **Step 3:** Add focused tests for shifted symbols, modifier wrappers (including `⇧⌘4`, `⇧←`), icon keys, media and system keys, layer keys, mod-tap, `LT`, one-shot and unknown.
- [ ] **Step 4:** Run `swift test`; commit `test: golden legends for the real keymap`.

---

## Task 3: Resolver, layer names and key cap — implements 3

**Covers:** 3.1, 3.2, 3.3, 3.4, 3.5, 3.6
**Difficulty:** Normal
**Blocked by:** Task 1

Files: modify `Sources/CornixGhost/LayerResolver.swift`, `LayerLegends.swift`, `GhostModel.swift`, `KeyView.swift`, `UnlockPrompt.swift`, `KeycodeLegends.swift` (icon `label`), `Tests/CornixGhostTests/LayerResolverTests.swift`, `GhostModelLiveTests.swift`, `UnlockPromptTests.swift`.

- [ ] **Step 1:** Failing tests: `MO(1)` with name `Nav` has caption `Nav`, unnamed has `Layer 1`; tint equals target; renaming layer 2 leaves a key showing layer 1 equal.
- [ ] **Step 2:** Extend `ResolvedKey` and the two `resolve` functions per Contracts; the layer-key and `LT` caption comes from `layerName`.
- [ ] **Step 3:** In `GhostModel`, pass a lookup from `settings.layerNames` (`"Layer n"` fallback, matching `layerName`).
- [ ] **Step 4:** In `KeyView`, draw the icon (SF Symbol from a `KeyIcon` → symbol-name function that falls back to a drawn shape if a symbol is missing on macOS 14), the small caption, and a smaller dimmed hex fallback; keep the lineLimit rule for text.
- [ ] **Step 5:** `UnlockPrompt` uses `KeyIcon.label` for icon keys; test an icon key in `UnlockPromptTests`.
- [ ] **Step 6:** Make the `settings.$layerNames` sink call `publishResolved()` after the change; add a `GhostModelLiveTests` test that a rename updates `resolvedKeys` captions; fix old `ResolvedKey` expectations in `LayerResolverTests` and `GhostModelLiveTests`.
- [ ] **Step 7:** `swift build` zero warnings, `swift test`, commit `feat: draw icons, captions and layer names on key caps`.

---

## Task 4: Per-key check on the real keymap — implements 4

**Covers:** 4.1, 4.2, 4.3
**Difficulty:** Easy
**Blocked by:** Task 2, Task 3

Files: none (notes go in `apply.md`); fixes land in the files of Tasks 1–3.

- [ ] **Step 1:** `swift build` and `swift test`; record the summary.
- [ ] **Step 2:** `./scripts/build-app.sh`, load the fixture keymap, step through every layer and compare each key to the golden list; list any wrong glyph or hex and fix it with a test first.
- [ ] **Step 3:** Compare `footprint <pid>` and idle CPU with `main`; confirm no timer was added.

---

## Scenario → test

- Basic and modified keys → `KeycodeLegendsTests.basicAndModifiedKeysShowLegends`
- Shifted symbols → `KeycodeLegendsTests.shiftedSymbols`
- Shift with another modifier or without a shifted form → `KeycodeLegendsTests.shiftWithOtherModifierOrNoShiftedForm`
- Layer keys carry a target → `KeycodeLegendsTests.layerKeysCarryTargetAndOperation`
- Layer key shows the layer name → `LayerResolverTests.layerKeyCaptionUsesLayerName`
- Custom keycode → `KeycodeLegendsTests.customKeycodeShowsShortName`
- Multi-line short name → `KeycodeLegendsTests.multiLineShortNameKeepsBothLines`
- Transparent and none → `KeycodeLegendsTests.transparentAndNoneKeys`
- Custom keycode out of range → `KeycodeLegendsTests.customKeycodeOutOfRangeFallsBackToHex`
- Wrapped icon keys and right-hand modifiers → `KeycodeLegendsTests.wrappedIconKeysAndRightHandModifiers`
- Tap and hold keys → `KeycodeLegendsTests.tapAndHoldKeys`
- Icon keys → `KeycodeLegendsTests.iconKeys`
- Media and system keys → `KeycodeLegendsTests.mediaAndSystemKeys`
- Unknown keycode → `KeycodeLegendsTests.unknownKeycodeIsFlaggedHex`
- Layer 0 positions → `KeycodeLegendsTests.fixtureLayerZeroPositions`
- Custom key on layer 3 → `KeycodeLegendsTests.fixtureCustomKeyOnLayerThree`
- Golden list covers the fixture → `KeycodeGoldenTests.everyFixtureKeycodeHasGoldenEntry`
- Layer key tint → `LayerResolverTests.layerKeyTintEqualsTarget`
- Layer rename refresh (design) → `GhostModelLiveTests.renamingLayerUpdatesCaptions`
