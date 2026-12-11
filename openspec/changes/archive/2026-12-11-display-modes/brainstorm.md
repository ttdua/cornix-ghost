## Design Summary

GitHub issue ttdua/cornix-ghost#16. Cornix Ghost gets the five display modes of Voyager Ghost, and the default becomes **Light Show + Off-Base Layers**: the base layer is invisible, typing lights keys up, and holding a layer key fades that layer in as a faint ghost tinted with the layer-key colour.

Modes (menu **Display**, the "Next display mode" hotkey cycles them):

| Mode | What shows |
|---|---|
| Full Layout | Whole layout always. |
| Only Off the Base Layer | Nothing on the base layer; the layout appears while another layer is shown. |
| Light Show | Only pressed keys (flash, fade, ripple); colours rainbow or layer/LED colours. |
| Light Show + Off-Base Layers (default) | Light Show, plus the shown non-base layer as a faint ghost, tinted by the layer-key colour. `KC_TRNS` keys stay uncoloured. |
| HUD (Layer Name Only) | The pill with the layer name; own position and size; holding the hotkey peeks at the full layout. |

One extra setting: `Show base layer ghost` (default off; Light Show modes only, shows the base layer at the normal overlay opacity). There is no dimming: only the hover fade and the Opacity setting change how opaque the overlay is (user decision, iteration 2). A key lit by a press or a ripple on a hidden base draws its full cap and legend, as a layer held with `MO` does.

Two visual requirements added by the user:

1. **No panel chrome.** The keyboard view has no background and no border: only the key caps, laid out as the keyboard is. (The HUD pill is the HUD's content, not panel chrome, and stays.)
2. **Hover fade.** While the pointer is over the overlay (and edit mode is off) everything Cornix Ghost draws, the HUD pill included, drops to opacity **0.1** (absolute, so what lies behind stays readable and clicks are not obstructed visually), and returns to the configured opacity when the pointer leaves.

"Idle" means: no key held (a fading tail does not count) and the peek hotkey not held. "Base layer" means the shown layer is 0 (tracked layer in live mode; the stepped layer in cached mode). In cached mode no key can light, so the Light Show modes show only the off-base ghost, which appears when layers are stepped by hotkey.

Existing specified requirements touched:

- `overlay-app-shell` "Overlay controls": says "HUD mode (layer name only)" as a toggle; this change replaces it with the five-mode picker (alters it).
- `overlay-app-shell` "Empty ghost with layer badge": says "see-through ... panel"; this change removes the panel background and border and adds the hover fade (alters it).
- `overlay-app-shell` "Idle performance budget": the no-timer/no-animation rule stays; the hover detection adds an event-driven wake-up on pointer movement, which is allowed explicitly (alters it).
- `live-keys` "Held-key highlight" and "Press ripple": reused as they are; Light Show shows the same effects on an otherwise empty board. Unchanged.
- `layer-tracking` "Tracked layer shown in live mode": reused to decide base versus off-base. Unchanged.

## Alternatives Considered

### Alternative A: Rename `panel` to Full Layout, migrate stored value, new default only for fresh installs
- **Approach**: `panel` becomes `fullLayout`; a stored `panel` migrates to `fullLayout`, `hud` stays; only a fresh install or an unknown value gets Light Show + Off-Base Layers.
- **Pros**: no silent change of an existing user's choice; one enum, no legacy case.
- **Cons**: existing users do not see the new default until they pick it.
- **Why not chosen**: chosen (see Agreed Approach).

### Alternative B: Migrate everyone to the new default
- **Approach**: any stored mode becomes the new default.
- **Pros**: everyone gets the headline feature at once.
- **Cons**: overrides an explicit choice.
- **Why not chosen**: silent change of a user's setting.

### Alternative C: Keep `panel` as an extra legacy mode
- **Approach**: six cases, `panel` kept beside Full Layout.
- **Pros**: no migration.
- **Cons**: two modes that mean the same; clutter in the menu and in the hotkey cycle.
- **Why not chosen**: duplicates Full Layout.

Hover detection alternatives and the base-ghost setting shape are decided in `design.md`; the user fixed the behaviour (opacity 0.1 while hovered, no timers while the pointer is still).

## Agreed Approach

Alternative A. Visibility and opacity of the layout per mode come from one pure function of (mode, shown layer, any key lit, peek held, base-ghost and dim settings), so every mode is tested as a table. The overlay stays idle when nothing changes: fades run only while a layer ghost transitions or a key glows, and stop by themselves. When the function says there is nothing to show and nothing is animating, the overlay draws no pixels: the panel stays as an empty transparent window rather than being ordered out, so no timer is needed. Switching mode applies at once, with no restart.

## Key Decisions

- Default mode for fresh installs: Light Show + Off-Base Layers; stored `panel` migrates to Full Layout; stored `hud` is kept.
- `Show base layer ghost` is a Bool effective only in the two Light Show modes; `Dim on base layer` was dropped.
- Idle and base-layer definitions as above; cached mode shows no lights, only the off-base ghost.
- The keyboard view has no background or border; the HUD pill is kept.
- Hover over the overlay area sets the whole overlay (keys, layer ghost, HUD pill, badges) to opacity 0.1 absolute, with a short transition; it applies in every mode, including peek, and never in edit mode.
- Pointer hover detection must add no timer and no polling; its cost is measured and reported, as the live polling thread's is.
- HUD placement and size persist separately from the keyboard's, as they do today.

## Open Questions

None. The user confirmed that hover fades everything Cornix Ghost draws (the HUD pill included) and that edit mode is exempt.
