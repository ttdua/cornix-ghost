## 1. Fork and rename

Blocked by: none

- [x] 1.1 Copy `Package.swift`, `Sources/`, `Tests/`, `Resources/`, `scripts/build-app.sh`, `scripts/render-icon.sh` from `/tmp/vg` and rename target, module, `AppInfo`, bundle ID, app name, support dir and defaults suite to Cornix Ghost
- [x] 1.2 Update `Info.plist` and `build-app.sh` (output `build/Cornix Ghost.app`, inline ad-hoc `codesign --sign -`, no `sign-app.sh`); confirm the renamed copy still builds

## 2. Strip the ZSA data side

Blocked by: 1

- [x] 2.1 Delete `OryxHID`, `KeymappAPI`, `LayoutStore`, `OryxModels`, `Geometry`, `KeyLabels`, `Trackball`, `UpdateChecker`, `DiskImageArt`, `DocsRenderer` and the sqlite link
- [x] 2.2 Slim `GhostModel` to overlay state (layer name "Layer 0", visibility, edit) and `EffectsViews` to what the badge needs (no key-press, trackball or trackpad parts)
- [x] 2.3 Reduce `GhostView` to a glass panel with the layer badge on a fixed placeholder canvas (no idle dimming); make `HUDView` read `layerName` instead of `currentLayer`/`layers`/`LayerPalette`

## 3. Trim app wiring

Blocked by: 2

- [x] 3.1 Trim `Settings` (drop Oryx, Navigator, trackball, update, Keymapp keys) and `main.swift` (drop `--keymapp`, `--render-docs`, `--render-dmg-background`)
- [x] 3.2 Trim `AppDelegate` menus and status button (drop Keymapp, Navigator, layout link, update, releases, device status, Show Hold Actions, Show LED Colors, dim-when-idle) and remove hide-when-unplugged (`unplugTimer`, `isUnplugged`, its setting and menu item) from `OverlayController` and clean `ShortcutsWindow`/`Hotkey` text of ZSA wording
- [x] 3.3 Add the single Voyager Ghost credit comment in `Sources/`

## 4. Icon

Blocked by: 3

- [ ] 4.1 Redraw the ghost marks in `Icon.swift` for Cornix (no SF Symbols in the app icon) and regenerate `Resources/AppIcon.icns`, `AppIcon.png`, `MenuBarIcon.png`

## 5. Tests

Blocked by: 3

- [x] 5.1 Rename the test target to `CornixGhostTests`; keep `PlacementTests` and `ShortcutTests`, removing dependencies on `shared/*.json` and `Support.swift` Oryx fixtures
- [x] 5.2 Delete Geometry, KeyLabels, Oryx, ProtoReader, SharedExpectations and UpdateChecker tests

## 6. Repo documents

Blocked by: 1

- [ ] 6.1 Write `LICENSE` (MIT; Tomas Bulva line, then `Copyright (c) 2026 ttdua`), `README.md` (what it is, Voyager Ghost credit, build/run) and a short `CLAUDE.md`

## 7. Verify acceptance

Blocked by: 3, 4, 5, 6

- [ ] 7.1 `swift build` has zero warnings and `swift test` passes
- [ ] 7.2 `./scripts/build-app.sh` produces `build/Cornix Ghost.app`; launch it and check no Dock icon, menu-bar icon, empty ghost, edit mode, anchors, screen choice, size presets, HUD mode and hotkeys
- [ ] 7.3 `rg -i 'oryx|keymapp|voyager|zsa|navigator|trackball' Sources/` matches only the credit comment, and the built `Info.plist` has the new bundle ID (`plutil -p`)
- [ ] 7.4 Measure idle `footprint <pid>` (under 30 MiB) and CPU (~0 %); confirm no `Timer`/`TimelineView` in `Sources/`
