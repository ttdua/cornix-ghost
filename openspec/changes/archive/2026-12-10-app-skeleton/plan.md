# Cornix Ghost app skeleton Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** A warning-free macOS menu-bar app "Cornix Ghost" forked from Voyager Ghost that shows an empty ghost (layer badge only) with all ZSA/Oryx code removed.

**Architecture:** Copy upstream, rename first and keep the build green, then delete the ZSA data side in groups, building after each. `GhostModel` is slimmed to overlay state and `GhostView` to a glass panel plus badge on a fixed placeholder canvas, so later changes plug real data in.

**Tech Stack:** Swift 5 mode, SwiftPM, AppKit + SwiftUI, XCTest, macOS 14, no dependencies.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| SwiftPM target `CornixGhost` | new | executable target, path `Sources/CornixGhost`, links IOKit only if still needed | no |
| SwiftPM test target `CornixGhostTests` | new | path `Tests/CornixGhostTests`, depends on `CornixGhost` | no |
| `AppInfo` | modified | static `name` "Cornix Ghost", `bundleID` `dev.ttdua.cornix-ghost`, `supportDirectoryName` `CornixGhost` (new fields added in Task 1; support dir `~/Library/Application Support/CornixGhost/`) | no |
| `GhostModel` | modified | `ObservableObject` with `@Published var layerName: String` (default "Layer 0"), `isEditing`, `isPeeking` (visibility stays in `Settings.ghostVisible`); no connection/layout/keymapp/trackball state | no |
| `scripts/build-app.sh [version] [build]` | modified | builds universal release into `build/Cornix Ghost.app`, ad-hoc `codesign --sign -` | no |
| `Info.plist` | modified | `CFBundleExecutable` `CornixGhost`, `CFBundleIdentifier` `dev.ttdua.cornix-ghost`, `LSUIElement` true | no |
| UserDefaults suite | modified | `dev.ttdua.cornix-ghost`; Oryx/Navigator/trackball/update keys removed | no |

---

## Task 1: Fork and rename — implements 1

**Covers:** 1.1, 1.2
**Difficulty:** Normal
**Blocked by:** none
**Files:** create `Package.swift`, `Sources/CornixGhost/*`, `Tests/CornixGhostTests/*`, `Resources/*`, `scripts/build-app.sh`, `scripts/render-icon.sh`; modify `.gitignore` if needed

- [ ] **Step 1:** Copy the listed upstream paths from `/tmp/vg` (re-clone `https://gitlab.com/tbulva/voyager-ghost` if missing); rename dirs `VoyagerGhost`→`CornixGhost`.
- [ ] **Step 2:** Rename target/module in `Package.swift`, `@testable import`, `AppInfo`, bundle ID, display strings, support dir, defaults suite.
- [ ] **Step 3:** Edit `Info.plist` and `build-app.sh` (output path, executable name, inline `codesign --sign -`).
- [ ] **Step 4:** `swift build` — expect success (ZSA code still present). Commit "Fork Voyager Ghost as Cornix Ghost".

---

## Task 2: Strip the ZSA data side — implements 2

**Covers:** 2.1, 2.2, 2.3
**Difficulty:** Hard
**Blocked by:** Task 1
**Files:** delete `OryxHID`, `KeymappAPI`, `LayoutStore`, `OryxModels`, `Geometry`, `KeyLabels`, `Trackball`, `UpdateChecker`, `DiskImageArt`, `DocsRenderer` (`.swift`); modify `GhostModel.swift`, `EffectsViews.swift`, `GhostView.swift`, `HUDView.swift`, `Package.swift`

- [ ] **Step 1:** Slim `GhostModel` to the `GhostModel` contract; temporarily keep callers compiling by stubbing, strip views before models.
- [ ] **Step 2:** Rewrite `GhostView` as glass panel + badge on a fixed placeholder canvas (no idle dimming); trim `EffectsViews`; point `HUDView` at `layerName`.
- [ ] **Step 3:** Delete the listed files in two groups (views-adjacent, then HID/API/store/models), running `swift build` after each; remove the sqlite link.
- [ ] **Step 4:** Commit "Remove ZSA data side".

---

## Task 3: Trim app wiring — implements 3

**Covers:** 3.1, 3.2, 3.3
**Difficulty:** Normal
**Blocked by:** Task 2
**Files:** modify `Settings.swift`, `main.swift`, `AppDelegate.swift`, `ShortcutsWindow.swift`, `Hotkey.swift`, `OverlayController.swift`

