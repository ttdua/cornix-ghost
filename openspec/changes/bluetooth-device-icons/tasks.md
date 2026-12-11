## 1. Legend model and tables

Blocked by: none

- [ ] 1.1 Add `ProfileDot`, `KeyIcon.bluetooth/power/mouse` (with labels) and `Legend.badge`; carry `badge` through `ResolvedKey` in `LayerResolver`
- [ ] 1.2 Add the Cornix name→legend table and look up `custom[index].name` in `customKey`; unknown names keep `shortName`
- [ ] 1.3 Map `KC_PWR` to the power icon and mouse keys (`0xCD–0xDF`) to the mouse icon with captions
- [ ] 1.4 Unit tests: name lookup, colour mapping, power and mouse captions, unknown name, out-of-range index
- [ ] 1.5 Update the golden list and fixture tests (BT0–2, CLR_BT, SWITCH, CLR_PEER, Power, Btn3)

## 2. Drawing

Blocked by: 1

- [ ] 2.1 Draw `BluetoothGlyph` as a `Shape` in `Icon.swift`
- [ ] 2.2 Render the glyph, the fixed profile dot and the power/mouse symbols in `KeyView.face` (`KeyIconSymbol` returns nil for the drawn glyph)
- [ ] 2.3 Screenshot BT0–2 on fixture layer 3 and a mouse key at scales 0.6 and 1.0; check footprint under 30 MiB with no timers or animation

## 3. Specs

Blocked by: 1

- [ ] 3.1 Confirm the delta spec matches the final behaviour (no change expected to the living specs until archive)
