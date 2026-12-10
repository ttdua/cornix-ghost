## Context

Upstream (`/tmp/vg`, 22 Swift files, ~6.7k lines) mixes overlay code with ZSA data code. `GhostModel` couples the layout, connection, Keymapp and trackball state to the views, and `AppDelegate` builds menus around them. `docs/design.md` fixes the keep/drop table, identity and performance budget; this design only covers how to strip and rename safely.

## Goals / Non-Goals

**Goals:**
- A buildable, warning-free app whose overlay controls behave as upstream.
- No ZSA/Oryx/Keymapp/Navigator/trackball reference in `Sources/` except one credit comment.
- Seams the later changes plug into: a model exposing the layer name, and a ghost canvas that a geometry change replaces.

**Non-Goals:**
- Any HID, Vial, cache, KLE or legend work; DocsRenderer, DMG, notarization.

## Decisions

- **Rename in one pass, before stripping**: copy, rename target/module/identity, get `swift build` green, then delete ZSA files in groups, building after each. Why: keeps every step compilable and bisectable instead of one large unbuildable diff.
- **Slim `GhostModel` instead of deleting it**: keep it as the overlay's observable state with a static `layerName` ("Layer 0") and visibility/edit state; remove connection, layout, keymapp, trackball and LED state. Why: `OverlayController`, `HUDView` and the menu already bind to it, so later changes feed real values into the same seam.
- **Placeholder canvas**: `GhostView` draws a glass panel of fixed size with the badge centered, reusing upstream's glass styling only; idle dimming (driven by key activity via a `DispatchWorkItem` timer) and hide-when-unplugged (`unplugTimer`) are removed and return with the keyboard session change. Why: edit mode, anchors, size presets and HUD need a measurable view; real geometry replaces the size later.
- **`AppDelegate` menu trimmed**: remove Keymapp, Navigator, layout-link, update and releases items and the status text for keyboards; keep Show/Hide, Edit, Position, Screen, Size, HUD, Shortcuts, Quit.
- **Settings keys**: drop Oryx/Navigator/trackball/update keys; keep the `UserDefaults` suite but rename it to `dev.ttdua.cornix-ghost`. No migration from Voyager defaults.
- **Command-line flags** (`--keymapp`, `--render-docs`, `--render-dmg-background`) are removed from `main.swift`; `--render-icon` stays only if the icon is redrawn.
- **HUD**: `HUDView` reads `model.layerName` instead of `currentLayer`/`layers`/`LayerPalette`.
- **Icon**: redraw the ghost marks in `Icon.swift` (no SF Symbols in the app icon) so the menu-bar glyph and `AppIcon` are Cornix's; regenerate `Resources` via `render-icon.sh`.
- **Performance**: the empty ghost runs no timers, polling or animation; verified with `footprint <pid>`.
- **Attribution**: one credit comment in `Sources/` is allowed to name Voyager Ghost; the grep acceptance excludes that single line.

## Risks / Trade-offs

- [Hidden coupling between `GhostView` and ZSA models breaks the build mid-strip] → build after each deletion group; strip views before models.
- [Kept tests mention `shared/*.json` in a doc comment] → remove the comment.
- [Ad-hoc signing prompts Gatekeeper] → acceptable; Developer ID is a later change.
- [Orphaned Voyager defaults suite] → none exists for a new bundle ID.

## Migration Plan

Not applicable: new app. Rollback is deleting the branch.
