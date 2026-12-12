## 1. Fit margin and text keys

Blocked by: none

- [ ] 1.1 Widen `LegendFit.widthMargin` from 0.96 to 0.98 and update the fit tests
- [ ] 1.2 Make `PgUp` and `PgDn` the two-line text `Pg\nUp` and `Pg\nDn`, and check the two-line height at 6 pt
- [ ] 1.3 Add the house icon for `Home` (`KeyIcon.home`, `KeyIconSymbol`)

## 2. Icons and code-drawn arrows

Blocked by: none

- [ ] 2.1 Add the `KeyIcon` cases for the system chords, line arrows and macro with their SF Symbol names
- [ ] 2.2 Add the Bar, narrow-Block and wide-Block arrow `KeyIcon` cases and draw them in code (`Icon.swift` shape, `KeyView` branch like `.bluetooth`)

## 3. Chord and macro resolution

Blocked by: 1, 2

- [ ] 3.1 Add the exact-code table for the six system chords and `KC_F11` in `KeycodeLegends`
- [ ] 3.2 Add the arrow-chord rule (modifier set with the right-hand bit ignored) before the generic modified path
- [ ] 3.3 Map `QK_MACRO_n` to the macro icon with caption `n`

## 4. Golden lists, fit checks and render

Blocked by: 3

- [ ] 4.1 Update the golden list and legend tests for the changed keycodes
- [ ] 4.2 Update the fit, composed-fit and render truncation tests for the new legends and the 0.98 margin
- [ ] 4.3 Render the fixture layers and check the Bar and Block arrows and captions by eye, then run `swift build` and `swift test`
