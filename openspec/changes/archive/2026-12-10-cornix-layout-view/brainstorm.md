## Design Summary

The user wants the ghost to show the real Cornix LP layout with QMK v6 legends from a cached Vial layout, with no keyboard attached, and to step through layers 0–9 and back to 0 by hotkey or menu. Source: GitHub issue ttdua/cornix-ghost#2 and `docs/design.md` (Units, Rendering, Performance budget). Fixtures `spike/fixtures/cornix-vial-definition.json` and `cornix-keymap.bin` are the test data.

Existing requirements involved (`openspec/specs/overlay-app-shell`):
- **Empty ghost with layer badge** forbids drawing keys and legends. This change **alters** it: the ghost now draws keys and legends from the cache. Combos, trackball widgets and LED colors stay out.
- **Idle performance budget** stays in force. Its scenario "No timers or animation when idle" must still hold with keys drawn.
- **Keyboard-dependent features deferred** stays in force. No device connection, live keys or device status.
- **Overlay controls** gains layer-stepping actions bindable to global hotkeys.

Shape of the change:
- A cached layout (UID, name, firmware label, matrix size, per-layer keymap, custom keycodes, physical layout) can be stored and loaded on launch.
- The ghost draws the physical layout, rotated thumb keys included, with legends for the shown layer.
- Transparent keys show the lower layer's legend, dimmed.
- Each layer has its own color. Layer-switch keys take the color of their target layer.
- Layers are named "Layer n" by default, with optional user names in Settings.
- Next, previous and base-layer actions exist as hotkeys and menu items.
- A debug-only import flag seeds the cache from the fixtures, so the change is testable without the keyboard.

## Alternatives Considered

### Alternative A: Per-key SwiftUI views over a cached layout (chosen)
- **Approach**: Native SwiftUI key views driven by the layout model.
- **Pros**: Matches the existing SwiftUI ghost; per-key redraw fits the budget; no new dependency.
- **Cons**: One view per key (~56), fine at this size.
- **Why not chosen**: n/a, chosen.

### Alternative B: One Canvas drawing the whole board
- **Approach**: A single custom-drawn view redrawn per layer step.
- **Pros**: Fewer views.
- **Cons**: Whole-board invalidation, which conflicts with the "redraw only affected keys" budget the later live-keys change needs.
- **Why not chosen**: Would be reworked when live keys arrive.

### Alternative C: Store a pre-rendered legend table in the cache
- **Approach**: Cache legends instead of keycodes.
- **Pros**: Cheaper draw.
- **Cons**: Cache goes stale when legend rules change; custom keycode names would be baked in.
- **Why not chosen**: Cache must stay raw keymap data; legends are derived.

## Agreed Approach

Alternative A, following the Units in `docs/design.md` and the issue scope exactly. Approved by the user in conversation ("Đồng ý theo đề xuất"), including the five calls below.

## Key Decisions

1. Fixed 10-color palette per layer; layer-switch keys (`MO/TG/TO/TT/OSL/DF/LT`) take the target layer's color; transparent keys show the lower layer's legend dimmed.
2. Optional layer names live in Settings; default "Layer n".
3. Cache file I/O is off the main thread; one file read at launch; no timers.
4. Next from the last layer wraps to layer 0; previous from layer 0 wraps to the last layer.
5. The `"0,0\n\n\n\n1"` label at (0,0) is a layout-option label; the key belongs to option 0 and stays. Tests pin the key count: the 8×7 matrix has 56 positions, but the definition places 50 non-encoder keys.

## Open Questions

None blocking. If the fixture shows a different meaning for that label, resolve it in the plan and keep the key-count test.
