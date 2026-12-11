## Context

`Legend` (face, caption, layer data, flags) is resolved by `KeycodeLegends.legend(for:custom:)` and copied into `ResolvedKey` by `LayerResolver`; `KeyView` draws `.icon` faces through `KeyIconSymbol` (SF Symbols). SF Symbols has no Bluetooth glyph, and the project rule is that no third-party assets are used. `Equatable` `KeyView` skips redraws when the resolved key is unchanged, so any new visual input must live in `ResolvedKey`.

## Goals / Non-Goals

**Goals:**
- Profile colour as data (testable without rendering), fixed on the face, independent of the layer tint.
- Name-based lookup of Cornix custom keycodes.
- One drawn glyph reused by five keycodes.

**Non-Goals:**
- Destructive outline (#33), keycode coverage (#31), other firmware names, macro names.

## Decisions

- **Profile colour as `Legend.badge: ProfileDot?`** (enum `green | red | blue`), carried to `ResolvedKey.badge`. Over three coloured icon cases (colour baked into icon identity, glyph duplicated) and a `●` in the caption (uncontrolled size, clashes with #35). Public contract recorded in plan.md.
- **Drawn glyph as a SwiftUI `Shape`** (`BluetoothGlyph`) in `Icon.swift`, stroked at `0.34 * unit` tall (floor 11 pt, so it stays readable at scale 0.6), same approach as `GhostShape`. `KeyIconSymbol.name(for:)` becomes optional: `nil` for `.bluetooth`, so the view picks Shape or `Image(systemName:)`.
- **Colour on the cap, not a dot (changed in apply iteration 2 after the user reviewed renders):** a dot read as clutter at scale 0.6. `KeyView` uses the profile colour as the cap tint (fill 0.28, border 0.85, as the layer tint does), replacing the layer tint; no profile number is shown (the user does not want one). The earlier dot placement (circle at the cap corner) is dropped.
- **Name lookup:** `customKey` reads `custom[index].name` and consults a static name→`Legend` table (`BT0`, `BT1`, `BT2`, `NEXT_BT`, `PREV_BT`, `CLR_BT`, `SWITCH`, `CLR_PEER`). A miss or an out-of-range index keeps today's behaviour (`shortName` text, hex fallback).
- **Mouse and power:** `KeyIcon.power` (`power`) and `KeyIcon.mouse` (`computermouse`). The mouse caption table replaces the old text table for `0xCD–0xDF`; `basic()` returns icon plus caption. A wrapped mouse key (for example `LT(1,KC_BTN1)`) shows the mouse icon with the existing hold caption; the number is not shown there (accepted, rare).
- `SWITCH` face is the text `USB\nBLE` (two short lines, within the 3-line limit, no icon: not obvious).

## Risks / Trade-offs

- [Glyph unreadable at scale 0.6 (cap about 20 px)] → draw with a stroke width proportional to size, check by screenshot at 0.6 and 1.0 for BT0–2.
- [`Legend`/`ResolvedKey` grow by one field] → optional with `nil` default; `Equatable` keeps redraw skipping correct.
- [Profile colour hides the layer tint on BT keys] → accepted: the Cornix itself signals the profile by colour. Colour is the only profile signal, so it is not readable without colour vision (accepted by the user).
