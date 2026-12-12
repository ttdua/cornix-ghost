# overlay-app-shell Specification

## Purpose

The Cornix Ghost macOS menu-bar app and its overlay shell: app identity, the empty ghost with a layer badge, the overlay controls (edit mode, anchors, screen, size, HUD, hotkeys), the build, licensing and the idle performance budget. Talking to the keyboard is specified by `vial-protocol` and `keyboard-session`; this capability only bounds it (read-only Vial exchange, allowed menu items).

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
The ghost overlay SHALL be a see-through, click-through, always-on-top panel with no background and no border: only the key caps and their effects, or the HUD pill, or the placeholder and its texts, are drawn. When no layout is cached it SHALL show only a layer badge on a fixed-size placeholder canvas, plus the text "No layout yet — connect the keyboard once" while no keyboard is connected; when a layout is cached it SHALL draw that layout's keys and legends as the `layout-view` capability specifies, as the display mode allows. It MUST NOT draw LED colors, combos or trackball widgets.

#### Scenario: First launch
- **WHEN** the app starts with default settings, no cached layout and no keyboard
- **THEN** the ghost is visible with a layer badge reading "Layer 0", no keys and the text "No layout yet — connect the keyboard once"

#### Scenario: Click-through
- **WHEN** the user clicks on the ghost outside edit mode
- **THEN** the click reaches the window beneath

#### Scenario: Menu-bar icon
- **WHEN** the menu-bar icon and app icon are inspected
- **THEN** the app icon and menu-bar icon are drawn marks of the ghost, not SF Symbols

#### Scenario: Keyboard connected without cache
- **WHEN** no layout is cached and a keyboard is connected
- **THEN** the "No layout yet" text is not shown

#### Scenario: No background or border
- **WHEN** the board is shown with a layout cached
- **THEN** only the key caps are drawn, with no glass background and no border around them

### Requirement: Overlay controls
The app SHALL provide edit mode, nine-anchor placement, per-screen choice with fallback, size presets, the five display modes (see `display-modes`), layer stepping (next, previous, base layer) and configurable global hotkeys, where the ghost can be dragged and resized in edit mode, nine anchors with stored margins are offered, a screen can be pinned with fallback to the main screen, and every action can be bound to a global hotkey.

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
- **WHEN** the user picks HUD (Layer Name Only) in the Display menu
- **THEN** the ghost shows only the layer name

#### Scenario: Display mode picker
- **WHEN** the user opens the Display menu
- **THEN** the five modes are listed with the current one checked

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
`Sources/` SHALL contain no Oryx, Keymapp, Voyager, ZSA, Navigator or trackball code or text, except one comment crediting Voyager Ghost and the Voyager Ghost licence notice shown in About. The app MUST NOT link sqlite, MUST NOT make a network request or check for updates itself (the Check for Updates… item only opens the GitHub Releases page in the browser), and MUST NOT communicate with a keyboard other than the Vial raw HID exchange of the `vial-protocol` capability (reads, unlock, lock and matrix state; never keymap writes).

#### Scenario: Source grep
- **WHEN** `rg -i 'oryx|keymapp|voyager|zsa|navigator|trackball' Sources/` is run
- **THEN** it matches only the single credit comment and the Voyager Ghost licence notice of About

#### Scenario: No network or HID
- **WHEN** the app runs idle with no keyboard attached
- **THEN** it opens no HID device and makes no network request (the scenario is intentionally narrowed to "no keyboard attached")

#### Scenario: Update link only opens the browser
- **WHEN** Check for Updates… is chosen
- **THEN** the app only asks the system to open the Releases URL and makes no request itself

### Requirement: Build and tests
`swift build` SHALL finish with zero warnings and `swift test` SHALL pass. `./scripts/build-app.sh` SHALL produce an arm64 `build/Cornix Ghost.app`, signed ad-hoc by `codesign --sign -` inside `build-app.sh` (no separate signing script). The tests SHALL include the placement and shortcut tests.

#### Scenario: Clean build
- **WHEN** `swift build` runs on a clean checkout
- **THEN** it succeeds with zero warnings

#### Scenario: Tests
- **WHEN** `swift test` runs
- **THEN** it passes and includes placement and shortcut tests

#### Scenario: App build is arm64
- **WHEN** `./scripts/build-app.sh` finishes
- **THEN** `lipo -archs` on the app binary prints `arm64`

### Requirement: Licensing and credit
The repo SHALL have an MIT `LICENSE` with the copyright lines of Tomas Bulva first and then `Copyright (c) 2026 ttdua`, and a README that says what the app is, credits Voyager Ghost and explains build and run.

#### Scenario: License file
- **WHEN** `LICENSE` is read
- **THEN** it is the MIT license and lists Tomas Bulva's copyright line before ours

#### Scenario: README
- **WHEN** `README.md` is read
- **THEN** it describes Cornix Ghost, links Voyager Ghost as the origin and gives build and run steps

