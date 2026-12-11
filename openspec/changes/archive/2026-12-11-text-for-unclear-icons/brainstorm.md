## Design Summary

Source: GitHub issue #34 (child of audit #22), refined with the owner in the brainstorm. Rule from the owner: an icon only where the meaning is obvious, otherwise a short text; a layer key needs no glyph at all, because the cap colour already shows its target layer.

- **Page and edge keys**: Page Up, Page Down, Home and End become text: `PgUp`, `PgDn`, `Home`, `End`.
- **Delete**: becomes text `Del` (owner request). Backspace keeps its icon.
- **Layer operations other than momentary**: `TG`, `TO`, `DF`, `OSL`, `TT` become short readable words, keeping the layer-name caption and the target-layer tint:

| Key | Meaning | Old icon | New text |
|---|---|---|---|
| `TG(n)` | toggle layer n on and off | stacked layers, top filled | `Tgl` |
| `TO(n)` | switch to layer n, turning the others off | stacked layers, down-right arrow | `To` |
| `DF(n)` | make layer n the default layer | stacked layers, bottom filled | `Def` |
| `OSL(n)` | layer n for the next key press only | stacked layers, down-forward arrow | `1x` |
| `TT(n)` | hold like `MO`, tap several times to toggle | stacked layers, middle filled | `Tap` |

- **MO(n)**: no icon, no text, no caption. The cap tint (target layer colour) is the whole legend.

Living specs involved: `keycode-legends`, requirement "QMK v6 keycode legends" and scenarios "Layer keys carry a target", "Layer key shows the layer name", "Icon keys", "Layer 0 positions". `layout-view` is the source of the layer-name caption and tint rules. This change **alters** these statements on purpose: Home, End, PgUp, PgDn and Delete are no longer icon keys, layer keys other than `LT` no longer all use a layer icon, and `MO` has no caption.

## Alternatives Considered

### Alternative A: Short readable words for non-MO ops, empty face for `MO`
- **Approach**: As in the table above.
- **Pros**: Meaning is easier to guess than QMK names; `MO` is clean because colour already says everything; removes eleven icon cases.
- **Cons**: Words differ from QMK names; `MO` caption is gone, so only colour shows the target layer.
- **Why not chosen**: This is the chosen approach.

### Alternative B: QMK names (`TG`, `TO`, `DF`, `OSL`, `TT`), `MO` keeps icon
- **Approach**: What the issue text literally says.
- **Pros**: Familiar to QMK users; smallest change.
- **Cons**: The owner does not recognise the abbreviations; the `MO` icon is redundant with the cap colour.
- **Why not chosen**: Owner prefers readable words and no `MO` glyph.

### Alternative C: Keep or redraw layer icons
- **Approach**: Draw distinct glyphs per operation.
- **Pros**: Uniform look.
- **Cons**: Custom art for keys the user does not use; still has to be learned.
- **Why not chosen**: Breaks the "never an icon the user has to guess" rule.

## Agreed Approach

Alternative A, approved by the owner including the mapping table.

## Key Decisions

- `Del` replaces the delete icon; the arrows, Backspace, Enter and the other obvious icons stay.
- Non-MO layer keys keep the layer-name caption and target-layer tint; `LT` is unchanged.
- `MO` shows an empty face and no caption; the tint is its legend.
- `PDF` and `LM` (issue #31) are not in the code yet; when #31 adds them they follow the same text rule.

## Open Questions

- Whether `PgUp`, `PgDn`, `Home`, `Tgl` fit a 20 px cap at scale 0.6 without hitting the minimum scale: checked on the fixture during verification, no decision needed now.
