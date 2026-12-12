## Why

The 40 QMK lighting keycodes Entropy can assign (`0x7800-0x7806` backlight, `0x7820-0x7833` underglow and presets, `0x7840-0x784C` RGB Matrix) still show a hex fallback such as `0x7800` on the ghost. PR 1 of issue #31 added the legend table, so each code is now one row; this is PR 2 of 3 (issue #46). PR 1 also showed that a width check at nominal size misses truncation at scale 0.6, so this change checks the real fit.

## What Changes

- Add rows for the 40 lighting codes to `LegendTable`: face `BL`, `RGB` or `RM` (the light), caption the action (`On`, `Off`, `Tog`, `-`, `+`, `Step`, `Brth`, `Next`, `Prev`, `H±`, `S±`, `V±`, `Sp±`) or the preset name (`Pln`, `Brth`, `Rain`, `Swrl`, `Snak`, `Knit`, `Xms`, `Grad`, `Test`). Not destructive.
- Remove the 40 lighting codes from the pending list of the Entropy coverage test.
- Add a fit test that runs each lighting legend through `LegendFit` at the cap width at scales 0.6 and 1.0 and fails on truncation or a short-form substitution, plus a manual PNG dump of the lighting row.
- The 137 fixture goldens, the 35 magic legends and the hex fallback of every other code do not change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `keycode-legends`: adds the requirement "Lighting keycode legends". The existing requirements are not edited: the unknown-keycode rule of "QMK v6 keycode legends" still holds for codes outside the table, and the pending list of "Table-driven special keycode legends" shrinks as that requirement already provides.

## Impact

- Code: `Sources/CornixGhost/LegendTable.swift` (lighting rows).
- Tests: new `LightingLegendTests`; `EntropyKeycodeCoverageTests` pending list; `LegendTableFitTests` (real-fit test and lighting PNG dump).
- No dependency, protocol or performance impact (static table lookup). Depends on #45; rebase on `main` after it merges.
