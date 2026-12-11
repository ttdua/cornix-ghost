## Why

Four keys have irreversible or disruptive effects (reboot to bootloader, clear EEPROM, clear the current Bluetooth bond, forget the split peer), yet the ghost draws them like any other key, and the two QMK ones show only a dimmed hex fallback. A user looking at the overlay gets no warning before pressing one. A static red outline closes that gap without any animation or timer.

## What Changes

- `Legend` and `ResolvedKey` gain an `isDestructive` flag. It is set for QMK `0x7C00` (Boot) and `0x7C03` (Clear EEPROM) by code, and for the Cornix custom keycodes `CLR_BT` and `CLR_PEER` by name.
- `0x7C00` and `0x7C03` get text faces `Boot` and `EEPR` instead of the hex fallback.
- `KeyView` draws a destructive key with a static saturated red border, thicker than the normal 1 pt border, that stays at full strength when the key is dimmed.

**Key border**
- From: every cap has a thin border, white or layer/profile tinted.
- To: a destructive key has a thicker red border; fill, tint and caption are unchanged.
- Reason: warn before an irreversible press.
- Impact: non-breaking; visual only.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `keycode-legends`: `0x7C00` and `0x7C03` become recognised keycodes with text faces; `Legend` carries a destructive flag set for those two codes and for `CLR_BT` and `CLR_PEER`.
- `layout-view`: a destructive key is drawn with a red border in place of the normal border; the outline is not affected by dimming.

## Impact

- Code: `KeycodeLegends.swift`, `LayerResolver.swift`, `KeyView.swift`.
- Tests: `KeycodeLegendsTests`, `KeycodeGoldenTests`, `LayerResolverTests`, `KeyTintTests` or a new render test.
- No new dependencies, no protocol or keymap writes, no timers or animation.
