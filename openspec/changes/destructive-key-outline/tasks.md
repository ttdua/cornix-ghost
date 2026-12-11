## 1. Legend flag and QMK faces

Blocked by: none

- [x] 1.1 Add `isDestructive` (default false) to `Legend` in `Sources/CornixGhost/KeycodeLegends.swift`
- [x] 1.2 Map `0x7C00` to `Boot` and `0x7C03` to `EEPR`, flagged destructive and not fallback
- [x] 1.3 Flag `CLR_BT` and `CLR_PEER` in `cornixLegends`
- [x] 1.4 Add tests in `KeycodeLegendsTests.swift`, update its `0x7E05` and `0x7E07` assertions to `isDestructive: true`, and add an `isDestructive` field and helper parameter to `KeycodeGoldenTests.swift` for `0x7E05` and `0x7E07`

## 2. Resolver propagation

Blocked by: 1

- [x] 2.1 Add `isDestructive` (default false) to `ResolvedKey` and copy it from the legend in `LayerResolver.resolve`
- [x] 2.2 Add tests in `LayerResolverTests.swift`: flag reaches the key, survives `KC_TRNS` fall-through, takes part in equality

## 3. Red outline in KeyView

Blocked by: 2

- [ ] 3.1 Add `borderColor(for:)` and `borderWidth(for:)` helpers and the outline red constant to `Sources/CornixGhost/KeyView.swift`; use them in `body`
- [ ] 3.2 Add tests: red and width for a destructive key, ordinary key unchanged, dimmed key keeps full-opacity red, red differs from every palette and profile colour
- [ ] 3.3 Check the real keymap layers at scales 0.6 and 1.0 and run `swift build` and `swift test`
