## MODIFIED Requirements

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

### Requirement: Idle performance budget
With the ghost idle, with or without a cached layout shown, the app SHALL use under 30 MiB physical footprint and about 0 % CPU, and MUST run no timer, polling or animation while nothing changes.

#### Scenario: No timers or animation when idle
- **WHEN** the ghost is idle and nothing changes
- **THEN** no `Timer`, `TimelineView` or running animation exists in the app (key-press effects and trackball code are removed)

#### Scenario: Idle footprint
- **WHEN** the built app idles for a minute with the ghost visible
- **THEN** `footprint <pid>` reports under 30 MiB and CPU is about 0 %
