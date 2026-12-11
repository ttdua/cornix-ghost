## Context

`GhostView` draws caps on a `GlassPanel` and `KeyGlowView` draws press effects above the caps; `Settings.displayMode` is `panel`/`hud`; `OverlayController` hosts one non-activating click-through `NSPanel` (`ignoresMouseEvents = true` outside edit mode) and swaps size/placement for the HUD. `GhostModel` already knows the shown layer (`layerIndex`, tracked layer in live mode, stepped in cached mode) and the set of held keys (`pressed`, private). Budget: idle ~0 % CPU, no timer or polling, a key change redraws only that key.

## Goals / Non-Goals

**Goals:**
- Every mode's visibility is one pure function, tested as a table.
- Press effects (change 9) keep working unchanged in every mode.
- No panel background or border; whole-overlay hover fade; edit mode exempt.

**Non-Goals:**
- Changing key caps, glow, ripples or legends; new colour sources (LED colours are the existing Layer Colours mode).
- Animating anything at rest.

## Decisions

- **`DisplayPolicy.capLevel(Input) -> Double`** gives the opacity of the cap layer (0 hidden) from mode, `onBase`, peeking, editing and `showBaseGhost`. The glow layer is always drawn, so Light Show needs no second renderer: it is the same board with the caps at level 0. Levels are only 0 or 1; nothing but the hover fade and the Opacity setting reduces opacity. Peeking and editing force 1.
- **Layer fade** is a SwiftUI `.animation(.easeInOut(duration: 0.25), value: level)` on the cap layer. It runs only while the level changes and stops by itself, like `KeyGlowSchedule`; no timer. Trade-off: the curve is SwiftUI's, so tests pin the targets and `fadeDuration`, not intermediate values.
- **Tint** is unchanged: `KeyView` already tints a key by `tintLayer ?? ownLayer` and leaves `dimmed` (`KC_TRNS`) keys uncoloured, so an off-base layer is that layer's normal caps at level 1. The tint choice moves into a static `KeyView.tint(for:)` so it can be unit-tested.
- **Legend of a lit key (iteration 2):** the legend lives in `KeyView`, which the cap level fades, and `KeyGlowView` draws only the glow, so a key typed on a hidden base showed a bare coloured block. `KeyGlowView` now also draws the key's own `KeyView` (cap and legend) while it is lit (held, fading after release, or under a ripple pulse), at opacity `KeyGlow.capOpacity(press:pulseFraction:) = max(min(1, press / 0.55), pulseFraction)`, where `pulseFraction = pulse / its own peak strength` (1 at the pulse start, linear to 0 over 1.2 s): solid while held, fading with the glow or the pulse. A ripple key shows its legend as normally, as the user asked. It reuses the existing per-key `KeyPressState` observation and `KeyGlowSchedule`, so no new observer, timer or redraw is added. The earlier any-key-held signal (`KeyActivity`) and the `Dim on base layer` setting existed only for dimming and were removed when the user asked that only the hover fade reduce opacity.
- **Settings:** `DisplayMode` raw values `fullLayout`, `onlyOffBase`, `lightShow`, `lightShowLayers`, `hud`. On load `panel` → `fullLayout`, `hud` kept, a missing or unknown value → `lightShowLayers`, written back (as today). `showBaseGhost` (false) is a plain Bool; `DisplayMode.usesBaseGhost` tells the menu whether it applies.
- **Hover:** `HoverMonitor` installs `NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved)` while the panel is on screen and not editing, removes it otherwise. Each event compares `NSEvent.mouseLocation` with `panel.frame` and calls `model.isPointerOver = inside` only when the value changes, so a still pointer costs nothing and a moving one costs one rect test. Global mouse-moved monitors need no Accessibility permission (they do not carry key events). Polling `NSEvent.mouseLocation` on a timer was rejected: it breaks "no timers when idle". The final overlay opacity is `OverlayOpacity.value(setting:, hovered:, editing:, peeking:)`: editing → max(setting, 0.9), never faded; else hovered → 0.1; else peeking → max(setting, 0.9); else setting. The change animates over 0.15 s, SwiftUI `.animation` on the value, stopping by itself. In HUD mode while editing the pill is shown for editing, not the board; `DisplayPolicy.showsBoard` decides that purely. Limits: `isPointerOver` is stale until the next move after the overlay appears or editing ends, and global monitors do not fire over the app's own windows (Shortcuts, Layer Names). It applies to the root view, so keys, ghost, HUD pill and badges fade together.
- **Clean hide:** the panel is click-through and has no chrome, so an empty board is an empty transparent window that draws no pixels. It is deliberately not ordered out: ordering it out and back in would need a one-shot timer to know when a fade ends, and a press must light a key at once. This is the reading of the issue's "the panel hides cleanly when there is nothing to show". Status text (unlock hint, paused pill, edit hints) still shows, since it is state the user must see.
- **HUD** keeps `showsHUD` (`displayMode == .hud && !isPeeking`) and its own `hudPlacement`; nothing else about it changes.
- **Idle budget wording:** the spec allows exactly this event-driven wake-up on pointer movement; its cost is measured and reported like the polling thread's.

## Risks / Trade-offs

- [Global monitor wakes the app on every mouse move while visible] → one rect test, no redraw unless the in/out state flips; measure CPU while moving the mouse and report it.
- [Fading to 0.1 hides the overlay while the user reads it] → intended; leaving the area restores it; peek still forces 0.9 unless hovered (hover wins, as the user asked for every mode).
- [Cap layer at level 0 still renders views] → SwiftUI skips drawing at opacity 0 poorly but the equatable keys do no work at rest; check the footprint in the Light Show mode.
- [Stored value migration is one-way] → `panel` and Full Layout are the same look, so nothing is lost.

## Migration Plan

Settings migrate on first load of the new build (`panel` → `fullLayout`). Rollback: an older build reads `fullLayout` as unknown and falls back to `panel`.
