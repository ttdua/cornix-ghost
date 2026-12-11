## Design Summary

**Intent.** The ghost should look like Voyager Ghost: real dark key caps, a bright bloom and soft shadow while a key is held, a fade after release, a soft ripple to neighbours, layer-colour tinting, and transparent (`KC_TRNS`) keys showing the base look. Today a key is a flat tinted rectangle and a press is a static white fill (`live-keys`: "Held-key highlight").

**Reference (light-show-layers.png, layer-hold.png).**
- Caps are dark, rounded and thinly bordered; the legend is crisp.
- A pressed key turns bright with a bloom and a drop shadow. Brightness follows hold time.
- A held `MO` key glows in its target layer colour (red in the screenshot).
- On a layer view, keys with their own assignment get the layer tint; `KC_TRNS` keys stay dark and dimmed.
- The centre pill shows the layer name, a status dot and a "LAYER n" badge.

**Goals.**
1. Cap style replaces the flat tint rectangle; legends and icons from `keycode-legends` stay unchanged.
2. Press effect: bloom plus shadow on key-down; intensity grows with hold time (key-down to key-up) up to a cap; fade-out after release.
3. Ripple from the pressed key to neighbours, behind a "Ripples" setting (default on).
4. Layer view: assigned keys tinted with the layer colour; `KC_TRNS` keys shown dimmed with the base look and no tint.
5. Layer pill: layer name plus "LAYER n" badge in the board centre.
6. Colour mode setting: rainbow, or layer colours.
7. Pure logic (intensity curve, fade schedule, ripple timing, transparent-key resolution) is unit-tested.

**Non-goals.** Display modes (change 10), legends (change 7), settings UI polish (change 12), the trackball/trackpad of Voyager Ghost, per-key LED colours read from the keyboard (not available over Vial).

**Anti-goals.** Any idle cost: no timer, polling or redraw while no key is lit or fading; a press must not redraw unaffected keys; idle stays under 30 MiB and about 0 % CPU.

**Existing requirements touched.**
- `live-keys` "Held-key highlight": "drawn highlighted … MUST NOT start an animation". This change **alters** it: a press now starts a bounded animation that ends by itself. The "only that position's observer is notified" part is kept.
- `layout-view` "Transparent key fall-through" and "Layer colors and names": kept, extended (no tint on a transparent key; tint of assigned keys).
- `layout-view` "Layout drawing": kept (one view per key).

## Alternatives Considered

### Alternative A: One `Canvas` over the whole board (Voyager Ghost's way)
- **Approach**: a single `Canvas` inside a `TimelineView` redraws all lit keys each frame; caps are static views below it.
- **Pros**: closest to the reference; cheap for many simultaneous lights; one blur layer for all glows.
- **Cons**: every frame redraws the whole board layer while anything is lit, which conflicts with "a press redraws only the affected keys"; legends would have to be drawn in the canvas or duplicated.
- **Why not chosen**: breaks the existing per-key seam and the performance rule.

### Alternative B: Per-key animated overlay behind the existing `PressHighlight` seam
- **Approach**: each key owns an overlay view observing its `KeyPressState`; it animates only while that key is lit or fading, then stops. Ripple is delivered as per-key delayed pulses to neighbours (a start time and a strength per key), so a ripple also touches only the keys it reaches.
- **Pros**: keeps the seam and the equatable keys; zero cost when idle; frame work is proportional to lit keys; time-based maths is pure and testable.
- **Cons**: many simultaneous overlays during fast typing; ripple spreads work over neighbours.
- **Why not chosen**: n/a — this is the chosen one.

### Alternative C: SwiftUI `.animation` on state changes
- **Approach**: toggle `pressed` and let implicit animations fade.
- **Pros**: least code.
- **Cons**: cannot express hold-time intensity, ripple timing or a testable schedule; release fade restarts are fragile.
- **Why not chosen**: the acceptance criteria need a pure, testable schedule.

## Agreed Approach

Alternative B. Pure value types compute everything from timestamps (hold-time intensity, fade progress, ripple delay and strength per neighbour, transparent-key resolution). A per-key overlay draws the result and runs a frame clock only while its key is lit or fading. The recommendation rests on the performance rule and on the acceptance criterion that the pure parts are unit-tested.

## Key Decisions

- Intensity from hold time: starts at a visible base on key-down and rises to full over about 0.6 s of holding (my proposal, tunable constants); release fades from the reached intensity over about 0.9 s (Voyager Ghost's fade).
- Ripple is off the critical path: it only brightens neighbours at a low strength and is skipped when the "Ripples" setting is off.
- Colour mode: two choices, **Rainbow** (hue from key position) and **Layer colours** (the existing ten-colour palette; a held `MO` key uses its target layer colour). Default: Layer colours. Exposed as a menu item under Appearance, next to Ripples; no settings window work (out of scope, change 12).
- Transparent keys show the base layer's look: dark cap, resolved legend, dimmed, no tint (the existing resolver already supplies the legend and `dimmed`).
- Layer pill adds a "LAYER n" badge under the name; shown only when the keys branch is drawn.
- Not recorded in the keyboard: nothing is ever written to the keymap.

## Open Questions

- Hold-time ramp and fade durations are starting values; tune by hand on the Cornix against both reference images.
- Whether "Rainbow" should slowly drift in hue like Voyager Ghost. Proposal: no, a static hue by key position, because drift would need a running timer while idle.

## Change After Approval

- Goal 5 (layer pill with "LAYER n" badge) was dropped during apply by the user's decision, after the built pill was seen cut off in the narrow centre gap. The layer name in the centre gap over the keys was removed as well (the user tells layers apart by legends and tints); edit hints, paused badge, placeholder and HUD are unchanged. Not tracked as follow-up.
