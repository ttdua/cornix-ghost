## Why

The ghost draws keys as flat tinted rectangles and a press is a static white fill, far from Voyager Ghost's real key caps, bloom and fade. Change 9 closes that gap now that icon-capable legends exist (change 7), so the live view reads like a keyboard and shows how long a key is held, without adding idle cost.

## What Changes

- Key caps become dark rounded caps with a subtle border; layer-key and layer-assigned keys carry a layer-colour tint.
- A press flashes a bloom and soft shadow whose intensity grows with hold time, then fades after release; a held layer key glows in its target layer colour.
- An optional ripple spreads from the pressed key to nearby keys (setting "Ripples", default on).
- Transparent (`KC_TRNS`) keys show the base layer's look, dimmed, with no tint.
- Layer pill and the centre layer name over the keys: dropped by the user's decision; the layer is told apart by legends and tints.
- A colour-mode setting chooses rainbow or layer colours.

**Held-key highlight**
- From: a static brighter fill and border while pressed; the highlight MUST NOT start an animation.
- To: a bounded animation (bloom, shadow, fade, ripple) that runs only while a key is lit or fading and stops by itself.
- Reason: hold-time intensity and fade need time-based drawing.
- Impact: non-breaking; the per-position notification seam is unchanged.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `live-keys`: "Held-key highlight" is replaced by a press effect with hold-time intensity, fade and ripple, and an idle-cost rule.
- `layout-view`: key cap style, transparent keys without tint, layer-assigned key tint, and the Ripples and colour-mode settings.

## Impact

- Code: `KeyView.swift`, `KeyPressState.swift`, `GhostView.swift`, `GhostModel.swift`, `LayerResolver.swift`, `Settings.swift`, `AppDelegate.swift` (Appearance menu), new `KeyGlow.swift` (pure effect maths).
- No new dependencies, no keymap writes, no protocol change. Performance budget stays: idle under 30 MiB and about 0 % CPU.
- Out of scope: display modes (change 10), legends (change 7), settings UI polish (change 12).
