# Composed Modifier Legends Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Show modifier-wrapped keys with the key as face and the modifier symbols as caption.

**Architecture:** `KeycodeLegends.modified(_:)` returns `Legend(face: face(key), caption: modifiers)` using the existing `face(_:)` and `KeycodeTables.modifiers(_:)`; the lone-Shift shifted symbol and hex fallback stay. `KeyView` already draws the caption row, so it is unchanged unless the fit check fails.

**Tech Stack:** Swift 5, SwiftUI/AppKit, Swift Testing (`swift test`), macOS 14.

---

## Contracts

None – no new or modified type, signature or file format: `Legend` keeps its shape, only the values `modified(_:)` returns change (face is the key, caption is the modifier string).

---

## Task 1: Composed legend — implements 1

**Covers:** 1.1, 1.2, 1.3
**Difficulty:** Easy
**Blocked by:** none

Files: modify `Sources/CornixGhost/KeycodeLegends.swift`, `Tests/CornixGhostTests/KeycodeLegendsTests.swift`, `Tests/CornixGhostTests/KeycodeGoldenTests.swift`.

- [ ] **Step 1:** In `KeycodeLegendsTests.swift`, replace `legend(0x0806).text == "⌘C"` with `legend(0x0806) == Legend(face: .text("C"), caption: "⌘")`; replace `R⌃A`/`⌃A` with face `A` and captions `R⌃` / `⌃`; replace the `⇧⌘4` / `⇧←` test with `Legend(face: .text("4"), caption: "⇧⌘")` and `Legend(face: .icon(.arrowLeft), caption: "⇧")`; update `wrappedPowerAndMouseKeysAreNotHex` (`0x01A5` is `Legend(face: .icon(.power), caption: "⌃")`, `0x01D1` is `Legend(face: .icon(.mouse), caption: "⌃")`; the mouse button caption is dropped on purpose); add a test that a wrapper around an unknown base key (for example `0x0100 | 0x00FF`, check it has no legend first) is `isFallback`.
- [ ] **Step 2:** In `KeycodeGoldenTests.swift`, change the 14 entries: `0x0152: icon(.arrowUp, caption: "⌃")`, `0x024F/0x0250: icon(.arrowRight/.arrowLeft, caption: "⇧")`, `0x044F/0x0450` caption `⌥`, `0x064F/0x0650` caption `⇧⌥`, `0x0804: text("A", caption: "⌘")`, `0x082C: icon(.space, caption: "⌘")`, `0x084F/0x0850` arrows with `⌘`, `0x092C: icon(.space, caption: "⌃⌘")`, `0x0A21: text("4", caption: "⇧⌘")`, `0x0A22: text("5", caption: "⇧⌘")`; update the comments above them.
- [ ] **Step 3:** Run `swift test --filter KeycodeLegendsTests` and `--filter KeycodeGoldenTests`; expect failures on the changed entries.
- [ ] **Step 4:** In `modified(_:)`, replace the final lines with: `guard let caption = KeycodeTables.modifiers(mods), let face = face(key) else { return hex(code) }; return Legend(face: face, caption: caption)`; keep the lone-Shift branch first.
- [ ] **Step 5:** Run `swift build` (zero warnings) and `swift test`; expect all green.
- [ ] **Step 6:** Commit `feat: compose modifier-wrapped key legends as key face and modifier caption`.

---

## Task 2: Fit check — implements 2

**Covers:** 2.1, 2.2, 2.3
**Difficulty:** Normal
**Blocked by:** Task 1

Files: create `Tests/CornixGhostTests/ComposedLegendFitTests.swift`; modify `Sources/CornixGhost/KeyView.swift` only if the check fails.

- [ ] **Step 1:** Write `ComposedLegendFitTests`: decode the fixture layout, collect distinct codes in `0x0100...0x1FFF` that resolve to a non-fallback legend with a caption and no shifted-symbol face, add the synthetic codes `0x1F04` (`R⇧⌃⌥⌘`, five symbols with the `R` marker) and `0x0E04` (three symbols), and for scales 0.6 and 1.0 (`unit = round(34 * scale)`) measure the face text (`0.26 * unit`, rounded medium) and the caption (`0.15 * unit`) with `NSAttributedString.size()`; require width ≤ `unit * 0.92 - unit * 0.1` (cap minus the 0.05 padding on both sides). Icon faces are skipped for width but must not be empty. The NSFont measure approximates the SwiftUI rounded font and covers width only; Step 3 is the visual confirmation.
- [ ] **Step 2:** Run `swift test --filter ComposedLegendFitTests`; if a key exceeds the width, report it before touching `KeyView`.
- [ ] **Step 3:** Render layers 2 and 4 of the fixture at scales 0.6 and 1.0 with `ImageRenderer` (as `KeyRenderTests` does) or the built app, and inspect the 14 distinct keys; note the result in `apply.md`.
- [ ] **Step 4:** Run `swift build` (zero warnings) and `swift test`; commit `test: check composed modifier legends fit the cap at scales 0.6 and 1.0`.

---

## Scenario → test

- Basic and modified keys → `KeycodeLegendsTests.basicAndModifiedKeysShowLegends`
- Shifted symbols → `KeycodeLegendsTests.shiftedSymbols`
- Shift with another modifier or without a shifted form → `KeycodeLegendsTests.shiftWithOtherModifierOrNoShiftedForm`
- Composed legend for modifier-wrapped keys → `KeycodeGoldenTests` (14 entries)
- Right-hand modifier marker in a composed legend → `KeycodeLegendsTests.rightHandModifierShowsRightMarker`
- Composed legends fit the cap → `ComposedLegendFitTests`
- Wrapped power and mouse keys → `KeycodeLegendsTests.wrappedPowerAndMouseKeysAreNotHex` (updated)
- Modified key with an unknown base key → new `KeycodeLegendsTests` fallback test
- Layer keys carry a target, Layer key shows the layer name, Momentary layer key has no caption, Layer operations are text, Custom keycode, Other Cornix custom keycodes, Lookup by name, Multi-line short name, Profile colour replaces layer tint, Power and mouse keys, Mouse key captions, Transparent and none, Custom keycode out of range, Tap and hold keys, Wrapped icon keys and right-hand modifiers, Icon keys, Navigation and delete keys are text, Media and system keys, Unknown keycode → unchanged: `layerKeysCarryTargetAndOperation`, `LayerResolverTests.layerKeyCaptionUsesLayerName`, `LayerResolverTests.momentaryKeyHasNoCaption`, `layerOperationsAreText`, `bluetoothProfilesHaveGlyphAndDot`, `cornixActionKeys`, `lookupIsByNameNotIndex`, `unknownCustomNameKeepsShortName`, `KeyRenderTests.profileColourReplacesLayerTint`, `powerAndMouseKeys`, `mouseCaptions`, `transparentAndNoneKeys`, `customKeycodeOutOfRangeFallsBackToHex`, `tapAndHoldKeys`, `wrappedIconKeysAndRightHandModifiers`, `iconKeys`, `navigationAndDeleteAreText` and the golden list for media and unknown keys