- [ ] **Step 1:** Remove ZSA keys/enums from `Settings`; drop CLI flags in `main.swift`.
- [ ] **Step 2:** Remove Keymapp/Navigator/layout-link/update/releases/device-status/Show Hold Actions/Show LED Colors/dim-when-idle menu code in `AppDelegate`, and hide-when-unplugged (`unplugTimer`, `isUnplugged`, setting, menu item) in `OverlayController`; keep Show/Hide, Edit, Position, Screen, Size, HUD, Shortcuts, Quit.
- [ ] **Step 3:** Reword `ShortcutsWindow` text/title and `Hotkey` doc comments; add one credit comment naming Voyager Ghost.
- [ ] **Step 4:** `swift build` zero warnings; run `rg -i 'oryx|keymapp|voyager|zsa|navigator|trackball' Sources/` and fix leftovers. Commit.

---

## Task 4: Icon — implements 4

**Covers:** 4.1
**Difficulty:** Normal
**Blocked by:** Task 3
**Files:** modify `Sources/CornixGhost/Icon.swift`; regenerate `Resources/AppIcon.icns`, `AppIcon.png`, `MenuBarIcon.png`

- [ ] **Step 1:** Adjust ghost marks in `Icon.swift` for Cornix (drawn shapes only, no SF Symbols).
- [ ] **Step 2:** Run `scripts/render-icon.sh` (the `--render-icon` flag in `main.swift` stays) and inspect output.
- [ ] **Step 3:** Commit.

---

## Task 5: Tests — implements 5

**Covers:** 5.1, 5.2
**Difficulty:** Easy
**Blocked by:** Task 3
**Files:** keep `Tests/CornixGhostTests/PlacementTests.swift`, `ShortcutTests.swift`; modify `Support.swift`; delete the other test files

- [ ] **Step 1:** Delete Geometry, KeyLabels, Oryx, ProtoReader, SharedExpectations, UpdateChecker tests; reduce `Support.swift` to what remains.
- [ ] **Step 2:** Remove any `shared/*.json` references from the kept tests, inlining expectations.
- [ ] **Step 3:** `swift test` passes. Commit.

---

## Task 6: Repo documents — implements 6

**Covers:** 6.1
**Difficulty:** Easy
**Blocked by:** Task 1
**Files:** create `LICENSE`, `README.md`, `CLAUDE.md`

- [ ] **Step 1:** `LICENSE`: MIT with `Copyright (c) 2026 Tomas Bulva` then `Copyright (c) 2026 ttdua`.
- [ ] **Step 2:** `README.md`: what it is, credit with link to Voyager Ghost, `swift build`/`swift test`/`build-app.sh` steps.
- [ ] **Step 3:** Short `CLAUDE.md` (build/test commands, rules from `openspec/config.yaml`). Commit.

---

## Task 7: Verify acceptance — implements 7

**Covers:** 7.1, 7.2, 7.3, 7.4
**Difficulty:** Normal
**Blocked by:** Task 3, Task 4, Task 5, Task 6
**Files:** none (fixes go to the owning file)

- [ ] **Step 1:** `swift build` (zero warnings) and `swift test`.
- [ ] **Step 2:** `./scripts/build-app.sh`; `plutil -p` the built `Info.plist`; launch `build/Cornix Ghost.app`; check Dock, menu bar, empty ghost, edit mode, anchors, screen, sizes, HUD, hotkeys.
- [ ] **Step 3:** Source grep for ZSA terms and `Timer|TimelineView` in `Sources/`.
- [ ] **Step 4:** `footprint <pid>` < 30 MiB and CPU ~0 % after 1 min idle; record in the apply receipt.

---

## Scenario → test

- Bundle metadata → Task 7 Step 2 (`plutil -p` on built Info.plist)
- Support directory → Task 7 Step 3 grep of `CornixGhost` path + code review
- Launch (menu bar, no Dock) → Task 7 Step 2 manual
- First launch → Task 7 Step 2 manual
- Click-through → Task 7 Step 2 manual
- Menu-bar icon → Task 4 Step 2 inspection (drawn marks, no `NSImage(systemSymbolName:)` for icons)
- Anchor placement → `PlacementTests` + Task 7 Step 2
- Dragged frame snaps to nearest anchor → `PlacementTests.testADraggedFrameComesBackWhereItWas`
- Size preset → Task 7 Step 2 manual
- HUD mode → Task 7 Step 2 manual
- Hotkey → `ShortcutTests` + Task 7 Step 2
- Shortcuts window → `ShortcutTests` + Task 3 Step 4 grep
- Source grep → Task 7 Step 3
- No network or HID → Task 7 Step 3 (no `IOHID`/`URLSession` in `Sources/`)
- Clean build → Task 7 Step 1
- Tests → Task 7 Step 1
- License file → Task 6 Step 1 (`head LICENSE`)
- README → Task 6 Step 2
- No device UI → Task 7 Step 2 manual menu check; grep for `unplugTimer|isUnplugged`
- No timers or animation when idle → Task 7 Step 3 grep
- Idle footprint → Task 7 Step 4
