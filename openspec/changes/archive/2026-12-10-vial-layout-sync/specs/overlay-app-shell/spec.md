## MODIFIED Requirements

### Requirement: Empty ghost with layer badge
The ghost overlay SHALL be a see-through, click-through, always-on-top panel. When no layout is cached it SHALL show only a layer badge on a fixed-size placeholder canvas, plus the text "No layout yet — connect the keyboard once" while no keyboard is connected; when a layout is cached it SHALL draw that layout's keys and legends as the `layout-view` capability specifies. It MUST NOT draw LED colors, combos or trackball widgets.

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

### Requirement: No ZSA-specific code
`Sources/` SHALL contain no Oryx, Keymapp, Voyager, ZSA, Navigator or trackball code or text, except one comment crediting Voyager Ghost. The app MUST NOT link sqlite or check for updates, and MUST NOT communicate with a keyboard other than the read-only Vial raw HID exchange of the `vial-protocol` capability.

#### Scenario: Source grep
- **WHEN** `rg -i 'oryx|keymapp|voyager|zsa|navigator|trackball' Sources/` is run
- **THEN** it matches only the single credit comment

#### Scenario: No network or HID
- **WHEN** the app runs idle with no keyboard attached
- **THEN** it opens no HID device and makes no network request (the scenario is intentionally narrowed to "no keyboard attached")

### Requirement: Keyboard-dependent features deferred
Idle dimming (it needs key activity), hold-action and LED-color toggles, live keys, unlock and polling SHALL NOT be present in this change. Only the connection status, layout date, Reload Layout and Hide When Unplugged items of the `keyboard-session` capability are allowed in the menu.

#### Scenario: No device UI
- **WHEN** the menu is opened (intentionally reworded: the old "no keyboard connection, layout-reload, hide-when-unplugged" ban is lifted)
- **THEN** it has no unlock, idle-dimming, hold-action or LED-color items, and its keyboard items are exactly status, layout date, Reload Layout and Hide When Unplugged
