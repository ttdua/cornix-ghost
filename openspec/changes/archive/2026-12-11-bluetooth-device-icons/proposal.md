## Why

Custom keycodes of the Cornix firmware (`BT0`–`BT2`, `NEXT_BT`, `CLR_BT`, `SWITCH`, `CLR_PEER`), `Power` and the nine `Btn3` keys on layers 1–9 show as cryptic text today. The Cornix signals the Bluetooth profile by colour (green, red, blue for channels 0, 1, 2), so a Bluetooth glyph with a colour dot, a power icon and a mouse icon make these keys readable at a glance.

## What Changes

**Custom keycode faces**
- From: every custom keycode shows `customKeycodes[n].shortName` as text.
- To: a keycode named `BT0`/`BT1`/`BT2` shows a drawn Bluetooth glyph on a green/red/blue key colour for the profile; `NEXT_BT`, `PREV_BT`, `CLR_BT` show the glyph with caption `→`, `←`, `✕`; `SWITCH` shows `USB`/`BLE` on two lines; `CLR_PEER` shows `Peer` with caption `✕`. Matching is by `name`, not index; an unknown name keeps its `shortName`.
- Reason: icons are faster to read than `Next\nBT`; name lookup keeps other firmware with the same names working.
- Impact: non-breaking; legend data gains an optional profile colour, used as the cap tint.

**Power and mouse keys**
- From: `KC_PWR` shows `Power`; `KC_BTN1-8`, `KC_MS_*`, `KC_WH_*`, `KC_MS_ACCEL0-2` show `Btn3`, `Ms↑`, `Wh↑`, `Acl0`.
- To: `KC_PWR` shows a power icon; mouse keys show a mouse icon with caption `1`–`8`, `↑↓←→` (cursor and wheel), `Acl0`–`Acl2`.
- Reason: design rule 1 of #22 (icon only when obvious: power, mouse).
- Impact: non-breaking.

## Capabilities

### New Capabilities

### Modified Capabilities
- `keycode-legends`: the "QMK v6 keycode legends" requirement (custom keycodes map to `shortName`; the icon-key list) and the "Fixture legends" requirement (BT0 text expectation) change. The scenarios "Custom keycode" (now glyph and dot) and "Multi-line short name" (now: a name outside the Cornix table keeps its `shortName`) keep their names with new expectations, on purpose; "Custom key on layer 3" is replaced by a glyph and dot expectation.

## Impact

- `Sources/CornixGhost`: `KeycodeLegends.swift` (`KeyIcon`, `Legend`, `ProfileDot`, custom-key lookup), `KeycodeTables.swift`, `KeyIconSymbol.swift`, `LayerResolver.swift` (`ResolvedKey`), `KeyView.swift`, `Icon.swift` (Bluetooth shape), `UnlockPrompt.swift` (icon labels).
- Tests: `KeycodeGoldenTests`, `KeycodeLegendsTests`, new custom-keycode and colour-mapping tests.
- No new dependency, no timers, no keymap writes. Out of scope: destructive outline (#33), other keycode coverage (#31), other firmware's keycodes.
