## 1. Icons and layer operation

Blocked by: none

- [x] 1.1 Add the 14 `KeyIcon` cases with `label`, their SF Symbol names in `KeyIconSymbol`, and `LayerOp.lm`; test that each symbol exists via `NSImage(systemSymbolName:)` and that `KeyIconSymbol` covers every case
- [x] 1.2 In `LayerResolver`, keep the modifier caption of an `lm` key instead of the layer name; test with a named layer

## 2. Special keycode rows

Blocked by: 1

- [x] 2.1 Add rows for the 22 codes `0x7C02-0x7C7B` (icons with captions, space-cadet brackets) in `LegendTable`
- [x] 2.2 Golden test of all 22 (face, caption, not fallback, not destructive), including `0x7C00` and `0x7C03` unchanged

## 3. Dynamic families and gate

Blocked by: 1

- [x] 3.1 Add generated rows for `TD(n)`, `PDF(n)` and `LM(layer,mods)`; widen `Range.special` to `0x5000-0x7FFF` with the earlier resolvers first
- [x] 3.2 Tests: `TD0`, `99`, `100`; `PDF` pin with `df` and layer name via the resolver; `LM` captions `⇧`, `R⌃`, none; gate scenario (`0x5300`, `0x5800` hex; `0x5221`, `0x52A2`, `0x52A0` unchanged); table rows do not overlap the earlier resolvers

## 4. Coverage, fit and render

Blocked by: 2, 3

- [x] 4.1 Remove the specials group from `pendingCodes`; keep lighting (or empty the list if #46 is already merged) and run the coverage test
- [x] 4.2 Extend `LegendTableFitTests` to the new rows (at most 4 characters per line except the `LM` caption, width at most `0.82 * unit`, scales 0.6 and 1.0; `LM` captions of three or more glyphs are the accepted truncation, measured through the real render path)
- [x] 4.3 Dump the PNGs at 0.6 and 1.0 (all new legends with icons), inspect them for truncation and look-alike icons, and fix symbol or caption as needed
- [x] 4.4 Run `swift build` (zero warnings) and `swift test`; confirm the 137 fixture goldens are unchanged
