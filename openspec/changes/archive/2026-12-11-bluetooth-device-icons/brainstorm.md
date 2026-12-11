## Design Summary

The Cornix LP custom keycodes (`BT0`–`BT2`, `NEXT_BT`, `PREV_BT`, `CLR_BT`, `SWITCH`, `CLR_PEER`), `Power` and the mouse keys (`KC_BTN1-8`, `KC_MS_*`, `KC_WH_*`, `KC_MS_ACCEL0-2`) are cryptic text today. This change gives them recognisable faces:

- A hand-drawn Bluetooth glyph (SF Symbols has none), shown with a small fixed colour dot for the profile: BT0 green, BT1 red, BT2 blue (per the Cornix manual indicator lights).
- `NEXT_BT` / `PREV_BT` / `CLR_BT`: the glyph with caption `→` / `←` / `✕`.
- `SWITCH`: two short lines `USB/BLE`. `CLR_PEER`: text `Peer` with caption `✕`.
- `Power` (`0x00A5`): the `power` icon. Mouse keys: the mouse icon with the number or direction as caption (`1`–`8`, `↑↓←→` for cursor and wheel, `Acl0`–`Acl2`).
- Custom keycodes are matched by their `name` (not position); an unknown name keeps the `shortName` text.

Living spec touched: `keycode-legends`, requirement "QMK v6 keycode legends" (it says custom keycodes map to `customKeycodes[n].shortName`, and lists the icon keys). This change alters that requirement: named Cornix custom keycodes get icon faces and captions, other custom keycodes keep `shortName`; `KC_PWR` and the mouse keys gain icon faces; scenarios "Custom keycode" and "Multi-line short name" and the golden list change accordingly. `layout-view` is unaffected in behaviour (the dot is part of the key face).

## Alternatives Considered

### Alternative A: Separate badge field on the legend
- **Approach**: `Legend.badge` (green/red/blue) next to `face`; one plain `bluetooth` icon.
- **Pros**: glyph reused by NEXT/PREV/CLR without a dot; colour is data, testable without rendering.
- **Cons**: one more field on `Legend` and in `ResolvedKey`.
- **Why not chosen**: it is chosen (see Agreed Approach).

### Alternative B: Three icon cases per colour
- **Approach**: `bluetoothGreen`, `bluetoothRed`, `bluetoothBlue`.
- **Pros**: no model field.
- **Cons**: colour baked into icon identity; variants multiply for dot-less uses.
- **Why not chosen**: poorer separation of glyph and profile colour.

### Alternative C: Coloured `●` in the caption
- **Approach**: no model change; caption text carries the dot.
- **Pros**: smallest diff.
- **Cons**: size and colour not controlled; conflicts with the legibility floor (#35).
- **Why not chosen**: cannot guarantee readability at scale 0.6.

## Agreed Approach

Alternative A. The legend carries an optional profile dot as data; the view draws the glyph and a fixed small circle on the face, independent of the layer tint of the cap.

## Key Decisions

- The user approved the profile-dot-as-data approach and the two supporting points below (in chat).
- Name lookup: the custom-key legend is chosen by the keycode's `name`; unknown names fall back to `shortName` text as today.
- New icons: Bluetooth (drawn shape), power (SF Symbol `power`), mouse (SF Symbol `computermouse`, shared by buttons, cursor, wheel and acceleration, told apart by caption).
- Out of scope: destructive outline (#33), other firmware's custom keycodes, other keycode coverage (#31), macro/tap-dance names.
- Acceptance: BT0–2 on fixture layer 3 show the right dot at scales 0.6 and 1.0 (screenshot); `Power` and the 9 `Btn3` keys show icon and caption without wrapping to the floor; no timers or animation; idle under 30 MiB; golden test and new name-lookup and colour-mapping tests.

## Open Questions

None.
