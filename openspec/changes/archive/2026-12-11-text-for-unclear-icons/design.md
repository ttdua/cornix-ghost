## Context

`KeycodeLegends.legend(for:custom:)` returns a `Legend` with a face (`.text` or `.icon(KeyIcon)`). Navigation keys get their icon from `KeycodeTables.systemIcons`; the text `Home`, `PgUp`, `End`, `PgDn` and `⌦` already exist in the `navigation` table. Layer keys come from `layerKeyFamilies` with one icon per family. `LayerResolver` replaces the caption of any key with a `layerOp` by the layer name.

## Goals / Non-Goals

**Goals:**
- Text for Home, End, PgUp, PgDn, Del and the five non-MO layer ops; an empty face for `MO`.
- Remove every `KeyIcon` case and symbol left without a use.

**Non-Goals:**
- No `PDF`/`LM` support (#31), no change to `LT`, mod-tap, media, mouse or modifier legends, no change to layer tint or `KeyView` drawing.

## Decisions

- **Reuse the text tables for the nav keys and Del**: delete their entries from `systemIcons` and the `.delete` case; the existing `navigation` table gives the text, and `0x4C` text changes from `⌦` to `Del`. Cheapest change, and no new lookup.
- **Layer family table holds a face instead of an icon**: `layerKeyFamilies` becomes `(op, text)`, with `.text("")` for `MO`. The legend data (`layerOp`, `targetLayer`) is unchanged, so tint and layer tracking are unaffected.
- **Resolver caption rule**: the layer-name caption applies when `layerOp` is set and is not `.mo`; `MO` gets no caption. Alternative considered: keep the caption and drop it in the view; rejected because the resolved key would then differ from what is drawn.
- **Empty face for `MO`, no new face case**: `Face.text("")` already draws nothing, so `KeyView` needs no change.

## Risks / Trade-offs

- [Unlock prompt "Hold …" shows `row,col` when an unlock key is `MO`, because the face is empty] → accepted: the real unlock keys are not `MO`; revisit if that changes.
- [Four-character text may hit the minimum scale at 0.6] → measure on the fixture in verification; the fallback is a smaller font, which would be a spec change and goes back to the owner.
- [`MO` shows no layer name any more, only colour] → owner decision; the HUD still shows the active layer name.