### Requirement: Keyboard-dependent features deferred
Idle dimming, hold-action and LED-color toggles SHALL NOT be present. Only the connection status, layout date, Reload Layout, Pause / Resume, Hide When Unplugged, Live keys and Lock Keyboard on Quit items of the `keyboard-session` and `live-keys` capabilities, together with the Display menu's mode list and `Show base layer ghost`, are allowed among the keyboard-dependent menu items; the grouped menu of `app-menu-onboarding` places the last five in the Keyboard submenu.

#### Scenario: No device UI
- **WHEN** the menu is opened
- **THEN** it has no idle-dimming, hold-action or LED-color items, and its keyboard items are exactly the status lines and, in the Keyboard submenu, Reload Layout, Pause / Resume, Hide When Unplugged, Live keys and Lock Keyboard on Quit

### Requirement: Idle performance budget
With the ghost idle, with or without a cached layout shown, the app SHALL use under 30 MiB physical footprint and about 0 % CPU, and MUST run no timer, polling or animation while nothing changes, in every display mode. The only timer is the one-shot hold timer of a held layer-tap key (see `layer-tracking`), which exists solely while such a key awaits its threshold and so never while idle. The pointer monitor of the hover fade is event-driven: it wakes the main thread per pointer movement while the overlay is on screen and costs nothing while the pointer is still; that cost is measured and reported, not budgeted to zero. Live mode with no key moving counts as idle for the main thread: it MUST stay at about 0 % CPU and publish nothing; the cost of the off-main polling thread is measured and reported, not budgeted to zero.

#### Scenario: No timers or animation when idle
- **WHEN** the ghost is idle and nothing changes
- **THEN** no `Timer`, polling loop or running animation exists in the app, and a `TimelineView` runs only while a key glow, fade or ripple is active

#### Scenario: Idle footprint
- **WHEN** the built app idles for a minute with the ghost visible, in each display mode
- **THEN** `footprint <pid>` reports under 30 MiB and CPU is about 0 %

#### Scenario: Live idle footprint
- **WHEN** the app is live with no key moving for a minute
- **THEN** `footprint <pid>` reports under 30 MiB and the main thread is about 0 % CPU

#### Scenario: Still pointer is free
- **WHEN** the pointer rests over or away from the overlay for a minute
- **THEN** the hover monitor handles no event and CPU is about 0 %

### Requirement: Paused badge
While the connection state is paused (for Entropy or manually) the overlay SHALL show a small text badge under the layer name, reading "Paused — Entropy is open" or "Paused" to match the state. It MUST NOT be shown in any other state, and drawing it MUST NOT start a timer or animation.

#### Scenario: Badge while paused for Entropy
- **WHEN** the state is paused for Entropy
- **THEN** the overlay shows the text "Paused — Entropy is open"

#### Scenario: Badge while paused manually
- **WHEN** the state is paused manually
- **THEN** the overlay shows the text "Paused"

#### Scenario: No badge otherwise
- **WHEN** the state is USB, Bluetooth or not connected
- **THEN** the overlay shows no paused badge

### Requirement: Hover fade
The overlay opacity SHALL be decided in this order: in edit mode, the Opacity setting raised to at least 0.9 and never faded; else, while the pointer is over the overlay window, 0.1 (whatever the Opacity setting or mode, including while peeking); else, while peeking, the Opacity setting raised to at least 0.9; else the Opacity setting. It applies to everything the app draws in the overlay (keys, glow, layer ghost, HUD pill and badges). A change between 0.1 and the other values SHALL animate over 0.15 s and stop by itself. The pointer SHALL be tracked by an event-driven global mouse-moved monitor installed only while the panel is on screen and edit mode is off; the monitor MUST NOT use a timer or polling and MUST publish a change only when the inside/outside state flips.

#### Scenario: Pointer enters
- **WHEN** the pointer moves into the overlay window outside edit mode
- **THEN** the overlay opacity is 0.1

#### Scenario: Pointer leaves
- **WHEN** the pointer moves out of the overlay window
- **THEN** the Opacity setting returns over 0.15 s

#### Scenario: Precedence table
- **WHEN** the Opacity setting is 0.5 and edit mode, hover and peek vary
- **THEN** the opacity is 0.9 in edit mode (hovered or not), 0.1 when hovered outside edit mode, 0.9 when only peeking, and 0.5 otherwise

#### Scenario: Edit mode exempt
- **WHEN** edit mode is on and the pointer is over the overlay
- **THEN** the overlay opacity stays at least 0.9

#### Scenario: Peek is faded under the pointer
- **WHEN** the pointer is over the overlay and the show/hide hotkey is held
- **THEN** the overlay opacity is 0.1

#### Scenario: Still pointer
- **WHEN** the pointer does not move
- **THEN** no event is handled and nothing redraws
