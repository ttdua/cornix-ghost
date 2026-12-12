## Context

`KeycodeLegends.modified(_:)` turns a wrapped key into face plus modifier caption (#42). Icons are `KeyIcon` cases drawn from SF Symbols by `KeyIconSymbol`, except `.bluetooth`, which `KeyView` draws with `BluetoothGlyph`. `LegendFit` fits text at 96 % of the available width. See `brainstorm.md` for the agreed legend table.

## Goals / Non-Goals

**Goals:** icon-first legends for the keys of #43; static drawing; no new dependency.

**Non-Goals:** reading macro contents; per-user shortcut remapping; changing other keys.

## Decisions

- **Hybrid resolution (rule plus table).** `modified()` first consults a small `[UInt16: Legend]` table of the six system chords (keyed by exact code), then a rule for `KC_LEFT`/`KC_RIGHT` that reads the modifier set with the right-hand bit masked out, then the existing face-plus-caption path. A table alone misses variants; a rule alone makes the one-off chords convoluted.
- **`KC_F11` is a basic key**, so `basic(_:)` maps it to the desktop icon; the icon-key table (`KeycodeTables.iconKeys`) already exists for this.
- **New `KeyIcon` cases:** `home`, `spotlight`, `emoji`, `desktop`, `missionControl`, `crop`, `shot`, `lineLeft`, `lineRight`, `macro`, plus code-drawn `barLeft`, `barRight`, `blockNarrowLeft`, `blockNarrowRight`, `blockWideLeft`, `blockWideRight`. SF Symbols (all verified on macOS 14): `house`, `magnifyingglass`, `face.smiling`, `desktopcomputer`, `rectangle.3.group`, `viewfinder`, `camera.viewfinder`, `arrow.left.to.line`, `arrow.right.to.line`, `wand.and.stars` for macro (generic, not tied to AppPrev).
- **Code-drawn arrows** reuse the `.bluetooth` path: `KeyIconSymbol.name` returns nil and `KeyView` draws a `Shape` (`ArrowCursorGlyph` with a `style` of bar, narrow block, wide block, and a direction). Mirrored for right. Defined in `Icon.swift` next to `BluetoothGlyph`.
- **Macro:** `Range.macro` returns `.icon(.macro)` with caption `"\(n)"`.
- **`PgUp`/`PgDn`:** text `Pg\nUp`, `Pg\nDn` through `KeycodeTables`; `LegendFit.lines` already sizes each line. Two-line height at 6 pt is checked by a test.
- **Margin 0.98:** one constant in `LegendFit`; re-measure the fixture with the fit tests.
- **Right-hand bit ignored** for arrow chords: the function is identical, so no `R` marker.

## Risks / Trade-offs

- [Shortcut icons assume macOS defaults] → documented in the spec; a user remap shows the default meaning.
- [`Word` borderline at 6 pt] → 98 % margin plus a fit test at scale 0.6; if it still truncates, shorten the caption rather than lower the floor.
- [Bar/Block shapes unclear at small size] → render check through the existing PNG dump aid before approval.
- [Margin 0.98 narrows the safety gap between NSFont and SwiftUI] → rendered-image check in the plan.

## Open Questions

None.
