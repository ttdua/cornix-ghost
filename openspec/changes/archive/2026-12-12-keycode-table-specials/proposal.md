## Why

After the data-driven table (#45), 22 Entropy keycodes in `0x7C00-0x7C7B` still show hex such as `0x7C14`, and the dynamic families `TD(n)`, `PDF(n)` and `LM(layer,mods)` show hex too. These keys are rare and cryptic, so a hex code or a terse abbreviation tells the user nothing. Legends made of an icon for the function and a small caption close the gap and let the coverage test drop its specials group (PR 3 of 3 for issue #31).

## What Changes

- Add table rows for the 22 special codes; each shows an icon for its function and a short caption, except the space-cadet keys, which show the typed bracket with the hold modifier as caption.
- Add generated rows for `TD(n)` (`0x5700-0x57FF`), `PDF(n)` (`0x52E0-0x52FF`) and `LM(layer,mods)` (`0x5000-0x51FF`), and a new `LM` layer operation. Widen the special-code gate of `KeycodeLegends` to `0x5000-0x7FFF`; the earlier resolvers still run first.
- Add 14 key icons with SF Symbol names. The layer resolver keeps the modifier caption of an `LM` key instead of replacing it with the layer name.
- Remove the specials group from the test's pending list; only the lighting codes stay pending until #46 lands.
- One-shot mods `0x52A1-0x52BF` keep their layer-key resolver; `0x52A0` stays hex. Nothing is destructive. The 137 fixture goldens do not change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `keycode-legends`: adds the requirement "Special and dynamic keycode legends" and modifies "Table-driven special keycode legends" (the table now also serves the `TD`, `PDF` and `LM` ranges, and an `LM` modifier caption may exceed four characters). "QMK v6 keycode legends" and "Destructive key flag" are not edited.

## Impact

- Code: `LegendTable.swift` (rows and generators), `KeycodeLegends.swift` (gate, `LayerOp.lm`, `KeyIcon` cases), `KeyIconSymbol.swift`, `LayerResolver.swift` (caption rule).
- Tests: new `SpecialLegendTests`, extended `LegendTableFitTests`, `LegendTableTests`, `EntropyKeycodeCoverageTests`, `LayerResolverTests`.
- No dependency, protocol or performance impact (static table lookup, SF Symbols already used).
