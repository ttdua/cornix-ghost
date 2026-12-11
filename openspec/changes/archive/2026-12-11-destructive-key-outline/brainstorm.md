## Design Summary

A few keys have irreversible or disruptive effects and nothing on the ghost warns before the user presses them: `QK_BOOT` (`0x7C00`, reboot to bootloader), `QK_CLEAR_EEPROM` (`0x7C03`), and the Cornix custom keys `CLR_BT` (clears the bond of the current Bluetooth channel) and `CLR_PEER` (forgets the bonded split peer). The ghost marks these four keys with a **static red outline** on the key cap. No animation, no timer, no extra layer.

Behaviour the user sees:

- The four keys carry a saturated red border, thicker than the normal 1 pt border, on every layer.
- The outline stays at full strength when the key is dimmed (a `KC_TRNS` fall-through from a lower layer); only the face dims, as today.
- `0x7C00` and `0x7C03` get readable text faces (`Boot`, `EEPR`) instead of the dimmed hex fallback they show today, so the outline sits on a legend the user can read.
- A destructive key keeps its other look: layer tint fill, profile colour and caption are unchanged. Only the border changes.

Existing requirements involved (living specs):

- `keycode-legends` "QMK v6 keycode legends": defines the Cornix table (`CLR_BT` = glyph + `✕`, `CLR_PEER` = `Peer` + `✕`) and says an unrecognised keycode maps to its hex form flagged as fallback. This change **adds** two QMK codes to the recognised set (`0x7C00`, `0x7C03`) and adds a destructive flag to `Legend`; it does not alter the `CLR_BT` / `CLR_PEER` faces.
- `layout-view` "Layout drawing": "a dark rounded cap with a subtle border". This change **adds** an exception for destructive keys (red border); the base look of other keys is unchanged.
- `layout-view` "Layer colors and names": layer and profile tints stay as specified; the red outline is a border-only signal and does not take part in tint precedence.

## Alternatives Considered

### Alternative A: Border replacement in `KeyView` driven by a model flag
- **Approach**: `Legend.isDestructive` and `ResolvedKey.isDestructive`; `KeyView` swaps the existing border stroke colour and width when the flag is set.
- **Pros**: smallest diff; no new layer or view; flag is part of the `Equatable` `ResolvedKey`, so `KeyView.equatable()` redraws correctly on a layer step; testable as data.
- **Cons**: one more field to carry through the resolver.
- **Why not chosen**: this is the chosen approach.

### Alternative B: Second overlay stroke above the cap
- **Approach**: keep the normal border and draw a separate red stroke view on top.
- **Pros**: leaves the existing border code untouched.
- **Cons**: an extra view per destructive key, contrary to the "no extra layer" rule; two borders to keep consistent.
- **Why not chosen**: adds a layer for no benefit over replacing the stroke.

### Alternative C: Pulsing or glowing red outline
- **Approach**: animate the outline to draw attention.
- **Pros**: more noticeable.
- **Cons**: forbidden by the performance rules (no animation or timers while nothing changes); constant redraw cost.
- **Why not chosen**: violates the project constraints.

## Agreed Approach

Alternative A. Add `isDestructive` to `Legend` and `ResolvedKey`, set it by code for the two QMK keycodes and by custom keycode `name` for `CLR_BT` and `CLR_PEER`, and have `KeyView` replace the border stroke with a static red at a larger line width. Scope includes giving `0x7C00` and `0x7C03` text faces (`Boot`, `EEPR`) so the outline is not drawn on a hex fallback. The user approved this scope in the conversation.

## Key Decisions

- The flag is data on the legend, not a view-side lookup, so it is unit-testable without drawing and flows through `ResolvedKey` equality.
- QMK keys are flagged by code, Cornix keys by `name` (never by index), consistent with the existing lookup-by-name rule.
- The outline red must not be a colour in `LayerPalette` or a profile colour; the palette's layer-5 red and the BT1 profile red are close, so the outline is also thicker (2 pt vs 1 pt) to stay distinguishable.
- The outline does not fade with a dimmed key; only the face opacity changes.
- The faces for `0x7C00` / `0x7C03` are included here because an outline on a hex fallback would be meaningless; they are text faces of at most four characters, per the #22 legend rules.

## Open Questions

- Exact red value and width are chosen in `design.md` and checked on the real keymap at scales 0.6 and 1.0.
