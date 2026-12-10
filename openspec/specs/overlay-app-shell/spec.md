# overlay-app-shell Specification

## Purpose

The Cornix Ghost macOS menu-bar app and its overlay shell: app identity, the empty ghost with a layer badge, the overlay controls (edit mode, anchors, screen, size, HUD, hotkeys), the build, licensing and the idle performance budget. It has no keyboard communication; later capabilities add that.

## Requirements

### Requirement: App identity
The app SHALL be named "Cornix Ghost" with bundle ID `dev.ttdua.cornix-ghost`, SwiftPM target and module `CornixGhost`, and SHALL store its files under `~/Library/Application Support/CornixGhost/`.

#### Scenario: Bundle metadata
- **WHEN** `./scripts/build-app.sh` finishes
- **THEN** `build/Cornix Ghost.app` exists and its `Info.plist` has `CFBundleIdentifier` `dev.ttdua.cornix-ghost`, `CFBundleName` "Cornix Ghost" and `CFBundleExecutable` `CornixGhost`

#### Scenario: Support directory
- **WHEN** the app needs a directory for stored files
- **THEN** it uses `~/Library/Application Support/CornixGhost/`

### Requirement: Menu-bar app without Dock icon
The app SHALL run as a menu-bar app: it MUST show a menu-bar icon and MUST NOT show a Dock icon.

#### Scenario: Launch
- **WHEN** the built `.app` is started
- **THEN** a menu-bar icon appears and no Dock icon is shown

### Requirement: Empty ghost with layer badge
The ghost overlay SHALL be a see-through, click-through, always-on-top panel. When no layout is cached it SHALL show only a layer badge on a fixed-size placeholder canvas; when a layout is cached it SHALL draw that layout's keys and legends as the `layout-view` capability specifies. It MUST NOT draw LED colors, combos or trackball widgets.

#### Scenario: First launch
- **WHEN** the app starts with default settings and no cached layout
- **THEN** the ghost is visible with a layer badge reading "Layer 0" and no keys

#### Scenario: Click-through
- **WHEN** the user clicks on the ghost outside edit mode
- **THEN** the click reaches the window beneath

#### Scenario: Menu-bar icon
- **WHEN** the menu-bar icon and app icon are inspected
- **THEN** the app icon and menu-bar icon are drawn marks of the ghost, not SF Symbols

### Requirement: Overlay controls
The app SHALL provide edit mode, nine-anchor placement, per-screen choice with fallback, size presets, HUD mode (layer name only), layer stepping (next, previous, base layer) and configurable global hotkeys, where the ghost can be dragged and resized in edit mode, nine anchors with stored margins are offered, a screen can be pinned with fallback to the main screen, and every action can be bound to a global hotkey.

#### Scenario: Anchor placement
- **WHEN** the user picks an anchor from the menu
- **THEN** the ghost moves to that anchor on the chosen screen with the stored margins

#### Scenario: Dragged frame snaps to nearest anchor
- **WHEN** the user drags the ghost in edit mode and leaves edit mode
- **THEN** the placement is stored as the nearest anchor plus margins

#### Scenario: Size preset
- **WHEN** the user chooses a size preset
- **THEN** the ghost resizes and keeps its anchor

#### Scenario: HUD mode
- **WHEN** the user turns HUD mode on
- **THEN** the ghost shows only the layer name

#### Scenario: Hotkey
- **WHEN** the user presses a configured global hotkey
- **THEN** the bound action runs

#### Scenario: Shortcuts window
- **WHEN** the user opens Shortcuts from the menu and records a shortcut
- **THEN** the shortcut is stored and the window title and help text name only Cornix Ghost (no Oryx wording)

#### Scenario: Layer actions in the menu and Shortcuts
- **WHEN** the menu and the Shortcuts window are opened
- **THEN** next layer, previous layer and base layer appear in both

### Requirement: No ZSA-specific code
`Sources/` SHALL contain no Oryx, Keymapp, Voyager, ZSA, Navigator or trackball code or text, except one comment crediting Voyager Ghost. The app MUST NOT link sqlite, check for updates, or communicate with any keyboard.

#### Scenario: Source grep
- **WHEN** `rg -i 'oryx|keymapp|voyager|zsa|navigator|trackball' Sources/` is run
- **THEN** it matches only the single credit comment

#### Scenario: No network or HID
- **WHEN** the app runs idle
- **THEN** it opens no HID device and makes no network request

### Requirement: Build and tests
`swift build` SHALL finish with zero warnings and `swift test` SHALL pass. `./scripts/build-app.sh` SHALL produce an universal `build/Cornix Ghost.app`, signed ad-hoc by `codesign --sign -` inside `build-app.sh` (no separate signing script). The tests SHALL include the placement and shortcut tests.

#### Scenario: Clean build
- **WHEN** `swift build` runs on a clean checkout
- **THEN** it succeeds with zero warnings

#### Scenario: Tests
- **WHEN** `swift test` runs
- **THEN** it passes and includes placement and shortcut tests

### Requirement: Licensing and credit
The repo SHALL have an MIT `LICENSE` with the copyright lines of Tomas Bulva first and then `Copyright (c) 2026 ttdua`, and a README that says what the app is, credits Voyager Ghost and explains build and run.

#### Scenario: License file
- **WHEN** `LICENSE` is read
- **THEN** it is the MIT license and lists Tomas Bulva's copyright line before ours

#### Scenario: README
- **WHEN** `README.md` is read
- **THEN** it describes Cornix Ghost, links Voyager Ghost as the origin and gives build and run steps

### Requirement: Keyboard-dependent features deferred
Hide-when-unplugged, idle dimming (it needs key activity), hold-action and LED-color toggles, live keys and any device status SHALL NOT be present in this change, because the app has no device connection.

#### Scenario: No device UI
- **WHEN** the menu is opened
- **THEN** it has no keyboard connection, unlock, layout-reload, hide-when-unplugged, idle-dimming, hold-action or LED-color items

### Requirement: Idle performance budget
With the ghost idle, with or without a cached layout shown, the app SHALL use under 30 MiB physical footprint and about 0 % CPU, and MUST run no timer, polling or animation while nothing changes.

#### Scenario: No timers or animation when idle
- **WHEN** the ghost is idle and nothing changes
- **THEN** no `Timer`, `TimelineView` or running animation exists in the app (key-press effects and trackball code are removed)

#### Scenario: Idle footprint
- **WHEN** the built app idles for a minute with the ghost visible
- **THEN** `footprint <pid>` reports under 30 MiB and CPU is about 0 %
