## 1. Composed legend

Blocked by: none

- [ ] 1.1 Update the unit tests in `KeycodeLegendsTests.swift` (modified keys, shift with another modifier, `R` marker, wrapped power and mouse keys, unknown base key) and the 14 golden entries in `KeycodeGoldenTests.swift` to the face-plus-caption form; run them and see them fail
- [ ] 1.2 Change `KeycodeLegends.modified(_:)` to return the key's face with the modifier symbols as caption, keeping the lone-Shift symbol and the hex fallback
- [ ] 1.3 Run `swift test` and `swift build`; confirm zero warnings and green tests

## 2. Fit check

Blocked by: 1

- [ ] 2.1 Add a unit test that measures face and caption of every modified fixture key at scales 0.6 and 1.0 against the cap width at the view's font sizes
- [ ] 2.2 Render layers 2 and 4 of the fixture at scales 0.6 and 1.0 and inspect the 14 distinct modifier-wrapped keys by screenshot; adjust only if a key reaches the minimum scale factor
- [ ] 2.3 Run `swift test` and `swift build`; confirm zero warnings
