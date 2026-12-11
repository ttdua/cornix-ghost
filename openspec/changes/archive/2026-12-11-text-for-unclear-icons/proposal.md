## Why

Some key legends are icons whose meaning has to be guessed: Page Up/Down and Home/End use look-alike arrows and chevrons, and five layer operations use stacked-layer icons that differ by a few pixels at 9 pt. The owner's rule is an icon only where the meaning is obvious, otherwise short text. Fixing it now makes the overlay readable on the real keymap and clears the audit in #22.

## What Changes

**Navigation and delete keys**
- From: Home, End, PgUp, PgDn and Delete show icons.
- To: they show the text `Home`, `End`, `PgUp`, `PgDn` and `Del`.
- Reason: the icons read as generic or diagonal arrows.
- Impact: non-breaking, visual only.

**Layer keys**
- From: all of `MO/TG/TO/DF/OSL/TT` show a stacked-layers icon, with the layer name as caption.
- To: `TG`, `TO`, `DF`, `OSL`, `TT` show `Tgl`, `To`, `Def`, `1x`, `Tap` with the layer-name caption and target-layer tint; `MO` shows an empty face and no caption, its tint being the legend.
- Reason: the five icons are nearly identical; the `MO` colour already shows the target layer.
- Impact: non-breaking, visual only; the unlock "Hold …" prompt falls back to `row,col` for an `MO` key.

Eleven now-unused `KeyIcon` cases and their SF Symbol names are removed.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `keycode-legends`: the "QMK v6 keycode legends" requirement changes which keys use an icon face and how layer keys are shown; scenarios "Layer keys carry a target", "Layer key shows the layer name", "Icon keys" and "Layer 0 positions" change with it, and three are added: "Momentary layer key has no caption", "Layer operations are text" and "Navigation and delete keys are text".

## Impact

`Sources/CornixGhost/KeycodeLegends.swift`, `KeycodeTables.swift`, `KeyIconSymbol.swift`, `LayerResolver.swift`; tests `KeycodeLegendsTests`, `KeycodeGoldenTests`, `LayerResolverTests`, `UnlockPromptTests`. No dependency, protocol or schema change.
