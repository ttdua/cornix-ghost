## Why

Keys that wrap a base key in modifiers (`LGUI(KC_A)` style) render as one text string on a 1-unit cap. The string shrinks toward the 0.5 minimum scale factor, is hard to scan, and mixes modifier glyphs and key at one weight. The real Cornix keymap has 14 such distinct codes, so the problem shows up daily on layers 2 and 4. Issue #30 (parent audit #22) asks for a legend where the key stays large and the modifiers read as a caption.

## What Changes

**Modifier-wrapped keys**
- From: one text face, modifier symbols followed by the key (`⌘A`, `⇧⌘4`, `⌘␣`, `⇧→`).
- To: the key is the face (text, or the existing icon for arrows and space), the modifier symbols are the caption (`A` over `⌘`, `4` over `⇧⌘`, space icon over `⌘`, arrow icon over `⇧`).
- Reason: readable at scales 0.6 and 1.0 without reaching the minimum scale factor; reuses the face-plus-caption shape of mod-tap and layer-tap.
- Impact: non-breaking; legends of 14 fixture codes change, plus any other wrapped key.

A lone Shift on a key that has a shifted symbol still shows the symbol (`!`, `{`) with no caption. The right-hand marker `R` stays part of the modifier caption (`R⌃`).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `keycode-legends`: the requirement "QMK v6 keycode legends" changes how modified keys are shown (face = key, caption = modifiers). The scenarios "Basic and modified keys" and "Shift with another modifier or without a shifted form" are replaced on purpose; a new scenario covers the composed legend and the `R` marker.

## Impact

- `Sources/CornixGhost/KeycodeLegends.swift`: `modified(_:)`.
- `Tests/CornixGhostTests/KeycodeGoldenTests.swift`, `KeycodeLegendsTests.swift`: updated expectations, new fit check.
- `openspec/specs/keycode-legends` (delta spec). No change to `KeyView`, `layout-view`, dependencies or public API.
