## Design Summary

Turn a fork of Voyager Ghost's macOS app into **Cornix Ghost**: a menu-bar app with no Dock icon that shows an
empty ghost overlay (glass panel with only a layer badge, no keys) and has every ZSA/Oryx-specific part removed.
No keyboard communication yet. The scope, out of scope and acceptance criteria are those of GitHub issue
ttdua/cornix-ghost#1 and `docs/design.md` ("Keep, replace, drop", "App identity", "Performance budget").

There are no living specs under `openspec/specs/` yet, so no existing requirement is altered by this change.

What the user sees after this change:
- `./scripts/build-app.sh` makes `build/Cornix Ghost.app`; it starts without a Dock icon, shows the menu-bar
  icon and an empty ghost.
- Edit mode, nine anchors, screen choice, size presets, HUD mode and hotkeys behave as in upstream.
- Idle: under 30 MiB footprint, ~0 % CPU.

## Alternatives Considered

### Alternative A: Panel plus layer badge on a fixed placeholder canvas
- **Approach**: the ghost is a glass panel with the layer badge ("Layer 0") on a fixed-size placeholder canvas.
- **Pros**: nothing throwaway except the canvas size; panel, badge, edit mode, anchors, HUD are all kept.
- **Cons**: the ghost looks bare until a later change adds keys.
- **Why not chosen**: chosen.

### Alternative B: Hard-coded rough Cornix outline
- **Approach**: draw a temporary fixed Cornix key outline.
- **Pros**: looks closer to the final product.
- **Cons**: throwaway code, replaced when the later geometry change lands.
- **Why not chosen**: wasted work with no acceptance criterion needing it.

### Alternative C: Keep Voyager's documentation and packaging tooling now
- **Approach**: keep `DocsRenderer`, `render-docs.sh`, packaging and release scripts, cut down to the empty ghost.
- **Pros**: README media tooling available early.
- **Cons**: more code to strip and maintain for a ghost that shows nothing yet; out of the issue's scope.
- **Why not chosen**: the design says `DocsRenderer` comes back adapted in a later change.

## Agreed Approach

Alternative A, plus a lean fork:
- Keep only what the issue lists (overlay, placement, anchors, HUD, hotkeys, shortcuts window, settings, icon,
  log, ghost view shell) and `build-app.sh` (ad-hoc signing), plus `render-icon.sh` only if the icon is redrawn.
- Drop everything else from upstream, including `DocsRenderer`, `render-docs.sh`, `packaging/`, release,
  notarize and DMG scripts, `CHANGELOG.md` and upstream `CLAUDE.md`. A short fresh `CLAUDE.md` is written for
  this repo.
- `LICENSE` is MIT with both copyright lines; README says what the app is, credits Voyager Ghost, and gives
  build/run steps.

## Key Decisions

1. The empty ghost draws a glass panel with only the layer badge on a placeholder canvas (no key geometry).
2. `DocsRenderer`, docs/packaging/release tooling and upstream `CHANGELOG.md`/`CLAUDE.md` are dropped now;
   `DocsRenderer` returns adapted in a later change.
3. Tests: keep `PlacementTests` and `ShortcutTests` (renamed to the `CornixGhostTests` target); delete the
   Geometry, KeyLabels, Oryx, ProtoReader, Shared-expectations and UpdateChecker tests.
4. Identity: app name *Cornix Ghost*, bundle ID `dev.ttdua.cornix-ghost`, support dir
   `~/Library/Application Support/CornixGhost/`.

## Open Questions

- None blocking. The app icon redraw (ghost marks for Cornix) is a builder's call, within "no SF Symbols in the
  app icon".
