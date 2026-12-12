## 1. Legend table and special-code delegation

Blocked by: none

- [x] 1.1 Add `LegendTable` (rows of range and legend builder, lookup by code) with `Boot` and `EEPR` rows
- [x] 1.2 Route the `default` branch of `KeycodeLegends.legend(for:custom:)` through the table, then hex; remove the two ad-hoc cases
- [x] 1.3 Table tests: row lookup, no row gives hex, `Boot`/`EEPR` unchanged, macro and custom ranges not shadowed

## 2. Magic keycode rows

Blocked by: 1

- [ ] 2.1 Add the 35 magic rows `0x7000-0x7022` with family helpers, as listed in the spec
- [ ] 2.2 Golden list of all 35 (face, caption) and tests for non-fallback and non-destructive

## 3. Entropy coverage and fit

Blocked by: 2

- [ ] 3.1 Check in the 310-code fixture (code and QMK name) and the coverage test with the declared pending list, including the "pending code already resolved" failure
- [ ] 3.2 Extend the legend fit test to table legends at scales 0.6 and 1.0 (at most 4 characters per line, width at most `0.82 * unit`)
- [ ] 3.3 Run `swift build` (zero warnings) and `swift test`; confirm the fixture goldens are unchanged and render the fixture layers at 0.6 and 1.0 for a visual check
