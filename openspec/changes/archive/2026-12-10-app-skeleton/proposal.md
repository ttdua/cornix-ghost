## Why

Cornix Ghost needs a working macOS overlay shell before any keyboard data exists. Voyager Ghost already provides a polished, MIT-licensed overlay (placement, HUD, hotkeys, menu-bar app), but it is tied to ZSA/Oryx. Forking it first and stripping the ZSA parts gives later changes (Vial transport, KLE geometry, legends) a clean, buildable, performance-budgeted base.

## What Changes

- Copy the Voyager Ghost Swift app into this repo and rename it: target/module `CornixGhost`, app name *Cornix Ghost*, bundle ID `dev.ttdua.cornix-ghost`, support dir `~/Library/Application Support/CornixGhost/`.
- Keep the overlay shell: `OverlayController`, `Placement`, `AnchorGridView`, `HUDView`, `Hotkey`, `ShortcutsWindow`, `Settings` (minus Oryx/Navigator keys), `Icon`, `Log`, a `GhostView` shell showing only the layer badge.
- Drop all ZSA/Oryx code and tooling: `OryxHID`, `KeymappAPI`, `LayoutStore`, `OryxModels`, ZSA `Geometry`, `Trackball`, trackball/trackpad/combos/LED views, `UpdateChecker`, `DiskImageArt`, `DocsRenderer`, sqlite link, `worker/`, `site/`, `cross/`, `shared/`, packaging and release scripts.
- Add `LICENSE` (MIT, Tomas Bulva then ours) and a README crediting Voyager Ghost; keep `build-app.sh` (ad-hoc signed `.app`).
- Keep `PlacementTests` and `ShortcutTests`; delete the other tests.
- Out of scope: any keyboard communication, layout drawing, keycode legends.

## Capabilities

### New Capabilities
- `overlay-app-shell`: the Cornix Ghost menu-bar app, its identity, the empty ghost overlay with layer badge, overlay controls (edit mode, anchors, screen, size, HUD, hotkeys), build/packaging, licensing and idle performance budget.

### Modified Capabilities

None. There are no living specs yet.

## Impact

- New: `Package.swift`, `Sources/CornixGhost/`, `Tests/CornixGhostTests/`, `Resources/`, `scripts/build-app.sh`, `LICENSE`, `README.md`, `CLAUDE.md`.
- No dependencies added; IOKit stays linked only if still needed, sqlite is dropped.
- Verified by `swift build` (zero warnings), `swift test`, `build-app.sh`, a source grep for ZSA terms and a `footprint` check.
