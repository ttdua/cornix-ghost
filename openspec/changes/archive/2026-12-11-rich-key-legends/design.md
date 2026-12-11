## Context

`KeycodeLegends.legend(for:custom:)` is a pure function returning `Legend(text, isTransparent, targetLayer)`. `LayerResolver` copies `text` and `targetLayer` into `ResolvedKey(legend: String, dimmed, tintLayer)`, and `KeyView` draws a `Text` on a cap tinted by `LayerPalette`. `KeycodeTables` holds the basic-key table and modifier symbols. `GhostModel` already owns layer names through `Settings.layerNames` and republishes on rename, but legends are resolved without them.

## Goals / Non-Goals

**Goals:**
- Every key shows what it sends; every keycode in the user's keymap is covered by a golden test.
- Icons, captions, layer names and tint are data, testable without UI.
- No new timers, no extra redraws: a key view still redraws only when its resolved value changes.

**Non-Goals:**
- Glow, animation, cap redraw, display modes, live keys.
- Non-US layouts for shifted symbols.

## Decisions

- **`Legend.Face`**: `enum Face { case text(String), icon(KeyIcon) }`, plus `caption: String?`, `layerOp: LayerOp?`, `isFallback: Bool`. `KeyIcon` is a plain enum of ids; the view maps it to an SF Symbol or a drawn shape. Why: keeps `KeycodeLegends` UI-free and the data comparable. Alternatives: Unicode glyphs (no caption, inconsistent rendering), view-side decoding (untested logic).
- **Layer names are injected, not read by `KeycodeLegends`**: `LayerLegends.resolve` and `LayerResolver.resolve` take a `layerName: (Int) -> String` closure; the resolver fills the caption of layer keys and `LT`. Why: `KeycodeLegends` stays a pure keycode map and the name source stays `Settings`. `ResolvedKey` carries the legend and the caption, so a rename changes only the keys that show that layer.
- **Shifted symbols**: a table from basic code to shifted character (US ANSI). Applied only when the mod field is exactly left or right shift. Otherwise the wrapper shows the modifiers followed by the key.
- **Icon scope**: an icon replaces text only for an unwrapped key. Wrapped keys (`⌘←`) stay text so the combination reads in order.
- **Layer keys**: `TO/MO/DF/TG/OSL/TT` get a per-operation icon and the layer name caption; `LT` keeps the tap key as face with the layer name caption. `LayerAction` is not reused for display; it is a tracking concern and does not decode the hold modifier of mod-tap.
- **Mod-tap**: face is the tap key; caption is the modifier symbols from the existing modifier table.
- **Fallback**: `isFallback` marks hex text so the view draws it smaller and at reduced opacity.
- **Table audit**: tables are checked against the QMK v6 keycode map used by Vial (basic, mouse, locking, international and language keys). Codes in the real keymap not in the tables, such as `0x00D3`, are resolved from that map and recorded in the golden test.
- **Layer rename**: the `settings.$layerNames` sink in `GhostModel` re-resolves the keys (`publishResolved`) after the value changes, since resolved captions now depend on names. One `layerName(for:)` function backs the badge, the HUD and the resolver closure.
- **Cap layout**: text or icon is centred; the caption sits below it in a smaller size, one line, scaled down and tail-truncated; a two-line custom short name with a caption keeps both lines and shrinks.
- **Text consumers**: `UnlockPrompt` reads the legend text. `KeyIcon` gets a plain-text `label` (for example "Shift", "Space") that it uses, so icon keys still name the key to press.
- **Redraw cost**: `ResolvedKey` stays `Equatable` and small; icons are static enum values, so the existing equatable `KeyView` diff is enough.

## Risks / Trade-offs

- A key of the user's keymap may mean something other than the table says (mouse codes differ between QMK versions) → confirm each against the Vial v6 map and keep the golden list as the check.
- Shifted legend assumes a US host layout → documented as a non-goal.
- Long layer names do not fit a cap → one line, `minimumScaleFactor`, truncated tail.
- SF Symbol availability on macOS 14 → use symbols present on 14, or a drawn shape if one is missing.

## Migration Plan

None; no stored data changes. Rollback by revert.
