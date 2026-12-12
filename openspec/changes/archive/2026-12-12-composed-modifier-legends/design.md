## Context

`KeycodeLegends.modified(_:)` handles the QMK v6 modifier-wrapper range. Today it returns `Legend(face: .text(symbols + text))`, or the shifted symbol for a lone Shift. Mod-tap and layer-tap already return a key face with a caption, and `KeyView` draws a caption row (`0.15 * unit`) under the face. `KeycodeTables.modifiers(_:)` builds the symbol string (order `⇧⌃⌥⌘`, `R` prefix for right-hand).

## Goals / Non-Goals

**Goals:**
- Wrapped keys show the key as face and the modifier symbols as caption, with icons for arrows and space.
- None of the 14 fixture codes reaches the minimum scale factor at scales 0.6 and 1.0.
- Lone-Shift shifted symbols unchanged.

**Non-Goals:**
- No change to `KeyView` fonts, mod-tap, layer-tap or one-shot legends.
- No new modifier glyphs or names; no macro or tap-dance name lookup.

## Decisions

- **Reuse `face(_:)` and `KeycodeTables.modifiers`** in `modified(_:)`: the wrapped key's face follows the unwrapped-key rule (icon if any, else text), the caption is the modifier string. Alternative considered: a two-line text face; rejected because it cannot use icons and keeps one weight.
- **Keep the lone-Shift check first**, so `LSFT(KC_1)` stays `!` with no caption.
- **Unknown base key or empty modifier set** keeps the hex fallback.
- **Fit check as a unit test**: measure the face and caption text with `NSFont` at the view's sizes (`0.26 * unit` face, `0.15 * unit` caption, cap `unit * 0.92` minus padding) at scales 0.6 and 1.0, for every wrapped code in the fixture. Font sizes change only if this check fails.

## Risks / Trade-offs

- [Caption row reduces room for the face] → face stays a single glyph or icon, far under the width limit; checked by the fit test.
- [Widest caption `R⇧⌥⌘`-style could shrink] → fixture maximum is two symbols; the fit test also covers a three-symbol and an `R` case.
- [Other wrapped keys not in the fixture change too] → intended; covered by unit tests for `R` and multi-modifier cases.
