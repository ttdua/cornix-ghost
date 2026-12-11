## Context

`KeycodeLegends.legend(for:custom:)` returns a `Legend`; `LayerResolver.resolve` copies its fields into `ResolvedKey`, which is `Equatable` and drives `KeyView.equatable()`. `KeyView` draws the border with `strokeBorder` using the cap tint or a white opacity at 1 pt. `0x7C00` and `0x7C03` fall into the `default` hex fallback. `CLR_BT` and `CLR_PEER` are entries in `cornixLegends`.

## Goals / Non-Goals

**Goals:**
- A data flag that is unit-testable without drawing and takes part in `ResolvedKey` equality.
- A static red border, visible on dimmed keys, distinguishable from layer and profile colours.

**Non-Goals:**
- Animation, glow, extra layers or confirmation behaviour.
- Other QMK system keycodes (for example `QK_REBOOT`) and any other legend work from audit #22.
- Any write to the keyboard.

## Decisions

- **Flag on `Legend` and `ResolvedKey`, default `false`.** Stored last with a default so existing memberwise initialisers and `Legend` literals keep compiling. Alternative: a view-side lookup by face text; rejected, it hides the rule from tests and breaks for custom names.
- **Set by code for QMK, by name for Cornix.** `legend(for:)` gets two cases, `0x7C00` and `0x7C03`, returning `Legend(face: .text("Boot"), isDestructive: true)` and `Legend(face: .text("EEPR"), isDestructive: true)`. `cornixLegends["CLR_BT"]` and `["CLR_PEER"]` get the flag. Lookup stays by `name`, never by index.
- **Border replacement, not an extra stroke.** `KeyView` computes the border colour and width in static helpers (`borderColor(for:)`, `borderWidth(for:)`) next to `capTint`, so they can be tested. A destructive key uses `KeyView.destructiveRed` = `Color(red: 1.0, green: 0.12, blue: 0.10)` at `2 pt`; others keep today's values. The red is in no palette: layer 5 is `(0.92, 0.30, 0.35)` and BT1 is `(0.95, 0.30, 0.30)`, both less saturated, and the extra width separates them further.
- **Dimming does not touch the border.** The face group keeps its `opacity(0.4)`; the border is drawn at full opacity whatever `dimmed` is.
- **Tint fill stays.** The red outline is a border-only signal and takes no part in tint precedence.

## Risks / Trade-offs

- [Red outline read as layer 5 or BT1 tint] → saturated red outside the palette plus a 2 pt width; checked visually on the real keymap at scales 0.6 and 1.0.
- [2 pt border clips at the cap edge at scale 0.6] → `strokeBorder` draws inside the shape; check at scale 0.6 and reduce to 1.5 pt if it crowds the face.
- [Adding two recognised codes changes hex fallback for them] → intended; no fixture key uses them, so the golden test is unaffected.
- [`0x7C03` is `QK_CLEAR_EEPROM` in the firmware's QMK version?] → the code is checked against the QMK v6 keycode header before merge; the flag matches by code only, so a wrong code would flag a debug key.
- [Warning rests on colour and width only; `Boot` and `EEPR` have no `✕`] → accepted; animation and extra layers are forbidden by the project rules.
